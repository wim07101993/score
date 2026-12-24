//go:build integration

package integration_test

import (
	"net/http"
	"strings"
	"testing"
	"time"

	"score/internal/api"
	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// mustPutScoreMetadata corrects the metadata of a score the test expects to be
// there, and hands back the score as the server says it now reads.
func mustPutScoreMetadata(t *testing.T, client *helpers.ApiClient, scoreId uuid.UUID, metadata *api.WriteScoreMetadata) *api.Score {
	t.Helper()

	res, err := client.PutScoreMetadata(t.Context(), metadata, api.PutScoreMetadataParams{ScoreId: scoreId})
	require.NoErrorf(t, err, "failed to correct the metadata of score %s", scoreId)

	score, ok := res.(*api.Score)
	require.Truef(t, ok, "expected the corrected score %s, got %#v", scoreId, res)
	return score
}

// theMetadataOf is a score's metadata as a client would send it back
// unchanged: the starting point the tests below change one thing about.
func theMetadataOf(score *api.Score) *api.WriteScoreMetadata {
	return &api.WriteScoreMetadata{
		Work:     api.WriteScoreMetadataWork{Title: score.Work.Title, Number: score.Work.Number},
		Movement: api.WriteScoreMetadataMovement{Title: score.Movement.Title, Number: score.Movement.Number},
		Creators: api.WriteScoreMetadataCreators{
			Composers: score.Creators.Composers,
			Lyricists: score.Creators.Lyricists,
		},
		Languages: score.Languages,
		Tags:      score.Tags,
		Copyright: score.Copyright,
		Genres:    score.Genres,
	}
}

// TestCorrectingMetadataWritesTheDocumentAndTheListing is the heart of the
// endpoint: what an editor corrects comes back out of the listing and out of
// the document alike, and nothing else in the document moves.
func TestCorrectingMetadataWritesTheDocumentAndTheListing(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	document := helpers.ExampleMusicXml(t, helpers.ExampleWithWork)
	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, document)

	answered := mustPutScoreMetadata(t, client, scoreId, &api.WriteScoreMetadata{
		Work:     api.WriteScoreMetadataWork{Title: "An die ferne Geliebte", Number: "Op. 98"},
		Movement: api.WriteScoreMetadataMovement{Title: "Auf dem Hügel sitz ich spähend", Number: "1"},
		Creators: api.WriteScoreMetadataCreators{
			Composers: []string{"Ludwig van Beethoven"},
			Lyricists: []string{"Alois Isidor Jeitteles"},
		},
		Languages: []string{"de", "en"},
		Genres:    []string{},
		Tags:      []string{"liederkreis", "voice and piano"},
		Copyright: "Copyright © 2002 MakeMusic, Inc.",
	})

	listed := mustGetScore(t, client, scoreId)
	assert.Equal(t, answered, listed, "the answer should be the score as it is listed afterwards")

	assert.Equal(t, "An die ferne Geliebte", listed.Work.Title, "work title")
	assert.Equal(t, "Op. 98", listed.Work.Number, "work number")
	assert.Equal(t, "Auf dem Hügel sitz ich spähend", listed.Movement.Title, "movement title")
	assert.Equal(t, "1", listed.Movement.Number, "movement number")
	assert.Equal(t, []string{"Ludwig van Beethoven"}, listed.Creators.Composers, "composers")
	assert.Equal(t, []string{"Alois Isidor Jeitteles"}, listed.Creators.Lyricists, "lyricists")
	assert.Equal(t, []string{"liederkreis", "voice and piano"}, listed.Tags, "tags")
	assert.Equal(t, "Copyright © 2002 MakeMusic, Inc.", listed.Copyright, "copyright")
	assert.Equal(t, []string{"de", "en"}, listed.Languages, "languages")
	// Read out of the music, and not written here.
	assert.Equal(t, []string{"voice.vocals", "keyboard.piano"}, listed.Instruments, "instruments")

	want := strings.Replace(document, `    <work-title>An die ferne Geliebte (Page 1)</work-title>
  </work>
  <identification>
    <creator type="composer">Ludwig van Beethoven</creator>
    <creator type="lyricist">Aloys Jeitteles</creator>`, `    <work-title>An die ferne Geliebte</work-title>
  </work>
  <movement-number>1</movement-number>
  <movement-title>Auf dem Hügel sitz ich spähend</movement-title>
  <identification>
    <creator type="composer">Ludwig van Beethoven</creator>
    <creator type="lyricist">Alois Isidor Jeitteles</creator>`, 1)
	require.NotEqual(t, document, want, "the case is wrong: the replacement is not in the document")
	withoutEnglish := want
	want = strings.Replace(want, `    <lyric-language xml:lang="de"/>
`, `    <lyric-language xml:lang="de"/>
    <lyric-language xml:lang="en"/>
`, 1)
	require.NotEqual(t, withoutEnglish, want, "the case is wrong: the language is not in the document")
	assert.Equal(t, want, mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"the document should carry the correction, and nothing else about it should have changed")
}

