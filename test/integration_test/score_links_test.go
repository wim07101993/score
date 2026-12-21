//go:build integration

package integration_test

import (
	"fmt"
	"net/http"
	"testing"
	"time"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// somebodyWithALink is whoever a link is handed to: a client that sends no
// token at all, because they have no account to get one with.
func somebodyWithALink(t *testing.T) *helpers.ApiClient {
	t.Helper()

	return helpers.Ensure(t, harness.NewScope().ApiClient, "ApiClient")
}

func mustCreateLink(t *testing.T, client *helpers.ApiClient, scoreId uuid.UUID, days int) *api.Link {
	t.Helper()

	res, err := client.CreateScoreLink(t.Context(),
		&api.WriteLink{ExpiresInDays: days},
		api.CreateScoreLinkParams{ScoreId: scoreId})
	require.NoErrorf(t, err, "failed to make a link to score %s", scoreId)

	link, ok := res.(*api.Link)
	require.Truef(t, ok, "expected a link to score %s, got %#v", scoreId, res)
	return link
}

// mustOpenNothing opens a link the test expects to be turned down, and checks
// that it is turned down as a link that is not there.
func mustOpenNothing(t *testing.T, linkId uuid.UUID, why string) {
	t.Helper()

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{LinkId: linkId})
	require.NoError(t, err)

	notFound, ok := res.(*api.GetLinkNotFound)
	require.Truef(t, ok, "%s, got %#v", why, res)
	assert.Equal(t, api.ProblemDetailsErrorCodeLinkNotFound, notFound.ErrorCode)
}

// What a link is for: a viewer makes one, and whoever they hand it to reads
// the score without proving who they are.
func TestALinkOpensItsScoreForSomebodyWithoutAnAccount(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)

	before := time.Now()
	link := mustCreateLink(t, viewer.ApiClient, scoreId, 7)
	after := time.Now()

	assert.Equal(t, scoreId, link.Score.ID, "the answer to making a link should carry the score it opens")
	// To the second, which is what a moment is written to in an answer.
	assert.Falsef(t, link.ExpiresAt.Before(before.Add(7*24*time.Hour).Truncate(time.Second)),
		"a link made for 7 days should not run out before then, but runs out at %s", link.ExpiresAt)
	assert.Falsef(t, link.ExpiresAt.After(after.Add(7*24*time.Hour)),
		"a link made for 7 days should not outlast them, but runs out at %s", link.ExpiresAt)

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{LinkId: link.ID})
	require.NoError(t, err)
	opened, ok := res.(*api.Link)
	require.Truef(t, ok, "expected the link and its score, got %#v", res)

	asAViewerReadsIt := mustGetScore(t, viewer.ApiClient, scoreId)
	assert.Equal(t, link.ID, opened.ID)
	assert.Equal(t, asAViewerReadsIt.Work, opened.Score.Work)
	assert.Equal(t, asAViewerReadsIt.Movement, opened.Score.Movement)
	assert.Equal(t, asAViewerReadsIt.Creators, opened.Score.Creators)
	assert.True(t, link.ExpiresAt.Equal(opened.ExpiresAt),
		"a link should run out when its maker was told it would: %s, not %s", link.ExpiresAt, opened.ExpiresAt)
}

func TestALinkHandsOverTheDocumentOfItsScore(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)
	link := mustCreateLink(t, viewer.ApiClient, scoreId, 1)

	reader := somebodyWithALink(t)

	res, err := reader.GetLink(t.Context(), api.GetLinkParams{
		LinkId: link.ID,
		Accept: api.NewOptString(helpers.MusicXmlContentType),
	})
	require.NoError(t, err)
	document, ok := res.(*api.GetLinkOKApplicationVndRecordareMusicxml)
	require.Truef(t, ok, "expected the document, got %#v", res)
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement, helpers.MustReadAll(t, document.Data))

	res, err = reader.GetLink(t.Context(), api.GetLinkParams{
		LinkId: link.ID,
		Accept: api.NewOptString(helpers.MusicXmlContentTypeWithXmlSuffix),
	})
	require.NoError(t, err)
	xmlDocument, ok := res.(*api.GetLinkOKApplicationVndRecordareMusicxmlXML)
	require.Truef(t, ok, "expected the document, got %#v", res)
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement, helpers.MustReadAll(t, xmlDocument.Data))
}

