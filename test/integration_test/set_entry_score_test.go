//go:build integration

package integration_test

import (
	"crypto/sha256"
	"encoding/hex"
	"testing"
	"time"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func digestOf(document string) string {
	digest := sha256.Sum256([]byte(document))
	return hex.EncodeToString(digest[:])
}

func mustGetEntryScore(t *testing.T, client *helpers.ApiClient, setId, entryId uuid.UUID) string {
	t.Helper()
	res, err := client.GetSetEntryScore(t.Context(),
		api.GetSetEntryScoreParams{SetId: setId, EntryId: entryId})
	require.NoError(t, err)
	music, ok := res.(*api.GetSetEntryScoreOK)
	require.Truef(t, ok, "failed to get the score of entry %s: %#v", entryId, res)
	return helpers.MustReadAll(t, music)
}

func TestASetPlaysAScoreAsItWasUntilItsOwnerUpdatesIt(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	editor := anEditor(t).ApiClient
	scoreId, setId := uuid.New(), uuid.New()
	before, after := helpers.MusicXmlTitled("Vóór"), helpers.MusicXmlTitled("Na")
	helpers.MustPutScore(t, editor, scoreId, before)
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Tomorrow", []string{bandMember.Email}))
	entry := helpers.MustFillSet(t, owner.ApiClient, setId, scoreId)[0]
	assert.Equal(t, api.NewNilString(digestOf(before)), entry.ScoreDigest)
	assert.False(t, entry.HasNewerScore)
	helpers.MustPutEntryAnnotations(t, bandMember.ApiClient, setId, entry.ID, helpers.AStroke(1))

	// A window starts on a whole second.
	between := time.Now().Add(time.Second).Truncate(time.Second)
	time.Sleep(time.Until(between) + 10*time.Millisecond)
	helpers.MustPutScore(t, editor, scoreId, after)

	assert.Equal(t, before, mustGetEntryScore(t, bandMember.ApiClient, setId, entry.ID))
	window := api.ListSetsParams{ChangesSince: between, ChangesUntil: soon()}
	for _, player := range []player{owner, bandMember} {
		listed, isListed := helpers.FindSet(helpers.MustListSets(t, player.ApiClient, window), setId)
		require.True(t, isListed, "a sync should bring that there is a newer version")
		assert.True(t, listed.Entries[0].HasNewerScore)
		assert.Equal(t, digestOf(before), listed.Entries[0].ScoreDigest.Value)
	}

	// Writing something else about the entry is not asking for the newer one.
	changed := helpers.TheSameEntry(*entry)
	changed.Description = "slow"
	saved := helpers.MustPutEntry(t, owner.ApiClient, setId, entry.ID, changed)
	assert.True(t, saved.HasNewerScore)
	assert.Equal(t, digestOf(before), saved.ScoreDigest.Value)

	params := api.PutSetEntryScoreParams{SetId: setId, EntryId: entry.ID}
	res, err := bandMember.ApiClient.PutSetEntryScore(t.Context(), params)
	require.NoError(t, err)
	assert.IsType(t, &api.PutSetEntryScoreForbidden{}, res, "only the owner says what is played")

	res, err = owner.ApiClient.PutSetEntryScore(t.Context(), params)
	require.NoError(t, err)
	updated, ok := res.(*api.SetEntry)
	require.Truef(t, ok, "failed to update: %#v", res)
	assert.False(t, updated.HasNewerScore)
	assert.Equal(t, digestOf(after), updated.ScoreDigest.Value)
	assert.Equal(t, "slow", updated.Description)

	assert.Equal(t, after, mustGetEntryScore(t, bandMember.ApiClient, setId, entry.ID))
	theirs := helpers.MustGetSet(t, bandMember.ApiClient, setId).Entries[0]
	assert.False(t, theirs.HasNewerScore)
	assert.Equal(t, []api.Stroke{helpers.AStroke(1)}, theirs.Annotations.Strokes,
		"a corrected score should not cost anybody what they drew")
}

func TestAnEntryThatIsGivenAnotherScorePlaysThatOne(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	editor := anEditor(t).ApiClient
	setId, otherScoreId := uuid.New(), uuid.New()
	other := helpers.MusicXmlTitled("Another")
	helpers.MustPutScore(t, editor, otherScoreId, other)
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Changing", nil))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID

	saved := helpers.MustPutEntry(t, owner.ApiClient, setId, entryId, helpers.AnEntry(otherScoreId, 0))
	assert.Equal(t, digestOf(other), saved.ScoreDigest.Value)
	assert.Equal(t, other, mustGetEntryScore(t, owner.ApiClient, setId, entryId))

	saved = helpers.MustPutEntry(t, owner.ApiClient, setId, entryId, helpers.APaperEntry("On paper", 0))
	assert.True(t, saved.ScoreDigest.Null)
	assert.False(t, saved.HasNewerScore)
	res, err := owner.ApiClient.GetSetEntryScore(t.Context(),
		api.GetSetEntryScoreParams{SetId: setId, EntryId: entryId})
	require.NoError(t, err)
	assert.IsType(t, &api.GetSetEntryScoreNotFound{}, res)
	put, err := owner.ApiClient.PutSetEntryScore(t.Context(),
		api.PutSetEntryScoreParams{SetId: setId, EntryId: entryId})
	require.NoError(t, err)
	assert.IsType(t, &api.PutSetEntryScoreNotFound{}, put)
}

func TestTheScoreOfAnEntryThatCannotBeReadIsNotFound(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)
	setId, otherSetId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Private", nil))
	helpers.MustPutSet(t, owner.ApiClient, otherSetId, helpers.WriteSetOf("Other", nil))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID

	for name, attempt := range map[string]struct {
		client *helpers.ApiClient
		setId  uuid.UUID
	}{
		"somebody else's set": {stranger.ApiClient, setId},
		"another set":         {owner.ApiClient, otherSetId},
	} {
		got, err := attempt.client.GetSetEntryScore(t.Context(),
			api.GetSetEntryScoreParams{SetId: attempt.setId, EntryId: entryId})
		require.NoError(t, err, name)
		assert.IsType(t, &api.GetSetEntryScoreNotFound{}, got, name)
		put, err := attempt.client.PutSetEntryScore(t.Context(),
			api.PutSetEntryScoreParams{SetId: attempt.setId, EntryId: entryId})
		require.NoError(t, err, name)
		assert.IsType(t, &api.PutSetEntryScoreNotFound{}, put, name)
	}
}