// TestCorrectingMetadataMovesTheScoreIntoTheNextSyncWindow is what makes a
// correction reach the other devices: they ask for what changed since they
// last asked, and a score whose moment did not move is not in that answer —
// nor would they know that the document they hold is not the one stored.
func TestCorrectingMetadataMovesTheScoreIntoTheNextSyncWindow(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	uploaded := mustGetScore(t, client, scoreId)

	// The window a device that synced right after the upload asks for next. A
	// bound goes out in whole seconds, so it is the second after the upload,
	// and the correction is made once that second has begun.
	since := uploaded.LastChangedAt.Truncate(time.Second).Add(time.Second)
	time.Sleep(time.Until(since) + 10*time.Millisecond)
	require.NotContains(t, idsOf(mustListScores(t, client, since, soon())), scoreId,
		"the case is wrong: the upload is in the window after it")

	metadata := theMetadataOf(uploaded)
	metadata.Tags = []string{"kerst"}
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.True(t, corrected.LastChangedAt.After(uploaded.LastChangedAt),
		"the score should have changed after it was uploaded: %v, then %v",
		uploaded.LastChangedAt, corrected.LastChangedAt)
	assert.Contains(t, idsOf(mustListScores(t, client, since, soon())), scoreId,
		"a corrected score should be in the next window a device asks for")
}

// idsOf is the scores a listing says are there. A score it says was deleted
// is not one of them; deletedIdsOf is.
func idsOf(scores api.GetScoresResponse) []uuid.UUID {
	ids := make([]uuid.UUID, 0, len(scores))
	for _, item := range scores {
		if score, ok := item.GetScore(); ok {
			ids = append(ids, score.ID)
		}
	}
	return ids
}

// deletedIdsOf is the scores a listing says are gone.
func deletedIdsOf(scores api.GetScoresResponse) []uuid.UUID {
	ids := make([]uuid.UUID, 0, len(scores))
	for _, item := range scores {
		if deleted, ok := item.GetDeletedResource(); ok {
			ids = append(ids, deleted.ID)
		}
	}
	return ids
}

func TestCorrectingMetadataTidiesWhatWasTyped(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)

	corrected := mustPutScoreMetadata(t, client, scoreId, &api.WriteScoreMetadata{
		Work:     api.WriteScoreMetadataWork{Title: "  Work title  ", Number: ""},
		Movement: api.WriteScoreMetadataMovement{Title: "", Number: " "},
		Creators: api.WriteScoreMetadataCreators{
			Composers: []string{" Clara Composer", "", "Clara Composer ", "Second Composer"},
			Lyricists: []string{"   "},
		},
		Languages: []string{" nl", "", "nl "},
		Genres:    []string{" Lied", "", "Lied ", "Pop"},
		Tags:      []string{"kerst", " kerst", "", "pop"},
	})

	assert.Equal(t, "Work title", corrected.Work.Title)
	assert.Equal(t, "", corrected.Work.Number)
	assert.Equal(t, "", corrected.Movement.Title)
	assert.Equal(t, "", corrected.Movement.Number)
	assert.Equal(t, []string{"Clara Composer", "Second Composer"}, corrected.Creators.Composers)
	assert.Equal(t, []string{}, corrected.Creators.Lyricists)
	assert.Equal(t, []string{"nl"}, corrected.Languages)
	assert.Equal(t, []string{"kerst", "pop"}, corrected.Tags)
	assert.Equal(t, []string{"Lied", "Pop"}, corrected.Genres)

	document := mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType)
	assert.Contains(t, document, `
  <work>
    <work-title>Work title</work-title>
  </work>
  <identification>
    <creator type="composer">Clara Composer</creator>
    <creator type="composer">Second Composer</creator>
    <miscellaneous>
      <miscellaneous-field name="genre">Lied</miscellaneous-field>
      <miscellaneous-field name="genre">Pop</miscellaneous-field>
    </miscellaneous>
  </identification>
  <defaults>`, "what was cleared should have been taken out of the document")
}

