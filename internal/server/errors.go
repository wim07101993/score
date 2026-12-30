package server

import (
	"net/http"

	"score/internal/api"
)

var (
	ErrUnsupportedMediaType = api.NewProblemDetailsError(
		http.StatusUnsupportedMediaType,
		api.ProblemDetailsErrorCodeUnsupportedMediaType,
		"content-type not supported",
	)
	ErrEndpointNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeEndpointNotFound,
		"no such endpoint",
	)
	ErrMethodNotAllowed = api.NewProblemDetailsError(
		http.StatusMethodNotAllowed,
		api.ProblemDetailsErrorCodeMethodNotAllowed,
		"method not allowed on this endpoint",
	)

	ErrScoreNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeScoreNotFound,
		"no score found with the given id",
	)
	ErrInvalidMusicXml = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidMusicXML,
		"invalid music xml",
	)
	ErrInvalidScoreMetadata = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidScoreMetadata,
		"the metadata holds something that cannot be written into a music xml document",
	)
	// ErrScoreInUse is a score that is not deleted because a set or a
	// collection plays it. It is a conflict for the same reason
	// ErrScoreAlreadyInCollection is: there is nothing wrong with the request,
	// it is at odds with what is stored. What it is at odds with goes along
	// with it, as the sets and collections the caller can read and a count of
	// the ones they cannot.
	ErrScoreInUse = api.NewProblemDetailsError(
		http.StatusConflict,
		api.ProblemDetailsErrorCodeScoreInUse,
		"the score is in a set or a collection; take it out of those before deleting it",
	)
	ErrRequestBodyTooLarge = api.NewProblemDetailsError(
		http.StatusRequestEntityTooLarge,
		api.ProblemDetailsErrorCodeRequestBodyTooLarge,
		"request body is larger than this server reads",
	)

	ErrSetNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeSetNotFound,
		"no set found with the given id",
	)
	// ErrSetEntryNotFound is the answer to writing a view of an entry that is
	// not there, is not in the set that was named, or is in a set the caller
	// cannot read. Telling those apart would answer questions about other
	// people's sets.
	ErrSetEntryNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeSetEntryNotFound,
		"no entry found with the given id in the given set",
	)
	// ErrNotSetOwner is only ever the answer to writing a set that is shared
	// with the caller. Reading one they may not see at all is ErrSetNotFound:
	// saying "not yours" about a set would say that it exists.
	ErrNotSetOwner = api.NewProblemDetailsError(
		http.StatusForbidden,
		api.ProblemDetailsErrorCodeNotSetOwner,
		"only the owner of a set can change it",
	)
	// ErrSetPosterNotFound is a set the caller can read that has no poster. A
	// set they cannot read is ErrSetNotFound, poster or not.
	ErrSetPosterNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeSetPosterNotFound,
		"the set has no poster",
	)
	ErrInvalidSetPoster = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidSetPoster,
		"invalid set poster",
	)
	ErrInvalidSet = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidSet,
		"invalid set",
	)
	ErrInvalidSetEntry = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidSetEntry,
		"invalid set entry",
	)
	ErrUnknownScore = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeUnknownScore,
		"the set names a score that does not exist",
	)

	ErrCollectionNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeCollectionNotFound,
		"no collection found with the given id",
	)
	// ErrCollectionEntryNotFound is the answer to changing an entry, or writing
	// a view of one, that is not there or is not in the collection that was
	// named.
	ErrCollectionEntryNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeCollectionEntryNotFound,
		"no entry found with the given id in the given collection",
	)
	// ErrNotCollectionEditor is the answer to writing a collection the caller
	// neither owns nor was given to change. Its code says owner, from when only
	// the owner could: the installed apps know it by that.
	ErrNotCollectionEditor = api.NewProblemDetailsError(
		http.StatusForbidden,
		api.ProblemDetailsErrorCodeNotCollectionOwner,
		"only the owner of a collection and the people it is shared with can change it",
	)
	ErrInvalidCollection = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidCollection,
		"invalid collection",
	)
	ErrInvalidCollectionEntry = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidCollectionEntry,
		"invalid collection entry",
	)
	ErrUnknownScoreInCollection = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeUnknownScore,
		"the collection names a score that does not exist",
	)
	// ErrScoreAlreadyInCollection is the one refusal a set has no equivalent
	// of: a collection holds a piece once. It is a conflict rather than a bad
	// request because there is nothing wrong with what was sent — it is at odds
	// with what is already stored, and the `entryId` it carries is the entry
	// the score is already in, which is what the caller wanted.
	ErrScoreAlreadyInCollection = api.NewProblemDetailsError(
		http.StatusConflict,
		api.ProblemDetailsErrorCodeScoreAlreadyInCollection,
		"the collection already holds this score",
	)
	// ErrCollectionCoverNotFound is a collection the caller can read that has
	// no cover. One they cannot read is ErrCollectionNotFound, cover or not.
	ErrCollectionCoverNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeCollectionCoverNotFound,
		"the collection has no cover",
	)
	ErrInvalidCollectionCover = api.NewProblemDetailsError(
		http.StatusBadRequest,
		api.ProblemDetailsErrorCodeInvalidCollectionCover,
		"invalid collection cover",
	)

	ErrSoundNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeSoundNotFound,
		"no sounds found of the instrument with the given name",
	)
	ErrGetSound = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get the sounds of an instrument",
	)

	ErrReadRequestBody = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to read request body",
	)
	ErrGetScore = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get score",
	)
	ErrSaveScore = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save score",
	)
	ErrSaveScoreMetadata = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the metadata of the score",
	)
	ErrRequestMetadataRecalculation = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to queue a recalculation of the metadata of the scores",
	)
	ErrGetMetadataRecalculation = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to read the recalculation",
	)
	// ErrRecalculationAlreadyPending is a recalculation asked for while one is
	// already waiting; it carries that one's id as recalculationId.
	ErrRecalculationAlreadyPending = api.NewProblemDetailsError(
		http.StatusConflict,
		api.ProblemDetailsErrorCodeRecalculationAlreadyPending,
		"a recalculation is already waiting to run",
	)
	ErrRecalculationNotFound = api.NewProblemDetailsError(
		http.StatusNotFound,
		api.ProblemDetailsErrorCodeRecalculationNotFound,
		"no recalculation found with the given id",
	)
	ErrDeleteScore = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete score",
	)
	ErrListScores = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get scores page",
	)
	ErrSaveScoreFavourite = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save whether a score is a favourite",
	)
	ErrGetSet = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get set",
	)
	ErrSaveSet = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save set",
	)
	ErrDeleteSet = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete set",
	)
	ErrListSets = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get sets page",
	)
	ErrSaveSetEntry = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the entry of a set",
	)
	ErrDeleteSetEntry = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete the entry of a set",
	)
	ErrSaveSetEntryView = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the view of a set entry",
	)
	ErrSaveSetEntryAnnotations = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save what is drawn on a set entry",
	)
	ErrGetSetEntryScore = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get the score of a set entry",
	)
	ErrUpdateSetEntryScore = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to update the score of a set entry",
	)
	ErrGetSetPoster = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get the poster of a set",
	)
	ErrSaveSetPoster = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the poster of a set",
	)
	ErrDeleteSetPoster = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete the poster of a set",
	)
	ErrSaveSetFavourite = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save whether a set is a favourite",
	)
	ErrGetCollection = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get collection",
	)
	ErrSaveCollection = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save collection",
	)
	ErrDeleteCollection = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete collection",
	)
	ErrListCollections = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get collections page",
	)
	ErrSaveCollectionEntry = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the entry of a collection",
	)
	ErrDeleteCollectionEntry = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete the entry of a collection",
	)
	ErrSaveCollectionEntryView = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the view of a collection entry",
	)
	ErrGetCollectionCover = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to get the cover of a collection",
	)
	ErrSaveCollectionCover = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save the cover of a collection",
	)
	ErrDeleteCollectionCover = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to delete the cover of a collection",
	)
	ErrSaveCollectionFavourite = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"failed to save whether a collection is a favourite",
	)
	// ErrNoUserInfo is a request that got past the security handler without a
	// caller on it. Nothing should be able to arrange that, so it is a fault
	// here rather than anything the caller can act on.
	ErrNoUserInfo = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"no user info on an authenticated request",
	)

	ErrUnknown = api.NewProblemDetailsError(
		http.StatusInternalServerError,
		api.ProblemDetailsErrorCodeInternalError,
		"an unknown error occurred",
	)
)
