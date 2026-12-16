package score

import "errors"

var (
	ErrScoreNotFound   = errors.New("no score found with the given id")
	ErrInvalidMusicXml = errors.New("invalid music-xml document")
	// ErrInvalidMetadata is metadata that cannot be written into a document:
	// a value holding a character XML has no way of writing down.
	ErrInvalidMetadata = errors.New("invalid score metadata")
)
