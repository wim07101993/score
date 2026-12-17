//go:build integration

package integration_test

import (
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

// musicXmlWithRights is a document that says whose rights it is under, twice:
// once about the music and once, over two lines, about the words.
var musicXmlWithRights = strings.Replace(helpers.MusicXmlWithWorkAndMovement,
	"    <creator type=\"lyricist\">Larry Lyricist</creator>\n",
	"    <creator type=\"lyricist\">Larry Lyricist</creator>\n"+
		"    <rights type=\"music\">© 1958 Peer International</rights>\n"+
		"    <rights type=\"words\">Words © 1960\n      Someone &amp; Co</rights>\n", 1)

func TestTheCopyrightIsReadOutOfAnUpload(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	require.NotEqual(t, helpers.MusicXmlWithWorkAndMovement, musicXmlWithRights, "the case is wrong")
	withRights := uuid.New()
	helpers.MustPutScore(t, client, withRights, musicXmlWithRights)
	without := uuid.New()
	helpers.MustPutScore(t, client, without, helpers.MusicXmlWithWorkAndMovement)

	assert.Equal(t, api.NewOptString("© 1958 Peer International\nWords © 1960\nSomeone & Co"),
		mustGetScore(t, client, withRights).Copyright)
	assert.Equal(t, api.NewOptString(""), mustGetScore(t, client, without).Copyright,
		"a document that says nothing has no copyright")
}

func TestCorrectingTheCopyrightWritesItIntoTheDocument(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, musicXmlWithRights)

	metadata := theMetadataOf(mustGetScore(t, client, scoreId))
	metadata.Copyright = api.NewOptString("  © 2026 New Music \n\n© 2026 New Words")
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.Equal(t, api.NewOptString("© 2026 New Music\n© 2026 New Words"), corrected.Copyright,
		"lines are trimmed and a blank one is dropped")
	assert.Equal(t, corrected, mustGetScore(t, client, scoreId))

	want := strings.Replace(musicXmlWithRights,
		"    <rights type=\"music\">© 1958 Peer International</rights>\n"+
			"    <rights type=\"words\">Words © 1960\n      Someone &amp; Co</rights>\n",
		"    <rights>© 2026 New Music</rights>\n"+
			"    <rights>© 2026 New Words</rights>\n", 1)
	assert.Equal(t, want, mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"the rights should be written where they were, and nothing else should change")
}

// TestACorrectionWithoutACopyrightLeavesItAsItIs is the app from before there
// was a copyright correcting a title: it does not send one, and that is not
// saying the score has none.
func TestACorrectionWithoutACopyrightLeavesItAsItIs(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, musicXmlWithRights)
	uploaded := mustGetScore(t, client, scoreId)

	metadata := theMetadataOf(uploaded)
	require.False(t, metadata.Copyright.IsSet(), "the case is wrong: the copyright is sent")
	metadata.Work.Title = "Corrected title"
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.Equal(t, uploaded.Copyright, corrected.Copyright)
	document := mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType)
	assert.Contains(t, document, "<rights type=\"music\">© 1958 Peer International</rights>")
	assert.Contains(t, document, "<rights type=\"words\">Words © 1960\n      Someone &amp; Co</rights>")
}

func TestAnEmptyCopyrightTakesTheRightsOut(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, musicXmlWithRights)

	metadata := theMetadataOf(mustGetScore(t, client, scoreId))
	metadata.Copyright = api.NewOptString("")
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)

	assert.Equal(t, api.NewOptString(""), corrected.Copyright)
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement,
		mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType))
}

// TestTheCopyrightOfScoresStoredBeforeIsReadOutOfTheirDocuments is the
// migration that brought the copyright: the scores already there have theirs
// in their documents, and the first correction of one would otherwise send the
// empty copyright the listing showed and take it out. A document it cannot
// read is left with none rather than failing the migration, and with it the
// start of the server.
func TestTheCopyrightOfScoresStoredBeforeIsReadOutOfTheirDocuments(t *testing.T) {
	t.Parallel()

	databaseUrl, stop, err := helpers.StartEmbeddedPostgres()
	require.NoError(t, err)
	defer stop()

	own := helpers.NewHarness(databaseUrl)
	migrator := helpers.Ensure(t, own.Migrate, "migrate")
	defer func() {
		require.NoError(t, migrator.Cleanup())
	}()
	require.NoError(t, migrator.Dependency.Migrate(17), "failed to migrate to before the copyright")

	pool := helpers.Ensure(t, own.PgxPool, "database pool")
	documents := map[uuid.UUID]string{
		uuid.New(): musicXmlWithRights,
		uuid.New(): "\ufeff" + musicXmlWithRights,
		uuid.New(): helpers.MusicXmlWithWorkAndMovement,
		uuid.New(): "<score-partwise><identification><rights>broken",
	}
	for id, document := range documents {
		_, err := pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, $2)`, id, document)
		require.NoError(t, err)
		_, err = pool.Exec(t.Context(),
			`INSERT INTO scores (id, work_title, lastChangedAt) VALUES ($1, '', $2)`, id, aWhileAgo())
		require.NoError(t, err)
	}

	require.NoError(t, migrator.Dependency.Up(), "failed to apply the copyright migration")

	for id, document := range documents {
		var copyright string
		var lastChangedAt time.Time
		err := pool.QueryRow(t.Context(), `SELECT copyright, lastChangedAt FROM scores WHERE id = $1`, id).
			Scan(&copyright, &lastChangedAt)
		require.NoError(t, err)

		hasRights := strings.Contains(document, "<rights type=\"music\">")
		want := ""
		if hasRights {
			want = "© 1958 Peer International\nWords © 1960\nSomeone & Co"
		}
		assert.Equalf(t, want, copyright, "the copyright of %.40q", document)
		// A device only fetches what changed since it last asked.
		assert.Equalf(t, hasRights, lastChangedAt.After(aWhileAgo().Add(time.Minute)),
			"whether %.40q changed, at %v", document, lastChangedAt)
	}
}
