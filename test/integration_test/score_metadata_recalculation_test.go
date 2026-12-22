//go:build integration

package integration_test

import (
	"context"
	"testing"
	"time"

	"score/internal/api"
	"score/internal/auth"
	"score/internal/score"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// The recalculation tests are not parallel. A recalculation reads every score
// in the database, and would otherwise correct the rows other tests are in
// the middle of looking at; and there is one queue, which a test can only say
// something about while no other test is using it. Each waits for what it
// queued to be over before it ends, so the parallel tests, which run after
// them, never meet a recalculation.

// mustRequestRecalculation queues a recalculation the test expects to be
// accepted, and hands back what the server answered.
func mustRequestRecalculation(t *testing.T, client *helpers.ApiClient) *api.RecalculationHeaders {
	t.Helper()

	res, err := client.RequestMetadataRecalculation(t.Context(), api.RequestMetadataRecalculationParams{})
	require.NoError(t, err, "failed to ask for a recalculation")

	queued, ok := res.(*api.RecalculationHeaders)
	require.Truef(t, ok, "expected the recalculation to be accepted, got %#v", res)
	return queued
}

// mustGetRecalculation reads a recalculation the test expects to be there.
func mustGetRecalculation(t *testing.T, client *helpers.ApiClient, id uuid.UUID) *api.Recalculation {
	t.Helper()

	res, err := client.GetMetadataRecalculation(t.Context(), api.GetMetadataRecalculationParams{RecalculationId: id})
	require.NoErrorf(t, err, "failed to read recalculation %s", id)

	recalculation, ok := res.(*api.Recalculation)
	require.Truef(t, ok, "expected recalculation %s, got %#v", id, res)
	return recalculation
}

// waitForRecalculation follows a recalculation until it is over, and hands
// it back as it ended.
func waitForRecalculation(t *testing.T, client *helpers.ApiClient, id uuid.UUID) *api.Recalculation {
	t.Helper()

	deadline := time.Now().Add(20 * time.Second)
	for {
		recalculation := mustGetRecalculation(t, client, id)
		switch recalculation.State {
		case api.RecalculationStatePending, api.RecalculationStateRunning:
		default:
			return recalculation
		}
		require.Truef(t, time.Now().Before(deadline),
			"recalculation %s is still %s", id, recalculation.State)
		time.Sleep(20 * time.Millisecond)
	}
}

// recalculateEverything queues a recalculation and waits for it to be done.
func recalculateEverything(t *testing.T, client *helpers.ApiClient) *api.Recalculation {
	t.Helper()

	queued := mustRequestRecalculation(t, client)
	done := waitForRecalculation(t, client, queued.Response.ID)
	require.Equal(t, api.RecalculationStateDone, done.State, "the recalculation should be done: %s", done.Error.Or(""))
	return done
}

// insertRecalculation puts a recalculation in the queue the way a server that
// is no longer there left it, five of seven documents in, and takes it out
// again when the test is over.
func insertRecalculation(t *testing.T, pool *pgxpool.Pool, state score.RecalculationState) uuid.UUID {
	t.Helper()

	id := uuid.New()
	_, err := pool.Exec(t.Context(), `
		INSERT INTO metadata_recalculations (id, state, requested_at, started_at, total, scores, changed)
		VALUES ($1, $2, $3, $3, 7, 5, ARRAY[$1]::uuid[])`, id, string(state), aWhileAgo())
	require.NoError(t, err, "failed to put a recalculation in the queue")
	t.Cleanup(func() {
		_, _ = pool.Exec(context.Background(), `DELETE FROM metadata_recalculations WHERE id = $1`, id)
	})
	return id
}

// TestRecalculatingMetadataReadsTheListingOutOfTheDocumentAgain is the listing
// an earlier server stored wrongly: one that put the lyricist among the
// composers and left the lyricists empty. Recalculating makes it say what the
// document says, and leaves the tags, which are in no document, as they were.
func TestRecalculatingMetadataReadsTheListingOutOfTheDocumentAgain(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.ExampleMusicXml(t, helpers.ExampleWithWork))
	uploaded := mustGetScore(t, client, scoreId)
	require.Equal(t, []string{"Aloys Jeitteles"}, uploaded.Creators.Lyricists,
		"the case is wrong: the document should name a lyricist")

	_, err := pool.Exec(t.Context(), `
		UPDATE scores SET
			creators_composers = '{Ludwig van Beethoven, Aloys Jeitteles}',
			creators_lyricists = NULL,
			tags = '{liederkreis}',
			lastChangedAt = $2
		WHERE id = $1`, scoreId, aWhileAgo())
	require.NoError(t, err, "failed to store the listing the way an earlier server did")

	queued := mustRequestRecalculation(t, client)
	assert.Equal(t, api.RecalculationStatePending, queued.Response.State, "it is answered as it was queued")
	assert.Equal(t, "/scores/metadata/recalculations/"+queued.Response.ID.String(), queued.Location)

	done := waitForRecalculation(t, client, queued.Response.ID)
	require.Equal(t, api.RecalculationStateDone, done.State, "the recalculation should be done: %s", done.Error.Or(""))
	assert.Contains(t, done.Changed, scoreId, "the score should be counted as changed")
	assert.NotContains(t, done.Unreadable, scoreId)
	assert.True(t, done.StartedAt.Set, "a recalculation that ran says when it started")
	assert.True(t, done.FinishedAt.Set, "a recalculation that is done says when")
	require.True(t, done.Total.Set, "a recalculation that ran says how many documents there were")
	assert.Equal(t, done.Total.Value, done.Scores, "every document there was should have been read")

	recalculated := mustGetScore(t, client, scoreId)
	assert.Equal(t, []string{"Ludwig van Beethoven"}, recalculated.Creators.Composers, "composers")
	assert.Equal(t, []string{"Aloys Jeitteles"}, recalculated.Creators.Lyricists, "lyricists")
	assert.Equal(t, []string{"liederkreis"}, recalculated.Tags, "the tags should be kept")
	assert.Equal(t, uploaded.Work, recalculated.Work, "work")
	assert.Equal(t, uploaded.Instruments, recalculated.Instruments, "instruments")
	assert.True(t, recalculated.LastChangedAt.After(aWhileAgo()),
		"the score should be in the next sync window")

	again := recalculateEverything(t, client)
	assert.NotContains(t, again.Changed, scoreId,
		"a listing that already says what its document says should not count as changed")
	assert.Equal(t, recalculated, mustGetScore(t, client, scoreId),
		"a listing that already says what its document says should be left alone")
}