// A link points at the score rather than holding a copy of it, so what was
// corrected after it was made is what whoever opens it reads.
func TestALinkOpensTheScoreAsItIsNow(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlTitled("As it was"))

	link := mustCreateLink(t, editor.ApiClient, scoreId, 7)

	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlTitled("As it is"))

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{LinkId: link.ID})
	require.NoError(t, err)
	opened, ok := res.(*api.Link)
	require.Truef(t, ok, "replacing a score should leave its links working, got %#v", res)
	assert.Equal(t, mustGetScore(t, editor.ApiClient, scoreId).Work, opened.Score.Work)
}

// The tags are what the library files a score under, not anything the score
// says, and a link hands over the score rather than the library.
func TestALinkKeepsTheTagsOfTheLibraryToItself(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	metadata := theMetadataOf(mustGetScore(t, editor.ApiClient, scoreId))
	metadata.Tags = []string{"for the wedding of An and Jan"}
	mustPutScoreMetadata(t, editor.ApiClient, scoreId, metadata)

	link := mustCreateLink(t, editor.ApiClient, scoreId, 7)
	assert.Empty(t, link.Score.Tags, "the answer to making a link is what opening it answers")

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{LinkId: link.ID})
	require.NoError(t, err)
	opened, ok := res.(*api.Link)
	require.Truef(t, ok, "got %#v", res)
	assert.Empty(t, opened.Score.Tags, "what a score is filed under is not handed to whoever has a link to it")

	assert.Equal(t, []string{"for the wedding of An and Jan"},
		mustGetScore(t, editor.ApiClient, scoreId).Tags, "the score itself should have kept its tags")
}

// A link is all somebody without an account gets. Everything else stays behind
// the role, the score the link opens included.
func TestALinkOpensNothingButItsScore(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)
	link := mustCreateLink(t, viewer.ApiClient, scoreId, 7)

	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")

	for _, path := range []string{
		fmt.Sprintf("/scores/%s", scoreId),
		fmt.Sprintf("/scores/%s", link.ID),
		"/scores?Changes-Since=2000-01-01T00:00:00Z&Changes-Until=2100-01-01T00:00:00Z",
	} {
		res := raw.Do(t, helpers.Request{Method: http.MethodGet, Path: path})
		assert.Equalf(t, http.StatusUnauthorized, res.StatusCode,
			"GET %s should still ask who is calling: %s", path, res.Text())
	}
}

func TestALinkThatHasRunOutOpensNothing(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)
	link := mustCreateLink(t, viewer.ApiClient, scoreId, 1)

	// Nobody can wait a day in a test, so the day is taken out of the link
	// instead: it is made to have run out a moment ago.
	pool := helpers.Ensure(t, harness.NewScope().PgxPool, "database pool")
	_, err := pool.Exec(t.Context(),
		`UPDATE score_links SET expires_at = now() - interval '1 second' WHERE id = $1`, link.ID.String())
	require.NoError(t, err)

	mustOpenNothing(t, link.ID, "a link that has run out should open nothing")

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{
		LinkId: link.ID,
		Accept: api.NewOptString(helpers.MusicXmlContentType),
	})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetLinkNotFound{}, res,
		"a link that has run out should not hand over the document either, got %#v", res)

	// And it is not kept: the next link that is made, to whichever score, is
	// when the ones that are over are thrown away.
	mustCreateLink(t, viewer.ApiClient, aScore(t), 1)
	assert.Zero(t, harness.CountRows(t, "score_links", link.ID.String()),
		"a link that has run out should be gone once another is made")
}

func TestALinkThatNeverWasOpensNothing(t *testing.T) {
	t.Parallel()

	mustOpenNothing(t, uuid.New(), "an id nobody was given should open nothing")

	// Sent by hand: the generated client only sends ids that are ids.
	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")
	res := raw.Do(t, helpers.Request{Method: http.MethodGet, Path: "/links/not-a-link"})
	assert.Equalf(t, http.StatusBadRequest, res.StatusCode, "got %s", res.Text())
}

