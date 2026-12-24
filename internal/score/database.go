// Package score is where sheet music is kept: the documents themselves, the
// metadata read out of them when they are stored, and everything that reads or
// writes either.
//
// It knows nothing about how any of this is served. There is a file per thing
// the API asks of it, holding the queries that answer it, and what comes back
// is this package's own model of a score. Turning that into a response, and a
// failure from here into an answer for a caller, is the API layer's job — that
// is internal/server, and it is the only place that knows there is http
// involved at all.
package score

import (
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

// scanScore reads a row of score metadata. Looking up a single score and
// listing a window of them select the same columns, in this order.
//
// A nullable column holds NULL for what a score does not have — a work without
// a number, a score without lyricists — and never an empty text or an empty
// list: every query that writes one writes an empty value as NULL. Read back,
// NULL is the empty value again.
func scanScore(row pgx.Row) (*Score, error) {
	var (
		id                   string
		workTitle            string
		workNumber           pgtype.Text
		movementTitle        pgtype.Text
		movementNumber       pgtype.Text
		lastChangedAt        time.Time
		creatorsComposersArr pgtype.Array[string]
		creatorsLyricistsArr pgtype.Array[string]
		languagesArr         pgtype.Array[string]
		instrumentsArr       pgtype.Array[string]
		tagsArr              pgtype.Array[string]
		copyright            pgtype.Text
		genresArr            pgtype.Array[string]
		isFavourite          bool
	)

	err := row.Scan(
		&id,
		&workTitle,
		&workNumber,
		&movementNumber,
		&movementTitle,
		&lastChangedAt,
		&creatorsComposersArr,
		&creatorsLyricistsArr,
		&languagesArr,
		&instrumentsArr,
		&tagsArr,
		&copyright,
		&genresArr,
		&isFavourite)

	if err != nil {
		return nil, fmt.Errorf("failed to scan row: %w", err)
	}

	creatorsComposers := creatorsComposersArr.Elements
	creatorsLyricists := creatorsLyricistsArr.Elements
	languages := languagesArr.Elements
	instruments := instrumentsArr.Elements
	tags := tagsArr.Elements
	genres := genresArr.Elements

	if creatorsComposers == nil {
		creatorsComposers = make([]string, 0)
	}
	if creatorsLyricists == nil {
		creatorsLyricists = make([]string, 0)
	}
	if languages == nil {
		languages = make([]string, 0)
	}
	if instruments == nil {
		instruments = make([]string, 0)
	}
	if tags == nil {
		tags = make([]string, 0)
	}
	if genres == nil {
		genres = make([]string, 0)
	}

	// The store hands a moment back in whatever zone the process runs in. Which
	// one that is says nothing about the score, and letting it through would
	// have the same score read differently from one deployment to the next, so
	// it is said in UTC and the instant is what is left.
	lastChangedAt = lastChangedAt.UTC()

	return &Score{
		Id: id,
		Work: Work{
			Title:  workTitle,
			Number: workNumber.String,
		},
		Movement: Movement{
			Title:  movementTitle.String,
			Number: movementNumber.String,
		},
		Creators: Creators{
			Composers: creatorsComposers,
			Lyricists: creatorsLyricists,
		},
		Languages:     languages,
		Instruments:   instruments,
		LastChangedAt: lastChangedAt,
		Tags:          tags,
		Copyright:     copyright.String,
		Genres:        genres,
		IsFavourite:   isFavourite,
	}, nil
}
