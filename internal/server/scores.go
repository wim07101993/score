package server

import (
	"context"
	"errors"
	"io"
	"net/http"
	"score/internal"
	"score/internal/api"
	"score/internal/oidc"
	"score/internal/score"
	"strings"

	"github.com/google/uuid"
)

const (
	musicXmlMediaType    = "application/vnd.recordare.musicxml"
	musicXmlXmlMediaType = "application/vnd.recordare.musicxml+xml"
)

func (h *Handler) PutScore(ctx context.Context, req api.PutScoreReq, params api.PutScoreParams) (api.PutScoreRes, error) {
	var document io.Reader
	switch body := req.(type) {
	case *api.PutScoreReqApplicationVndRecordareMusicxml:
		document = body.Data
	case *api.PutScoreReqApplicationVndRecordareMusicxmlXML:
		document = body.Data
	default:
		return nil, ErrUnsupportedMediaType
	}

	mxml, err := io.ReadAll(document)
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			return nil, ErrRequestBodyTooLarge.
				WithAdditionalData("maxBytes", tooLarge.Limit).
				WithParent(err)
		}
		return nil, ErrReadRequestBody.WithParent(err)
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveScore.WithParent(err)
	}
	defer dbConn.Release()

	if err := score.AddOrUpdate(ctx, dbConn, params.ScoreId.String(), string(mxml)); err != nil {
		if errors.Is(err, score.ErrInvalidMusicXml) {
			return nil, ErrInvalidMusicXml.
				WithParent(err)
		}
		return nil, ErrSaveScore.WithParent(err)
	}

	return &api.PutScoreOK{}, nil
}

// PutScoreMetadata corrects what a score says about itself, in its document
// and in the listing at once; see score.UpdateMetadata.
func (h *Handler) PutScoreMetadata(
	ctx context.Context,
	req *api.WriteScoreMetadata,
	params api.PutScoreMetadataParams,
) (api.PutScoreMetadataRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveScoreMetadata.WithParent(err)
	}
	defer dbConn.Release()

	var before *score.Metadata
	if b, ok := req.Before.Get(); ok {
		before = &score.Metadata{
			Work:     score.Work{Title: b.Work.Title, Number: b.Work.Number},
			Movement: score.Movement{Title: b.Movement.Title, Number: b.Movement.Number},
			Creators: score.Creators{
				Composers: b.Creators.Composers,
				Lyricists: b.Creators.Lyricists,
			},
			Languages: b.Languages,
			Copyright: b.Copyright,
			Genres:    b.Genres,
		}
	}

	updated, err := score.UpdateMetadata(ctx, dbConn, params.ScoreId.String(), user, before, score.Metadata{
		Work: score.Work{
			Title:  req.Work.Title,
			Number: req.Work.Number,
		},
		Movement: score.Movement{
			Title:  req.Movement.Title,
			Number: req.Movement.Number,
		},
		Creators: score.Creators{
			Composers: req.Creators.Composers,
			Lyricists: req.Creators.Lyricists,
		},
		Languages: req.Languages,
		Tags:      req.Tags,
		Copyright: req.Copyright,
		Genres:    req.Genres,
	})
	if err != nil {
		switch {
		case errors.Is(err, score.ErrScoreNotFound):
			return nil, ErrScoreNotFound
		case errors.Is(err, score.ErrInvalidMetadata):
			return nil, ErrInvalidScoreMetadata.WithParent(err)
		default:
			return nil, ErrSaveScoreMetadata.WithParent(err)
		}
	}

	return mapScoreToApi(updated)
}

// RequestMetadataRecalculation queues a recalculation of the metadata of
// every score; see score.Recalculator.
func (h *Handler) RequestMetadataRecalculation(
	ctx context.Context,
	_ api.RequestMetadataRecalculationParams,
) (api.RequestMetadataRecalculationRes, error) {
	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrRequestMetadataRecalculation.WithParent(err)
	}
	defer dbConn.Release()

	queued, err := h.recalculator.Request(ctx, dbConn)
	if err != nil {
		var pending *score.ErrRecalculationPending
		if errors.As(err, &pending) {
			return nil, ErrRecalculationAlreadyPending.
				WithAdditionalData("recalculationId", pending.RecalculationId).
				WithParent(err)
		}
		return nil, ErrRequestMetadataRecalculation.WithParent(err)
	}

	answer, err := mapRecalculationToApi(queued)
	if err != nil {
		return nil, err
	}
	return &api.RecalculationHeaders{
		Location: "/scores/metadata/recalculations/" + queued.Id,
		Response: *answer,
	}, nil
}

