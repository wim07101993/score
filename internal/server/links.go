package server

import (
	"context"
	"errors"
	"strings"

	"score/internal/api"
	"score/internal/score"

	"github.com/google/uuid"
)

// CreateScoreLink makes a link to a score, for handing it to somebody who is
// not a viewer; see score.CreateLink. The answer is the link with the score it
// opens, the way opening it answers.
func (h *Handler) CreateScoreLink(
	ctx context.Context,
	req *api.WriteLink,
	params api.CreateScoreLinkParams,
) (api.CreateScoreLinkRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrCreateLink.WithParent(err)
	}
	defer dbConn.Release()

	link, err := score.CreateLink(ctx, dbConn, params.ScoreId.String(), user, req.ExpiresInDays)
	if err != nil {
		var invalid *score.ErrInvalidLink
		switch {
		case errors.As(err, &invalid):
			return nil, ErrInvalidLink.
				WithAdditionalData("reason", invalid.Reason).
				WithParent(err)
		case errors.Is(err, score.ErrScoreNotFound):
			return nil, ErrScoreNotFound
		default:
			return nil, ErrCreateLink.WithParent(err)
		}
	}

	linked, err := score.Get(ctx, dbConn, link.ScoreId)
	if err != nil {
		// Deleted in the moment since the link was made, which took the link
		// along: there is no score to have a link to.
		if errors.Is(err, score.ErrScoreNotFound) {
			return nil, ErrScoreNotFound
		}
		return nil, ErrCreateLink.WithParent(err)
	}

	return mapLinkToApi(link, linked)
}

// GetLink hands over the score a link opens, as GetScore hands over a score:
// the link with the score's metadata, or the document, whichever was asked
// for.
//
// It is the one handler besides Healthz that is reached without a token, so
// there is no caller to ask about. Holding the id of a link that still works
// is what it takes, and score.GetLink is where that is decided.
func (h *Handler) GetLink(ctx context.Context, params api.GetLinkParams) (api.GetLinkRes, error) {
	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetLink.WithParent(err)
	}
	defer dbConn.Release()

	link, err := score.GetLink(ctx, dbConn, params.LinkId.String())
	if err != nil {
		if errors.Is(err, score.ErrLinkNotFound) {
			return nil, ErrLinkNotFound
		}
		return nil, ErrGetLink.WithParent(err)
	}

	// A score that is not there is one that was deleted in the moment since
	// the link was read, and its links went with it. That it ever was a score
	// is not for this answer to say.
	linkedScoreLookupFailed := func(err error) error {
		if errors.Is(err, score.ErrScoreNotFound) {
			return ErrLinkNotFound
		}
		return ErrGetLink.WithParent(err)
	}

	switch params.Accept.Or("") {
	case musicXmlMediaType:
		mxml, err := score.GetMusicXml(ctx, dbConn, link.ScoreId)
		if err != nil {
			return nil, linkedScoreLookupFailed(err)
		}
		return &api.GetLinkOKApplicationVndRecordareMusicxml{Data: strings.NewReader(mxml)}, nil

	case musicXmlXmlMediaType:
		mxml, err := score.GetMusicXml(ctx, dbConn, link.ScoreId)
		if err != nil {
			return nil, linkedScoreLookupFailed(err)
		}
		return &api.GetLinkOKApplicationVndRecordareMusicxmlXML{Data: strings.NewReader(mxml)}, nil

	default:
		linked, err := score.Get(ctx, dbConn, link.ScoreId)
		if err != nil {
			return nil, linkedScoreLookupFailed(err)
		}
		return mapLinkToApi(link, linked)
	}
}

func mapLinkToApi(link *score.Link, linked *score.Score) (*api.Link, error) {
	id, err := uuid.Parse(link.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	apiScore, err := mapScoreToApi(linked)
	if err != nil {
		return nil, err
	}
	// What the library files the score under is the library's, and a link
	// hands over the score: what its document says, and the document.
	apiScore.Tags = []string{}

	return &api.Link{
		ID:        id,
		ExpiresAt: link.ExpiresAt,
		Score:     *apiScore,
	}, nil
}
