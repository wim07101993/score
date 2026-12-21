package score

import (
	"strings"
	"time"
)

// Score is a piece of sheet music as this package knows it: the metadata read
// out of the music-xml document when it was stored.
type Score struct {
	Id            string    `json:"id"`
	Work          Work      `json:"work"`
	Movement      Movement  `json:"movement"`
	Creators      Creators  `json:"creators"`
	Languages     []string  `json:"languages"`
	Instruments   []string  `json:"instruments"`
	LastChangedAt time.Time `json:"last_changed_at"`
	Tags          []string  `json:"tags"`
	// Copyright is what the rights of the document say, a line for each; see
	// musicxml.Identification.Copyright. Empty when it says nothing, which is
	// stored as NULL.
	Copyright string `json:"copyright"`

	// DeletedAt is only set on a score a listing says is gone, and such a
	// score is nothing but its id and this: the same moment as LastChangedAt,
	// so that it is sorted in with the scores that changed.
	DeletedAt *time.Time `json:"deleted_at"`
}

// User is who is asking, as far as the scores need to know: whose sets and
// collections are whose, when a score that is in some of them is not deleted
// and the answer has to say which. Scores themselves belong to nobody.
type User struct {
	Subject string
	Email   string
}

func NewUser(subject, email string) User {
	return User{Subject: subject, Email: NormalizeEmail(email)}
}

func NormalizeEmail(email string) string {
	return strings.ToLower(strings.TrimSpace(email))
}

const (
	// MinLinkDays and MaxLinkDays are how long a link to a score may be asked
	// to work for. There is no link that never runs out, and none that
	// outlives a month: a link is for handing a score to somebody for now, and
	// whoever still needs it later is given another.
	MinLinkDays = 1
	MaxLinkDays = 30
)

// Link is a way of reading one score that asks for no account and no role:
// whoever holds its id can read the score until it expires, and nothing else.
// It is how a score is handed to somebody who is not a viewer.
//
// It points at the score rather than holding any of it, so what it opens is
// the score as it is when it is opened.
type Link struct {
	Id        string
	ScoreId   string
	ExpiresAt time.Time
}

// SetOrCollection is a set or a collection as an answer about a score names
// it: by its id, and by what its owner calls it.
type SetOrCollection struct {
	Id    string
	Title string
}

type Work struct {
	Title  string `json:"title"`
	Number string `json:"number"`
}

type Movement struct {
	Title  string `json:"title"`
	Number string `json:"number"`
}

type Creators struct {
	Composers []string `json:"composers"`
	Lyricists []string `json:"lyricists"`
}

// Metadata is what an editor may say about a score after it has been
// uploaded: what it is called and numbered, who wrote it, whose rights it is
// under, and what it is filed under. What it is played on and what its lyrics
// are in are not here; they are read out of the music, and are changed by
// uploading another document.
type Metadata struct {
	Work     Work
	Movement Movement
	Creators Creators
	Tags     []string
	// Copyright is what the rights of the document should say, a line for
	// each; see musicxml.Identification.Copyright.
	Copyright string
}
