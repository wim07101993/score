package score

import (
	"strings"

	"score/internal/musicxml"

	"github.com/jackc/pgx/v5"
)

// extractedMetadata is what a score is listed by, as its document says it:
// the columns of scores that are read out of the MusicXML rather than written
// by an editor. The tags are not among them; they are in no document.
type extractedMetadata struct {
	workTitle      string
	workNumber     string
	movementTitle  string
	movementNumber string
	composers      []string
	lyricists      []string
	languages      []string
	instruments    []string
	copyright      string
	genres         []string
}

// extractMetadata reads what a score is listed by out of its document. An
// upload does it, and so does a recalculation, so that a listing that was
// recalculated says what it would have said had the document just been
// uploaded.
func extractMetadata(score *musicxml.ScorePartwise) extractedMetadata {
	metadata := extractedMetadata{
		movementTitle:  score.MovementTitle,
		movementNumber: score.MovementNumber,
	}

	if score.Work != nil {
		metadata.workTitle = score.Work.Title
		metadata.workNumber = score.Work.Number
	}

	if score.Identification != nil {
		for _, creator := range score.Identification.Creators {
			// An exporter that knows there is a composer but not who writes
			// down an empty one. That says nothing anybody could look a score
			// up by, and stored it would be a blank name in the list.
			if strings.TrimSpace(creator.Value) == "" {
				continue
			}
			switch creator.Type {
			case "composer":
				metadata.composers = append(metadata.composers, creator.Value)
			case "lyricist":
				metadata.lyricists = append(metadata.lyricists, creator.Value)
			}
		}
		metadata.copyright = score.Identification.Copyright()
		metadata.genres = score.Identification.Genres()
	}

	for _, part := range score.PartList {
		if part.ScorePart == nil {
			continue
		}
		for _, instrument := range part.ScorePart.Instruments {
			if instrument.Sound == "" {
				continue
			}
			metadata.instruments = append(metadata.instruments, instrument.Sound)
		}
	}

	if score.Defaults != nil {
		metadata.languages = score.Defaults.LyricLanguages
	}

	return metadata
}

// namedArgs are the arguments the queries that store the metadata of the score
// with the given id read it from.
func (m extractedMetadata) namedArgs(id string) pgx.NamedArgs {
	return pgx.NamedArgs{
		"id":                 id,
		"work_title":         m.workTitle,
		"work_number":        m.workNumber,
		"movement_title":     m.movementTitle,
		"movement_number":    m.movementNumber,
		"creators_composers": m.composers,
		"creators_lyricists": m.lyricists,
		"languages":          m.languages,
		"instruments":        m.instruments,
		"copyright":          m.copyright,
		"genres":             m.genres,
	}
}
