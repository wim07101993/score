package collection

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

// Collection is a group of scores that belong together without being played in
// any particular order: the pieces a book holds, the repertoire a band can be
// asked for.
//
// It is the other half of what a set is. A set is a gig — the same song may
// come round twice in it, and the order is what is played — while a collection
// is a shelf: order says nothing, and a score is in it or it is not. And a gig
// is the business of the band that plays it, while a shelf is there for
// everybody: any score viewer can read any collection, and its owner and the
// people it is shared with can change it. Everything else is the same, because
// it is the same music: its entries carry the key the group plays a piece in,
// and every player has their own view of every entry.
type Collection struct {
	Id          string `json:"id"`
	Title       string `json:"title"`
	Description string `json:"description"`

	// Entries are the pieces in the collection. They come back by title,
	// because there is no order in a collection to come back in and a list
	// somebody has to look through is a list they should be able to find
	// something in.
	Entries []Entry `json:"entries"`

	// SharedWith holds the addresses of the people who may change the collection
	// besides its owner. It is only filled in for the owner: everybody can read
	// the collection, and whose addresses are on it is not everybody's business.
	SharedWith []string `json:"shared_with"`

	// IsOwner tells the caller whether this collection is theirs: theirs to delete, and
	// to say who may change it.
	IsOwner bool `json:"is_owner"`

	// CanEdit tells the caller whether they may change this collection: it is theirs, or
	// it is shared with them.
	CanEdit bool `json:"can_edit"`

	// IsFavourite is whether the collection is one of the caller's favourites, which is
	// theirs alone.
	IsFavourite bool `json:"is_favourite"`

	LastChangedAt time.Time  `json:"last_changed_at"`
	DeletedAt     *time.Time `json:"deleted_at"`

	// HasCover is whether the collection has cover art. It is all a
	// collection says about its cover: the image, and which one it is, are
	// read on their own, with GetCover.
	HasCover bool `json:"has_cover"`
}

// Cover is a collection's cover art, as it is served.
type Cover struct {
	MediaType string

	// Digest is the SHA-256 of the image, in lower-case hex. The same digest is
	// the same image, which is what makes it the tag a client keeps its copy
	// under.
	Digest string

	Content []byte
}

// Entry is one piece as it stands in a collection.
//
// Everything here but View is the same for everyone:
// it is what the group does with the piece, and it is said by whoever may change
// the collection.
// View is the caller's own and nobody else's.
//
// There is no position. Where a piece comes in a collection is not a thing a
// collection has an answer to, and a number nobody means anything by is a
// number somebody will end up sorting on.
type Entry struct {
	Id string `json:"id"`

	// ScoreId is the piece. A score is in a collection at most once.
	ScoreId string `json:"score_id"`

	// Title is what the piece is called in this collection, when that is not
	// what its score is called. It is empty for a piece called by its score.
	Title string `json:"title"`

	Description string `json:"description"`

	// Transposition is how far the group plays this one from where it is
	// written. It is the arrangement rather than anyone's reading of it.
	Transposition int `json:"transposition"`

	// View is how the caller looks at this entry, which is theirs alone.
	View EntryView `json:"view"`
}

// EntryView is how one player looks at one entry of a collection.
//
// A collection says what the group plays; a view says what one player looks at
// while they play it. Playing a piece a tone down is the group's decision and
// reading it in another key because of the instrument it is played on is the
// player's, so they are two things rather than one: a saxophone player
// transposing their part changes nothing for the pianist, and the pianist
// wanting the piano staff alone on screen changes nothing for the singer.
//
// An entry a player has never looked at differently has the zero value, which
// is the view every entry starts with: as written, every part on screen.
type EntryView struct {
	// Transposition is on top of the entry's rather than instead of it.
	Transposition int      `json:"transposition"`
	HiddenParts   []string `json:"hidden_parts"`
	Zoom          float64  `json:"zoom"`
}

// WriteCollection is what a collection is, as the client states it: what the
// group of pieces is, and who may change it. What is in it is not here — an entry is a resource of its
// own, so a collection is created empty and filled afterwards.
type WriteCollection struct {
	Title       string   `json:"title"`
	Description string   `json:"description"`
	SharedWith  []string `json:"shared_with"`
}

// WriteEntry is one entry as whoever may change the collection states it: what the
// group does with one piece, and nothing about how anybody looks at it. A view
// belongs to a player rather than to a collection, so writing an entry leaves
// every player's view of it alone, the owner's own included.
//
// Which entry it is, is not here either: it is named by whoever writes it, in
// the path. There is no position: a collection has no order to put one in.
//
// What is nil stays what it was, so that a client changing one thing does not
// put back an older version of the rest, which somebody else may have changed
// since. On a new entry it is empty.
type WriteEntry struct {
	// ScoreId is the piece. A score that is already in the collection under
	// another entry is refused: a collection holds a piece once. It is what
	// tells a new entry from a change to one that is there, so a new entry has
	// to have it.
	ScoreId *string `json:"score_id"`

	// Title is what the piece is called in this collection, and empty to call
	// it by its score.
	Title *string `json:"title"`

	// Description is whatever is worth remembering about this one.
	Description   *string `json:"description"`
	Transposition *int    `json:"transposition"`
}

// WriteEntryView is a view as the player states it. There is nothing about a
// view the server decides, so it is the read view whole.
type WriteEntryView struct {
	Transposition int      `json:"transposition"`
	HiddenParts   []string `json:"hidden_parts"`
	Zoom          float64  `json:"zoom"`
}