// TestTagsSurviveABetterDocument pins down where the tags live: in the
// listing and not in the document, so that uploading a better scan of a piece
// keeps what it was filed under while everything read out of the document is
// read out of the new one.
func TestTagsSurviveABetterDocument(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	metadata := theMetadataOf(mustGetScore(t, client, scoreId))
	metadata.Tags = []string{"kerst"}
	metadata.Work.Title = "Corrected title"
	mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.NotContains(t, mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType), "kerst",
		"tags are not written into the document")

	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithTwoComposers)

	replaced := mustGetScore(t, client, scoreId)
	assert.Equal(t, []string{"kerst"}, replaced.Tags, "the tags should have survived the upload")
	assert.Equal(t, "Collaboration", replaced.Work.Title,
		"what is in the document should be read out of the new one")
}

func TestCorrectingMetadataRefusesTextNoDocumentCanHold(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	before := mustGetScore(t, client, scoreId)

	metadata := theMetadataOf(before)
	metadata.Creators.Composers = []string{"Bell\u0007"}
	res, err := client.PutScoreMetadata(t.Context(), metadata, api.PutScoreMetadataParams{ScoreId: scoreId})
	require.NoError(t, err)

	refused, ok := res.(*api.PutScoreMetadataBadRequest)
	require.Truef(t, ok, "expected a bad request, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeInvalidScoreMetadata, refused.ErrorCode)

	assert.Equal(t, before, mustGetScore(t, client, scoreId), "a refused correction should change nothing")
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement,
		mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"a refused correction should leave the document alone")
}

func TestCorrectingMetadataRefusesALanguageThatIsNotALanguageCode(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	before := mustGetScore(t, client, scoreId)

	metadata := theMetadataOf(before)
	metadata.Languages = []string{"Dutch"}
	res, err := client.PutScoreMetadata(t.Context(), metadata, api.PutScoreMetadataParams{ScoreId: scoreId})
	require.NoError(t, err)

	refused, ok := res.(*api.PutScoreMetadataBadRequest)
	require.Truef(t, ok, "expected a bad request, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeInvalidScoreMetadata, refused.ErrorCode)
	assert.Equal(t, before, mustGetScore(t, client, scoreId), "a refused correction should change nothing")
}

func TestCorrectingMetadataRefusesABodyThatIsNotMetadata(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	raw := helpers.Ensure(t, h.RawClient, "RawClient")

	token := idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)
	client.Security.Token = token

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)

	res := raw.Do(t, helpers.Request{
		Method:      http.MethodPut,
		Path:        "/scores/" + scoreId.String() + "/metadata",
		Token:       token,
		ContentType: "application/json",
		// Everything but the tags: a correction states all of it.
		Body: `{"work":{"title":"","number":""},"movement":{"title":"","number":""},"creators":{"composers":[],"lyricists":[]},"languages":[],"copyright":"","genres":[]}`,
	})

	assert.Equal(t, http.StatusBadRequest, res.StatusCode, res.Text())
	assert.Equal(t, api.ProblemDetailsErrorCodeInvalidRequest, res.DecodeProblem(t).ErrorCode)
	assert.Equal(t, "Work title", mustGetScore(t, client, scoreId).Work.Title,
		"a refused correction should change nothing")
}

func TestCorrectingTheMetadataOfAnUnknownScoreReturnsNotFound(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	res, err := client.PutScoreMetadata(t.Context(), &api.WriteScoreMetadata{
		Creators:  api.WriteScoreMetadataCreators{Composers: []string{}, Lyricists: []string{}},
		Languages: []string{},
		Genres:    []string{},
		Tags:      []string{},
	}, api.PutScoreMetadataParams{ScoreId: uuid.New()})
	require.NoError(t, err)

	notFound, ok := res.(*api.PutScoreMetadataNotFound)
	require.Truef(t, ok, "expected not found, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeScoreNotFound, notFound.ErrorCode)
}

// TestAddingALyricistAddsOneLineToTheDocument is the smallest correction there
// is, made through the API: one name more is one creator more in the document,
// and every other byte of it is the byte it was.
func TestAddingALyricistAddsOneLineToTheDocument(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	document := helpers.ExampleMusicXml(t, helpers.ExampleWithWork)
	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, document)

	metadata := theMetadataOf(mustGetScore(t, client, scoreId))
	metadata.Creators.Lyricists = append(metadata.Creators.Lyricists, "Second Lyricist")
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.Equal(t, []string{"Aloys Jeitteles", "Second Lyricist"}, corrected.Creators.Lyricists)
	want := strings.Replace(document,
		"<creator type=\"lyricist\">Aloys Jeitteles</creator>\n",
		"<creator type=\"lyricist\">Aloys Jeitteles</creator>\n"+
			"    <creator type=\"lyricist\">Second Lyricist</creator>\n", 1)
	require.NotEqual(t, document, want, "the case is wrong: the lyricist is not in the document")
	assert.Equal(t, want, mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"the document should have gained the lyricist and nothing else")
}

