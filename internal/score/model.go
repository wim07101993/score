package score

import "time"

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
// uploaded: what it is called and numbered, who wrote it, and what it is filed
// under. What it is played on and what its lyrics are in are not here; they
// are read out of the music, and are changed by uploading another document.
type Metadata struct {
	Work     Work
	Movement Movement
	Creators Creators
	Tags     []string
}