// TestRecalculatingMetadataNamesTheDocumentsItCannotRead is a stored document
// the server cannot read any more, and one that is not there at all. Their
// listings are kept, they are named, and the scores beside them are
// recalculated regardless.
func TestRecalculatingMetadataNamesTheDocumentsItCannotRead(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	unreadable := uuid.New()
	_, err := pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, 'not musicxml')`, unreadable)
	require.NoError(t, err)
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, creators_lyricists, lastChangedAt)
		VALUES ($1, 'Kept', '{Somebody}', $2)`, unreadable, aWhileAgo())
	require.NoError(t, err)
	t.Cleanup(func() {
		_, _ = pool.Exec(context.Background(), `DELETE FROM score_files WHERE id = $1`, unreadable)
	})

	// Not a document that says nothing but no document at all: the column
	// allows it, though no upload writes it.
	missing := uuid.New()
	_, err = pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, NULL)`, missing)
	require.NoError(t, err)
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, lastChangedAt) VALUES ($1, 'Missing', $2)`, missing, aWhileAgo())
	require.NoError(t, err)
	t.Cleanup(func() {
		_, _ = pool.Exec(context.Background(), `DELETE FROM score_files WHERE id = $1`, missing)
	})

	readable := uuid.New()
	helpers.MustPutScore(t, client, readable, helpers.ExampleMusicXml(t, helpers.ExampleWithWork))
	_, err = pool.Exec(t.Context(), `UPDATE scores SET creators_lyricists = NULL WHERE id = $1`, readable)
	require.NoError(t, err)

	done := recalculateEverything(t, client)
	assert.Contains(t, done.Unreadable, unreadable)
	assert.Contains(t, done.Unreadable, missing, "a missing document should be named, not stop the run")
	assert.NotContains(t, done.Changed, unreadable)
	assert.Contains(t, done.Changed, readable,
		"the scores beside an unreadable one should still be recalculated")

	kept := mustGetScore(t, client, unreadable)
	assert.Equal(t, "Kept", kept.Work.Title)
	assert.Equal(t, []string{"Somebody"}, kept.Creators.Lyricists)
}

