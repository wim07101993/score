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
	// Genres is what the document says it is; see
	// musicxml.Identification.Genres. Empty when it says nothing, which is
	// stored as NULL.
	Genres []string `json:"genres"`

	// IsFavourite is whether the score is one of the caller's favourites, which
	// is theirs alone.
	IsFavourite bool `json:"is_favourite"`

	// DeletedAt is only set on a score a listing says is gone, and such a
	// score is nothing but its id and this: the same moment as LastChangedAt,
	// so that it is sorted in with the scores that changed.
	DeletedAt *time.Time `json:"deleted_at"`
}

// User is who is asking, as far as the scores need to know: whose favourites
// are whose, and whose sets are whose, when a score that is in some of them is
// not deleted and the answer has to say which. Scores themselves belong to
// nobody.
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
// uploaded: what it is called and numbered, who wrote it, what its lyrics are
// in, its genres, whose rights it is under, and what it is filed under. What it
// is played on is not here; it is read out of the music, and is changed by
// uploading another document.
type Metadata struct {
	Work     Work
	Movement Movement
	Creators Creators
	// Languages are the language codes of the lyrics, such as nl; see
	// musicxml.Defaults.LyricLanguages.
	Languages []string
	Tags      []string
	// Copyright is what the rights of the document should say, a line for
	// each; see musicxml.Identification.Copyright.
	Copyright string
	// Genres is what the document should say it is; see
	// musicxml.Identification.Genres.
	Genres []string
}