func TestEntriesFromBeforeSnapshotsKeepTheScoreOfToday(t *testing.T) {
	t.Parallel()

	databaseUrl, stop, err := helpers.StartEmbeddedPostgres()
	require.NoError(t, err)
	defer stop()
	migrator := helpers.Ensure(t, helpers.NewHarness(databaseUrl).Migrate, "migrate")
	defer func() { require.NoError(t, migrator.Cleanup()) }()
	require.NoError(t, migrator.Dependency.Migrate(25))
	db, err := pgx.Connect(t.Context(), databaseUrl)
	require.NoError(t, err)
	defer func() { _ = db.Close(t.Context()) }()

	document := helpers.MusicXmlTitled("Één")
	scoreId, setId, entryId := uuid.New(), uuid.New(), uuid.New()
	_, err = db.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, $2)`, scoreId, document)
	require.NoError(t, err)
	_, err = db.Exec(t.Context(),
		`INSERT INTO scores (id, work_title, lastChangedAt) VALUES ($1, '', now())`, scoreId)
	require.NoError(t, err)
	_, err = db.Exec(t.Context(),
		`INSERT INTO sets (id, owner_subject, lastChangedAt) VALUES ($1, 'owner', now())`, setId)
	require.NoError(t, err)
	_, err = db.Exec(t.Context(),
		`INSERT INTO set_entries (id, set_id, position, score_id) VALUES ($1, $2, 0, $3)`,
		entryId, setId, scoreId)
	require.NoError(t, err)

	require.NoError(t, migrator.Dependency.Up())

	var digest, content string
	require.NoError(t, db.QueryRow(t.Context(),
		`SELECT digest, content FROM set_entry_snapshots WHERE entry_id = $1`, entryId).
		Scan(&digest, &content))
	assert.Equal(t, document, content)
	assert.Equal(t, digestOf(document), digest)
}
