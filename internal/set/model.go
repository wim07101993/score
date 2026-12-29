package set

import "time"

const (
	MinTransposition = -12
	MaxTransposition = 12
)

const (
	MinZoom     float64 = 0.5
	MaxZoom     float64 = 4
	DefaultZoom float64 = 1
)

type Set struct {
	Id          string `json:"id"`
	Title       string `json:"title"`
	Description string `json:"description"`

	// Entries are in playing order.
	Entries []Entry `json:"entries"`

	// SharedWith holds the addresses the set is readable by. It is only filled
	// in for the owner: who else someone shares with is not the business of the
	// people they share with.
	SharedWith []string `json:"shared_with"`

	// IsOwner tells the caller whether this set is theirs to change.
	IsOwner bool `json:"is_owner"`

	// HasPoster is whether the gig has a poster, and all a set says about it.
	// The poster is a resource of its own — GetPoster — so that the sets,
	// which are synced every time a song moves, never carry any of it.
	HasPoster bool `json:"has_poster"`

	// IsFavourite is whether the set is one of the caller's favourites, which is
	// theirs alone.
	IsFavourite bool `json:"is_favourite"`

	LastChangedAt time.Time  `json:"last_changed_at"`
	DeletedAt     *time.Time `json:"deleted_at"`
}

// Entry is one score as it is played at one point in a gig.
//
// Everything here but View and Strokes is the same for everyone the set is
// shared with: it is what the band does, and it is the owner's to say. Those two
// are the caller's own and nobody else's.
type Entry struct {
	Id string `json:"id"`

	// ScoreId is the score that is played, and nil for a song that has none.
	ScoreId *string `json:"score_id"`

	// ScoreDigest is the SHA-256, in lower-case hex, of the music as the set
	// plays it: as it was when the score was put in, or was last updated by the
	// owner. It is nil for a song without a score.
	ScoreDigest *string `json:"score_digest"`

	// HasNewerScore is whether the library has another version by now.
	HasNewerScore bool `json:"has_newer_score"`

	Description string `json:"description"`

	// Position is where in the running order this one is played, counting from
	// zero. The entries of a set come back in playing order, so it says nothing
	// the order does not; it is here for a client holding one entry on its own.
	Position int `json:"position"`

	// Transposition is how far the band plays this one from where it is
	// written. It is the arrangement rather than anyone's reading of it.
	Transposition int `json:"transposition"`

	// View is how the caller looks at this entry, which is theirs alone.
	View EntryView `json:"view"`

	// Strokes is what the caller has pencilled on the music, in the order they
	// drew it.
	Strokes []Stroke `json:"strokes"`
}

// Stroke is one line of the pencil on the music of an entry.
//
// Music is laid out anew for every screen, so a stroke is held to a place in
// the music rather than on a page: a staff, a measure and a moment in it. The
// JSON names are what it is stored by.
type Stroke struct {
	PartId string `json:"part_id"`

	// Staff counts from one, at the top of the part.
	Staff int `json:"staff"`

	// Measure counts from zero, and is not the number that is printed.
	Measure int `json:"measure"`

	// Position is the moment in the measure, as a fraction of a whole note
	// such as 3/8.
	Position string `json:"position"`

	// Color is that of the pencil, such as #d32f2f, and empty for the plain one.
	Color string `json:"color,omitempty"`

	// Points are how far right of that moment and below the top line of the
	// staff the pencil went, in staff spaces.
	Points [][]float64 `json:"points"`
}

// EntryView is how one player looks at one entry.
//
// A set says what the band plays; a view says what one player looks at while
// they play it. Playing a song a tone down is the band's decision and reading
// it in another key because of the instrument it is played on is the player's,
// so they are two things rather than one: a saxophone player transposing their
// part changes nothing for the pianist, and the pianist wanting the piano staff
// alone on screen changes nothing for the singer.
//
// An entry a player has never looked at differently has the zero value, which
// is the view every entry starts with: as written, every part on screen.
type EntryView struct {
	// Transposition is on top of the entry's rather than instead of it.
	Transposition int      `json:"transposition"`
	HiddenParts   []string `json:"hidden_parts"`
	Zoom          float64  `json:"zoom"`
}

// WriteSet is what a set is, as the client states it: the gig, and who may read
// it. What is played in it is not here — an entry is a resource of its own, so
// a set is created empty and filled afterwards.
type WriteSet struct {
	Title       string   `json:"title"`
	Description string   `json:"description"`
	SharedWith  []string `json:"shared_with"`
}

// WriteEntry is one entry as the owner of the set states it: what the band does
// with one score, and nothing about how anybody looks at it. A view belongs to
// a player rather than to a set, so writing an entry leaves every player's view
// of it alone, the owner's own included.
//
// Which entry it is, is not here either: it is named by whoever writes it, in
// the path.
type WriteEntry struct {
	// ScoreId is the score that is played, and nil for a song that is on paper
	// rather than in here.
	ScoreId       *string `json:"score_id"`
	Description   string  `json:"description"`
	Transposition int     `json:"transposition"`

	// Position is where in the running order it goes, counting from zero. The
	// set is closed up around it, and a place beyond the end of the set is the
	// end of the set rather than a refusal.
	Position int `json:"position"`
}

// WriteEntryView is a view as the player states it. There is nothing about a
// view the server decides, so it is the read view whole.
type WriteEntryView struct {
	Transposition int      `json:"transposition"`
	HiddenParts   []string `json:"hidden_parts"`
	Zoom          float64  `json:"zoom"`
}

// WritePoster is a poster as the owner of a set puts it up: the picture, and
// what they say it is. What the server says about it — its digest — is worked
// out from the picture rather than taken from them.
type WritePoster struct {
	MediaType string
	Content   []byte
}

// PosterImage is the picture a poster is, as it is handed to whoever asks,
// together with the digest that names it.
type PosterImage struct {
	MediaType string
	Content   []byte

	// Digest is the SHA-256 of Content, in lower-case hex. It names this
	// picture and no other, so the same picture uploaded twice has the same
	// one, and a replaced picture never has the digest of the one before:
	// which is what lets a client ask whether the picture it kept is still
	// the poster without fetching it again.
	Digest string
}