// GetMetadataRecalculation reads one recalculation as it stands.
func (h *Handler) GetMetadataRecalculation(
	ctx context.Context,
	params api.GetMetadataRecalculationParams,
) (api.GetMetadataRecalculationRes, error) {
	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetMetadataRecalculation.WithParent(err)
	}
	defer dbConn.Release()

	recalculation, err := score.GetRecalculation(ctx, dbConn, params.RecalculationId.String())
	if err != nil {
		if errors.Is(err, score.ErrRecalculationNotFound) {
			return nil, ErrRecalculationNotFound
		}
		return nil, ErrGetMetadataRecalculation.WithParent(err)
	}
	return mapRecalculationToApi(recalculation)
}

func mapRecalculationToApi(recalculation *score.Recalculation) (*api.Recalculation, error) {
	id, err := uuid.Parse(recalculation.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}
	answer := &api.Recalculation{
		ID:          id,
		State:       api.RecalculationState(recalculation.State),
		RequestedAt: recalculation.RequestedAt,
		Scores:      recalculation.Scores,
		Changed:     make([]uuid.UUID, 0, len(recalculation.Changed)),
		Unreadable:  make([]uuid.UUID, 0, len(recalculation.Unreadable)),
	}
	if recalculation.StartedAt != nil {
		answer.StartedAt = api.NewOptDateTime(*recalculation.StartedAt)
	}
	if recalculation.FinishedAt != nil {
		answer.FinishedAt = api.NewOptDateTime(*recalculation.FinishedAt)
	}
	if recalculation.Total != nil {
		answer.Total = api.NewOptInt(*recalculation.Total)
	}
	if recalculation.Error != "" {
		answer.Error = api.NewOptString(recalculation.Error)
	}
	for _, scoreId := range recalculation.Changed {
		parsed, err := uuid.Parse(scoreId)
		if err != nil {
			return nil, ErrUnknown.WithParent(err)
		}
		answer.Changed = append(answer.Changed, parsed)
	}
	for _, scoreId := range recalculation.Unreadable {
		parsed, err := uuid.Parse(scoreId)
		if err != nil {
			return nil, ErrUnknown.WithParent(err)
		}
		answer.Unreadable = append(answer.Unreadable, parsed)
	}
	return answer, nil
}

func (h *Handler) GetScore(ctx context.Context, params api.GetScoreParams) (api.GetScoreRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetScore.WithParent(err)
	}
	defer dbConn.Release()

	scoreId := params.ScoreId.String()

	scoreLookupFailed := func(err error) error {
		if errors.Is(err, score.ErrScoreNotFound) {
			return ErrScoreNotFound
		}
		return ErrGetScore.WithParent(err)
	}

	switch params.Accept.Or("") {
	case musicXmlMediaType:
		mxml, err := score.GetMusicXml(ctx, dbConn, scoreId)
		if err != nil {
			return nil, scoreLookupFailed(err)
		}
		return &api.GetScoreOKApplicationVndRecordareMusicxml{Data: strings.NewReader(mxml)}, nil

	case musicXmlXmlMediaType:
		mxml, err := score.GetMusicXml(ctx, dbConn, scoreId)
		if err != nil {
			return nil, scoreLookupFailed(err)
		}
		return &api.GetScoreOKApplicationVndRecordareMusicxmlXML{Data: strings.NewReader(mxml)}, nil

	default:
		stored, err := score.Get(ctx, dbConn, scoreId, user)
		if err != nil {
			return nil, scoreLookupFailed(err)
		}
		return mapScoreToApi(stored)
	}
}

