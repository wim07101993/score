package server

import (
	"context"
	"errors"
	"strconv"

	"score/internal/api"
	"score/internal/sound"
)

// ListSounds lists the instruments the server has sounds of.
func (h *Handler) ListSounds(
	_ context.Context,
	_ api.ListSoundsParams,
) (api.ListSoundsRes, error) {
	sounds := h.sounds.List()
	list := make(api.GetSoundsResponse, 0, len(sounds))
	for _, listed := range sounds {
		credits := make([]api.SoundCredit, 0, len(listed.Credits))
		for _, credit := range listed.Credits {
			makers := credit.Makers
			if makers == nil {
				makers = []string{}
			}
			credits = append(credits, api.SoundCredit{
				Title:       credit.Title,
				Makers:      makers,
				Source:      credit.Source,
				Licence:     credit.Licence,
				LicenceText: credit.LicenceText,
				Changes:     credit.Changes,
			})
		}
		list = append(list, api.Sound{
			Name:    listed.Name,
			Size:    listed.Size,
			Digest:  listed.Digest,
			Format:  listed.Format,
			Credits: credits,
		})
	}
	return &list, nil
}

// GetSound hands over the sounds of one instrument, tagged with their digest.
//
// A caller that already has them says so in If-None-Match, and is told 304
// rather than sent them again.
func (h *Handler) GetSound(
	_ context.Context,
	params api.GetSoundParams,
) (api.GetSoundRes, error) {
	found, err := h.sounds.Get(params.SoundName)
	switch {
	case errors.Is(err, sound.ErrNotFound):
		return nil, ErrSoundNotFound
	case err != nil:
		return nil, ErrGetSound.WithParent(err)
	}

	etag := strconv.Quote(found.Digest)
	if ifNoneMatch, ok := params.IfNoneMatch.Get(); ok && ifNoneMatchNames(ifNoneMatch, etag) {
		return &api.GetSoundNotModified{ETag: etag}, nil
	}

	// Closed by the API once it has been sent.
	file, err := h.sounds.Open(found)
	if err != nil {
		return nil, ErrGetSound.WithParent(err)
	}
	return &api.GetSoundOKHeaders{
		ETag:     etag,
		Response: api.GetSoundOK{Data: file},
	}, nil
}