// TestTheRecalculationQueueHoldsOneRunningAndOnePending is the queue: asked
// for while one runs, a recalculation waits; asked for while one waits,
// nothing is queued, and the answer names the one that is waiting.
func TestTheRecalculationQueueHoldsOneRunningAndOnePending(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	// One that runs for as long as the test needs it to: the server cannot
	// start another while it is there, and does not run this one, since it
	// did not start it.
	running := insertRecalculation(t, pool, score.RecalculationRunning)

	waiting := mustRequestRecalculation(t, client)
	t.Cleanup(func() {
		// Cleanups run last in, first out: this one goes before the running
		// one does, so the server never gets to start it.
		_, _ = pool.Exec(context.Background(), `DELETE FROM metadata_recalculations WHERE id = $1`, waiting.Response.ID)
	})
	assert.Equal(t, api.RecalculationStatePending, waiting.Response.State)

	res, err := client.RequestMetadataRecalculation(t.Context(), api.RequestMetadataRecalculationParams{})
	require.NoError(t, err)
	refused, ok := res.(*api.RequestMetadataRecalculationConflict)
	require.Truef(t, ok, "expected the recalculation to be refused while one is waiting, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeRecalculationAlreadyPending, refused.ErrorCode)
	assert.Equal(t, api.NewOptUUID(waiting.Response.ID), refused.RecalculationId,
		"the refusal should name the one that is waiting")

	assert.Equal(t, api.RecalculationStatePending, mustGetRecalculation(t, client, waiting.Response.ID).State,
		"the one asked for while another runs should wait for it")
	assert.Equal(t, api.RecalculationStateRunning, mustGetRecalculation(t, client, running).State)

	var queued int
	require.NoError(t, pool.QueryRow(t.Context(),
		`SELECT count(*) FROM metadata_recalculations WHERE state IN ('pending', 'running')`).Scan(&queued))
	assert.Equal(t, 2, queued, "the queue should hold one running and one pending, and nothing more")
}

// TestARecalculationThatWasRunningIsRunAgain is a server that stopped while it
// ran a recalculation: nothing finished it, so the server that starts runs it
// again, from the start.
func TestARecalculationThatWasRunningIsRunAgain(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	interrupted := insertRecalculation(t, pool, score.RecalculationRunning)

	// A server starting: its own recalculator, beside the one the test server
	// has been running all along.
	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	go score.NewRecalculator(pool).Run(ctx, true)

	done := waitForRecalculation(t, client, interrupted)
	require.Equal(t, api.RecalculationStateDone, done.State, "the recalculation should be done: %s", done.Error.Or(""))
	require.True(t, done.Total.Set)
	assert.Equal(t, done.Total.Value, done.Scores, "it should have been run from the start, over every document")
	assert.NotContains(t, done.Changed, interrupted,
		"what it found before it stopped should be forgotten, since it reads it all again")
	assert.True(t, done.StartedAt.Value.After(aWhileAgo()), "it should say when it started again")
}

// TestARecalculationThatWasRunningCanBeLeftInterrupted is the same server,
// told not to run it again: it is left interrupted, and says why.
func TestARecalculationThatWasRunningCanBeLeftInterrupted(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	interrupted := insertRecalculation(t, pool, score.RecalculationRunning)

	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	go score.NewRecalculator(pool).Run(ctx, false)

	over := waitForRecalculation(t, client, interrupted)
	assert.Equal(t, api.RecalculationStateInterrupted, over.State)
	assert.True(t, over.FinishedAt.Set, "it should say when it was given up")
	assert.NotEmpty(t, over.Error.Or(""), "it should say why it is over")
	assert.Equal(t, 5, over.Scores, "how far it got should be kept")
}

// TestRecalculatingMetadataTakesAnEditor is the role: what everybody reads in
// the listing is not changed, or followed, by somebody who may only read it.
func TestRecalculatingMetadataTakesAnEditor(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer)

	res, err := client.RequestMetadataRecalculation(t.Context(), api.RequestMetadataRecalculationParams{})
	require.NoError(t, err)
	_, ok := res.(*api.RequestMetadataRecalculationForbidden)
	assert.Truef(t, ok, "expected the recalculation to be refused, got %#v", res)

	got, err := client.GetMetadataRecalculation(t.Context(), api.GetMetadataRecalculationParams{RecalculationId: uuid.New()})
	require.NoError(t, err)
	_, ok = got.(*api.GetMetadataRecalculationForbidden)
	assert.Truef(t, ok, "expected following a recalculation to be refused, got %#v", got)
}

// TestARecalculationNobodyAskedForIsNotFound is an id that names nothing.
func TestARecalculationNobodyAskedForIsNotFound(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	res, err := client.GetMetadataRecalculation(t.Context(), api.GetMetadataRecalculationParams{RecalculationId: uuid.New()})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetMetadataRecalculationNotFound)
	require.Truef(t, ok, "expected nothing to be found, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeRecalculationNotFound, notFound.ErrorCode)
}