func (h *Handler) ListScores(ctx context.Context, params api.ListScoresParams) (api.ListScoresRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrListScores.WithParent(err)
	}
	defer dbConn.Release()

	// Only for a client that asks: one built before scores could be deleted
	// reads every item as a whole score, and fails on the first one that is
	// not. Without the parameter the listing is what it was before then.
	scores, err := score.List(ctx, dbConn, user, params.ChangesSince, params.ChangesUntil,
		params.IncludeDeleted.Or(false))
	if err != nil {
		return nil, ErrListScores.WithParent(err)
	}

	page := make(api.GetScoresResponse, 0, len(scores))
	for _, stored := range scores {
		item, err := mapListedScoreToApi(stored)
		if err != nil {
			return nil, err
		}
		page = append(page, item)
	}
	return &page, nil
}

// DeleteScore removes a score for everybody; see score.Delete. A score that is
// in somebody's set or collection is refused, and the refusal says where it is.
func (h *Handler) DeleteScore(ctx context.Context, params api.DeleteScoreParams) (api.DeleteScoreRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteScore.WithParent(err)
	}
	defer dbConn.Release()

	err = score.Delete(ctx, dbConn, params.ScoreId.String(), user)
	if err == nil {
		return &api.DeleteScoreNoContent{}, nil
	}

	var inUse *score.ErrScoreInUse
	if errors.As(err, &inUse) {
		sets, err := mapSetsOrCollectionsToApi(inUse.Sets)
		if err != nil {
			return nil, err
		}
		collections, err := mapSetsOrCollectionsToApi(inUse.Collections)
		if err != nil {
			return nil, err
		}
		return nil, ErrScoreInUse.
			WithAdditionalData("usedInSets", sets).
			WithAdditionalData("usedInCollections", collections).
			WithAdditionalData("usedInOtherSets", inUse.OtherSets).
			WithParent(err)
	}
	if errors.Is(err, score.ErrScoreNotFound) {
		return nil, ErrScoreNotFound
	}
	return nil, ErrDeleteScore.WithParent(err)
}

// scoreCallerOf is who is asking, as the scores know a caller: the same person
// the sets and collections know, with only the address the provider verified,
// since it is what tells whether a set shared by address is theirs to read.
func scoreCallerOf(ctx context.Context) (score.User, error) {
	user, ok := ctx.Value(internal.UserInfoKey).(*oidc.UserInfo)
	if !ok {
		return score.User{}, ErrNoUserInfo
	}
	return score.NewUser(user.Subject, user.VerifiedEmail()), nil
}

func mapSetsOrCollectionsToApi(stored []score.SetOrCollection) ([]api.TitledResource, error) {
	mapped := make([]api.TitledResource, 0, len(stored))
	for _, item := range stored {
		id, err := uuid.Parse(item.Id)
		if err != nil {
			return nil, ErrUnknown.WithParent(err)
		}
		mapped = append(mapped, api.TitledResource{ID: id, Title: item.Title})
	}
	return mapped, nil
}

func mapListedScoreToApi(stored *score.Score) (api.ListedScore, error) {
	if stored.DeletedAt != nil {
		deleted, err := mapDeletedToApi(stored.Id, *stored.DeletedAt)
		if err != nil {
			return api.ListedScore{}, err
		}
		return api.NewDeletedResourceListedScore(deleted), nil
	}

	apiScore, err := mapScoreToApi(stored)
	if err != nil {
		return api.ListedScore{}, err
	}
	return api.NewScoreListedScore(*apiScore), nil
}

func mapScoreToApi(stored *score.Score) (*api.Score, error) {
	id, err := uuid.Parse(stored.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	return &api.Score{
		ID: id,
		Work: api.ScoreWork{
			Title:  stored.Work.Title,
			Number: stored.Work.Number,
		},
		Movement: api.ScoreMovement{
			Title:  stored.Movement.Title,
			Number: stored.Movement.Number,
		},
		Creators: api.ScoreCreators{
			Composers: stored.Creators.Composers,
			Lyricists: stored.Creators.Lyricists,
		},
		Languages:     stored.Languages,
		Instruments:   stored.Instruments,
		LastChangedAt: stored.LastChangedAt,
		Tags:          stored.Tags,
		Copyright:     stored.Copyright,
		Genres:        stored.Genres,
		IsFavourite:   stored.IsFavourite,
	}, nil
}
