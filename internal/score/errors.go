package score

import (
	"errors"
	"fmt"
)

var (
	ErrScoreNotFound   = errors.New("no score found with the given id")
	ErrInvalidMusicXml = errors.New("invalid music-xml document")
	// ErrInvalidMetadata is metadata that cannot be written into a document:
	// a value holding a character XML has no way of writing down.
	ErrInvalidMetadata = errors.New("invalid score metadata")
	// ErrLinkNotFound is a link that opens nothing: it never was, it has run
	// out, or the score it opened is gone. Which of those it is, is not said,
	// and could not be: a link that is over is not kept.
	ErrLinkNotFound = errors.New("no link found with the given id")
)

// ErrInvalidLink is a link that cannot be made the way it was asked for.
type ErrInvalidLink struct {
	Reason string
}

func (err *ErrInvalidLink) Error() string {
	return fmt.Sprintf("invalid link: %s", err.Reason)
}

// ErrScoreInUse is a score that is not deleted because a set or a collection
// still plays it. Nothing is taken out of somebody's set or collection behind
// their back, so the way to delete such a score is to take it out of those
// first, and this says which they are.
//
// Only the sets and collections the caller can read are named. The others are
// somebody else's, and what they are called is theirs to know: they are
// counted, which is enough for the caller to know there is somebody to ask.
type ErrScoreInUse struct {
	ScoreId          string
	Sets             []SetOrCollection
	Collections      []SetOrCollection
	OtherSets        int
	OtherCollections int
}

func (err *ErrScoreInUse) Error() string {
	return fmt.Sprintf("score %s is in %d sets and %d collections the caller can read, "+
		"and in %d sets and %d collections of other people",
		err.ScoreId, len(err.Sets), len(err.Collections), err.OtherSets, err.OtherCollections)
}