// Every link to a score is one of its own: making another leaves the first
// working, and one running out leaves the other.
func TestTheLinksToAScoreRunOutOnTheirOwn(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)

	first := mustCreateLink(t, viewer.ApiClient, scoreId, 1)
	second := mustCreateLink(t, viewer.ApiClient, scoreId, 30)
	require.NotEqual(t, first.ID, second.ID)

	pool := helpers.Ensure(t, harness.NewScope().PgxPool, "database pool")
	_, err := pool.Exec(t.Context(),
		`UPDATE score_links SET expires_at = now() - interval '1 second' WHERE id = $1`, first.ID.String())
	require.NoError(t, err)

	mustOpenNothing(t, first.ID, "the link that has run out should open nothing")

	res, err := somebodyWithALink(t).GetLink(t.Context(), api.GetLinkParams{LinkId: second.ID})
	require.NoError(t, err)
	assert.IsTypef(t, &api.Link{}, res, "the link that has time left should still work, got %#v", res)
}

// A deleted score has nothing left to hand over, so its links go with it.
func TestDeletingAScoreClosesItsLinks(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	link := mustCreateLink(t, editor.ApiClient, scoreId, 7)

	mustDeleteScore(t, editor.ApiClient, scoreId)

	mustOpenNothing(t, link.ID, "a link to a deleted score should open nothing")
	assert.Zero(t, harness.CountRows(t, "score_links", link.ID.String()),
		"the link of a deleted score should be gone")

	// Uploaded again under the same id it is a score again, but not one
	// anybody was handed a link to.
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	mustOpenNothing(t, link.ID, "a link should not come back with a score that does")
}

func TestMakingALinkRequiresTheViewerRole(t *testing.T) {
	t.Parallel()

	scoreId := aScore(t)

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t)

	res, err := client.CreateScoreLink(t.Context(),
		&api.WriteLink{ExpiresInDays: 7}, api.CreateScoreLinkParams{ScoreId: scoreId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.CreateScoreLinkForbidden{}, res,
		"somebody who cannot read a score should not be able to hand it out, got %#v", res)

	raw := helpers.Ensure(t, h.RawClient, "RawClient")
	anonymous := raw.Do(t, helpers.Request{
		Method:      http.MethodPost,
		Path:        fmt.Sprintf("/scores/%s/links", scoreId),
		ContentType: "application/json",
		Body:        `{"expires_in_days":7}`,
	})
	assert.Equalf(t, http.StatusUnauthorized, anonymous.StatusCode,
		"making a link should ask who is calling: %s", anonymous.Text())
}

func TestALinkCannotBeMadeToAScoreThatIsNotThere(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)

	res, err := viewer.CreateScoreLink(t.Context(),
		&api.WriteLink{ExpiresInDays: 7}, api.CreateScoreLinkParams{ScoreId: uuid.New()})
	require.NoError(t, err)

	notFound, ok := res.(*api.CreateScoreLinkNotFound)
	require.Truef(t, ok, "got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeScoreNotFound, notFound.ErrorCode)
}

// There is no link that never runs out, and none that outlives a month.
func TestALinkWorksForADayToAMonth(t *testing.T) {
	t.Parallel()

	viewer := aPlayer(t)
	scoreId := aScore(t)

	// Sent by hand rather than through the generated client: the range is in
	// the spec, so the client would refuse to send it and the server would
	// never get to say no. What this is about is the server saying no.
	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")

	for _, body := range []string{
		`{"expires_in_days":0}`,
		`{"expires_in_days":-7}`,
		`{"expires_in_days":31}`,
		`{"expires_in_days":36500}`,
		`{}`,
	} {
		res := raw.Do(t, helpers.Request{
			Method:      http.MethodPost,
			Path:        fmt.Sprintf("/scores/%s/links", scoreId),
			Token:       tokenOf(t, viewer),
			ContentType: "application/json",
			Body:        body,
		})

		assert.Equalf(t, http.StatusBadRequest, res.StatusCode,
			"a link asked for with %s should be refused: %s", body, res.Text())
	}

	for _, days := range []int{1, 30} {
		link := mustCreateLink(t, viewer.ApiClient, scoreId, days)
		assert.WithinDurationf(t, time.Now().Add(time.Duration(days)*24*time.Hour), link.ExpiresAt, time.Minute,
			"a link made for %d days should run out after them", days)
	}
}