// TestCorrectingAScoreKeepsWhatItsListingDidNotShow is a listing that says
// less than its document: one stored by a server that did not read the
// lyricist. The editor was never shown the lyricist, and correcting the title
// is not asking for them to be taken out of the document; the listing shows
// them afterwards, because it is read out of the document again.
func TestCorrectingAScoreKeepsWhatItsListingDidNotShow(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	document := helpers.ExampleMusicXml(t, helpers.ExampleWithWork)
	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, document)
	_, err := pool.Exec(t.Context(), `UPDATE scores SET creators_lyricists = NULL WHERE id = $1`, scoreId)
	require.NoError(t, err, "failed to store the listing the way an earlier server did")

	shown := mustGetScore(t, client, scoreId)
	require.Empty(t, shown.Creators.Lyricists, "the case is wrong: the listing should show no lyricist")
	metadata := theMetadataOf(shown)
	metadata.Work.Title = "An die ferne Geliebte"
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.Equal(t, "An die ferne Geliebte", corrected.Work.Title)
	assert.Equal(t, []string{"Aloys Jeitteles"}, corrected.Creators.Lyricists,
		"the listing should show the lyricist the document kept")
	assert.Equal(t,
		strings.Replace(document,
			"<work-title>An die ferne Geliebte (Page 1)</work-title>",
			"<work-title>An die ferne Geliebte</work-title>", 1),
		mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"only the title should have changed in the document")
}

// TestAWriteBasedOnAnEarlierOneOnlyWritesWhatItChanged is a second write that
// was queued while the first was being answered. The first kept the lyricist
// the listing did not show, and the listing shows them now; the second still
// carries the lyricists from before, and says so in before. Compared with the
// listing it would read as taking the lyricist out; compared with what it was
// based on it changes the movement title and nothing else.
func TestAWriteBasedOnAnEarlierOneOnlyWritesWhatItChanged(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.ExampleMusicXml(t, helpers.ExampleWithWork))
	_, err := pool.Exec(t.Context(), `UPDATE scores SET creators_lyricists = NULL WHERE id = $1`, scoreId)
	require.NoError(t, err, "failed to store the listing the way an earlier server did")

	shown := theMetadataOf(mustGetScore(t, client, scoreId))
	first := theMetadataOf(mustGetScore(t, client, scoreId))
	first.Work.Title = "An die ferne Geliebte"
	first.Before = api.NewOptWriteScoreMetadataBefore(beforeOf(shown))
	afterFirst := mustPutScoreMetadata(t, client, scoreId, first)
	require.Equal(t, []string{"Aloys Jeitteles"}, afterFirst.Creators.Lyricists,
		"the case is wrong: the first write should have kept the lyricist")

	second := *first
	second.Movement.Title = "Auf dem Hügel sitz ich spähend"
	second.Before = api.NewOptWriteScoreMetadataBefore(beforeOf(first))
	afterSecond := mustPutScoreMetadata(t, client, scoreId, &second)

	assert.Equal(t, []string{"Aloys Jeitteles"}, afterSecond.Creators.Lyricists,
		"a write that did not touch the lyricists should not take them out")
	assert.Equal(t, "Auf dem Hügel sitz ich spähend", afterSecond.Movement.Title)
	assert.Contains(t, mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		`<creator type="lyricist">Aloys Jeitteles</creator>`)
}

// beforeOf is what a client sends as before for metadata it last wrote or was
// shown.
func beforeOf(metadata *api.WriteScoreMetadata) api.WriteScoreMetadataBefore {
	return api.WriteScoreMetadataBefore{
		Work:     api.WriteScoreMetadataBeforeWork{Title: metadata.Work.Title, Number: metadata.Work.Number},
		Movement: api.WriteScoreMetadataBeforeMovement{Title: metadata.Movement.Title, Number: metadata.Movement.Number},
		Creators: api.WriteScoreMetadataBeforeCreators{
			Composers: metadata.Creators.Composers,
			Lyricists: metadata.Creators.Lyricists,
		},
		Languages: metadata.Languages,
		Copyright: metadata.Copyright,
	}
}
