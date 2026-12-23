package score

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"score/internal/storage"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// RecalculationState is where a recalculation is in its life.
type RecalculationState string

const (
	// RecalculationPending is asked for and waiting for the one running to be
	// done. There is at most one.
	RecalculationPending RecalculationState = "pending"
	// RecalculationRunning is being run. There is at most one.
	RecalculationRunning RecalculationState = "running"
	// RecalculationDone read every document there was to read.
	RecalculationDone RecalculationState = "done"
	// RecalculationFailed was stopped by the database failing under it.
	RecalculationFailed RecalculationState = "failed"
	// RecalculationInterrupted was running when the server stopped, and the
	// server was told not to run it again when it started.
	RecalculationInterrupted RecalculationState = "interrupted"
)

// Recalculation is one run, asked for, of reading the metadata of every score
// out of its document again; see Recalculator.
type Recalculation struct {
	Id          string
	State       RecalculationState
	RequestedAt time.Time
	StartedAt   *time.Time
	FinishedAt  *time.Time
	// Total is how many documents there were to read when it started, and nil
	// before it did.
	Total *int
	// Scores is how many of them it has read so far; a score deleted while it
	// ran is not read, and not counted.
	Scores int
	// Changed and Unreadable are the scores it found listed differently than
	// their document says, and corrected, and the ones whose document it could
	// not read, or that said something the listing cannot hold.
	Changed    []string
	Unreadable []string
	// Error is why it failed or was interrupted.
	Error string
}

var ErrRecalculationNotFound = errors.New("no recalculation found with the given id")

// ErrRecalculationPending is a recalculation asked for while one is already
// waiting. Nothing is queued behind that one: it has not started, so it will
// read everything the one asked for would have.
type ErrRecalculationPending struct {
	RecalculationId string
}

func (err *ErrRecalculationPending) Error() string {
	return fmt.Sprintf("recalculation %s is already waiting to run", err.RecalculationId)
}

// pollInterval is how long the Recalculator waits for a job without being
// told about one before it looks anyway. It is told whenever this server is
// asked for one, so this only matters for a job another server put in.
const pollInterval = time.Minute

// Recalculator runs the recalculations that are asked for, one at a time, in
// the background.
//
// A recalculation reads the metadata of every score out of its document again,
// the way an upload reads it today, and corrects each listing that says
// something else; see recalculateMetadataOf. It takes as long as the library
// is large, so it is not done while a request waits: it is asked for, and
// looked up by its id.
//
// The queue is the metadata_recalculations table, which allows one running and
// one pending, and nothing more. It is kept there rather than here so that it
// outlives the process: see Run for what becomes of a recalculation that was
// running when the server stopped.
type Recalculator struct {
	pool *pgxpool.Pool
	wake chan struct{}
}

func NewRecalculator(pool *pgxpool.Pool) *Recalculator {
	return &Recalculator{pool: pool, wake: make(chan struct{}, 1)}
}

// Request queues a recalculation and answers it as it was queued: pending.
// If none is running it starts at once. If one is waiting already it answers
// *ErrRecalculationPending, naming that one, and queues nothing.
func (r *Recalculator) Request(ctx context.Context, db *pgxpool.Conn) (*Recalculation, error) {
	slogctx.Info(ctx, "requesting a recalculation of the metadata of every score")

	// The pending one can start running between being refused for it and
	// asking which it is; then there is room again, and it is asked again.
	for range 3 {
		recalculation, err := scanRecalculation(db.QueryRow(ctx, requestRecalculationQuery, uuid.NewString()))
		if err == nil {
			r.tell()
			return recalculation, nil
		}
		if !storage.IsUniqueViolation(err) {
			return nil, fmt.Errorf("failed to queue the recalculation: %w", err)
		}

		var pending string
		err = db.QueryRow(ctx, `SELECT id::text FROM metadata_recalculations WHERE state = 'pending'`).Scan(&pending)
		switch {
		case err == nil:
			return nil, &ErrRecalculationPending{RecalculationId: pending}
		case !errors.Is(err, pgx.ErrNoRows):
			return nil, fmt.Errorf("failed to look up the recalculation that is waiting: %w", err)
		}
	}
	return nil, errors.New("failed to queue the recalculation: the queue kept changing under it")
}

// GetRecalculation reads one recalculation as it stands. It answers
// ErrRecalculationNotFound when none was asked for under the id.
func GetRecalculation(ctx context.Context, db *pgxpool.Conn, id string) (*Recalculation, error) {
	recalculation, err := scanRecalculation(db.QueryRow(ctx, getRecalculationQuery, id))
	if errors.Is(err, pgx.ErrNoRows) {
		return nil, ErrRecalculationNotFound
	}
	if err != nil {
		return nil, fmt.Errorf("failed to read the recalculation: %w", err)
	}
	return recalculation, nil
}

// tell wakes Run if it is waiting for a job, and does nothing if it is not:
// it looks for the next one when it is done with the one it is on.
func (r *Recalculator) tell() {
	select {
	case r.wake <- struct{}{}:
	default:
	}
}

// Run runs the recalculations as they are asked for, until ctx is done.
//
// It starts with the one that was running when the server stopped, if there
// is one: nothing finished it, so it is run again from the start when
// restartInterrupted says so, and marked interrupted when it does not. A
// recalculation corrects every score on its own, so the scores the
// interrupted one did are corrected either way, and running it again reads
// them again for nothing more than the time it takes.
//
// It assumes it is the only server running recalculations against the
// database: one that is still running a recalculation when another server
// starts would have it taken for interrupted.
func (r *Recalculator) Run(ctx context.Context, restartInterrupted bool) {
	if err := r.takeUpInterrupted(ctx, restartInterrupted); err != nil && ctx.Err() == nil {
		slogctx.Error(ctx, "failed to take up the recalculation that was running when the server stopped",
			slogctx.Err(err))
	}

	for {
		ran, err := r.runNext(ctx)
		if ctx.Err() != nil {
			return
		}
		if err != nil {
			slogctx.Error(ctx, "failed to run the next recalculation", slogctx.Err(err))
		}
		if ran {
			continue
		}
		select {
		case <-ctx.Done():
			return
		case <-r.wake:
		case <-time.After(pollInterval):
		}
	}
}

func (r *Recalculator) takeUpInterrupted(ctx context.Context, restart bool) error {
	if !restart {
		tag, err := r.pool.Exec(ctx, interruptRecalculationQuery)
		if err != nil {
			return err
		}
		if tag.RowsAffected() > 0 {
			slogctx.Warn(ctx, "a recalculation was running when the server stopped, and is not run again")
		}
		return nil
	}

	var id string
	err := r.pool.QueryRow(ctx, restartRecalculationQuery).Scan(&id)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil
	}
	if err != nil {
		return err
	}
	slogctx.Info(ctx, "running again the recalculation that was running when the server stopped",
		slog.String("recalculationId", id))
	r.run(ctx, id)
	return nil
}

// runNext starts the recalculation that is waiting, if there is one and none
// is running, and runs it. It reports whether there was one to run.
func (r *Recalculator) runNext(ctx context.Context) (bool, error) {
	var id string
	err := r.pool.QueryRow(ctx, startRecalculationQuery).Scan(&id)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return false, nil
	case storage.IsUniqueViolation(err):
		// One is running already, on another server.
		return false, nil
	case err != nil:
		return false, fmt.Errorf("failed to start the recalculation that is waiting: %w", err)
	}
	r.run(ctx, id)
	return true, nil
}

// run reads the metadata of every score out of its document again for the
// recalculation with the given id, which is running, and writes down how far
// it got after every score. It is done when every document was read; failed
// when the database fails under it; and left running when ctx is done, so
// that it is found running when the server starts again.
func (r *Recalculator) run(ctx context.Context, id string) {
	ctx = slogctx.With(ctx, slog.String("recalculationId", id))
	slogctx.Info(ctx, "recalculating the metadata of every score")

	err := r.recalculateEveryScore(ctx, id)
	if ctx.Err() != nil {
		slogctx.Warn(ctx, "stopped recalculating with the server; it runs again when the server starts")
		return
	}
	query, args := finishRecalculationQuery, []any{id}
	if err != nil {
		// What went wrong is told in the log: the recalculation is read by
		// every editor, and the error names queries and database codes.
		slogctx.Error(ctx, "the recalculation failed", slogctx.Err(err))
		query, args = failRecalculationQuery, []any{id, failedRecalculationReason}
	}

	// The database may well be what failed, and be failing still. A
	// recalculation left running holds up every one after it, until the server
	// starts again: runNext takes it for one running on another server. So how
	// it ended is written down until it is, or until the server stops and the
	// recalculation is found running when it starts again.
	for wait := time.Second; ; wait = min(2*wait, pollInterval) {
		_, endErr := r.pool.Exec(ctx, query, args...)
		if endErr == nil {
			break
		}
		if ctx.Err() != nil {
			return
		}
		slogctx.Error(ctx, "failed to write down how the recalculation ended; trying again",
			slog.Duration("in", wait),
			slogctx.Err(endErr))
		select {
		case <-ctx.Done():
			return
		case <-time.After(wait):
		}
	}
	if err == nil {
		slogctx.Info(ctx, "recalculated the metadata of every score")
	}
}

func (r *Recalculator) recalculateEveryScore(ctx context.Context, id string) error {
	db, err := r.pool.Acquire(ctx)
	if err != nil {
		return fmt.Errorf("failed to acquire a database connection: %w", err)
	}
	defer db.Release()

	rows, err := db.Query(ctx, `SELECT id::text FROM score_files ORDER BY id`)
	if err != nil {
		return fmt.Errorf("failed to list the scores: %w", err)
	}
	scoreIds, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return fmt.Errorf("failed to read the list of scores: %w", err)
	}
	if _, err := db.Exec(ctx, `UPDATE metadata_recalculations SET total = $2 WHERE id = $1`, id, len(scoreIds)); err != nil {
		return fmt.Errorf("failed to write down how many scores there are: %w", err)
	}

	for _, scoreId := range scoreIds {
		changed, err := recalculateMetadataOf(ctx, db, scoreId)
		unreadable := false
		switch {
		case errors.Is(err, ErrScoreNotFound):
			// Deleted since it was listed: there is nothing left to read.
			continue
		case errors.Is(err, ErrInvalidMusicXml):
			slogctx.Warn(ctx, "could not recalculate the metadata of a score",
				slog.String("scoreId", scoreId),
				slogctx.Err(err))
			unreadable = true
		case err != nil:
			return err
		}

		_, err = db.Exec(ctx, recordRecalculatedScoreQuery, pgx.NamedArgs{
			"id":         id,
			"score":      scoreId,
			"changed":    changed,
			"unreadable": unreadable,
		})
		if err != nil {
			return fmt.Errorf("failed to write down that score %s was recalculated: %w", scoreId, err)
		}
	}
	return nil
}

const recalculationColumns = `
	id::text,
	state::text,
	requested_at,
	started_at,
	finished_at,
	total,
	scores,
	changed::text[],
	unreadable::text[],
	error
`

func scanRecalculation(row pgx.Row) (*Recalculation, error) {
	var (
		recalculation Recalculation
		state         string
		total         *int32
		errorText     *string
	)
	err := row.Scan(
		&recalculation.Id,
		&state,
		&recalculation.RequestedAt,
		&recalculation.StartedAt,
		&recalculation.FinishedAt,
		&total,
		&recalculation.Scores,
		&recalculation.Changed,
		&recalculation.Unreadable,
		&errorText,
	)
	if err != nil {
		return nil, err
	}
	recalculation.State = RecalculationState(state)
	if total != nil {
		t := int(*total)
		recalculation.Total = &t
	}
	if errorText != nil {
		recalculation.Error = *errorText
	}
	return &recalculation, nil
}

// One pending at most is held to by metadata_recalculations_one_pending: a
// second one is refused as a unique violation.
const requestRecalculationQuery = `
	INSERT INTO metadata_recalculations (id, state, requested_at)
	VALUES ($1, 'pending', NOW())
	RETURNING ` + recalculationColumns

const getRecalculationQuery = `
	SELECT ` + recalculationColumns + `
	FROM metadata_recalculations
	WHERE id = $1
`

// There is one pending at most, so this starts one at most; and one running at
// most is held to by metadata_recalculations_one_running, so it is refused as
// a unique violation while another is running.
const startRecalculationQuery = `
	UPDATE metadata_recalculations
	SET state = 'running', started_at = NOW()
	WHERE state = 'pending'
	RETURNING id::text
`

const restartRecalculationQuery = `
	UPDATE metadata_recalculations
	SET started_at = NOW(), total = NULL, scores = 0, changed = '{}', unreadable = '{}'
	WHERE state = 'running'
	RETURNING id::text
`

const interruptRecalculationQuery = `
	UPDATE metadata_recalculations
	SET state = 'interrupted', finished_at = NOW(),
		error = 'the server stopped while it ran, and was told not to run it again'
	WHERE state = 'running'
`

const recordRecalculatedScoreQuery = `
	UPDATE metadata_recalculations
	SET scores = scores + 1,
		changed = CASE WHEN @changed THEN array_append(changed, @score::uuid) ELSE changed END,
		unreadable = CASE WHEN @unreadable THEN array_append(unreadable, @score::uuid) ELSE unreadable END
	WHERE id = @id
`

const finishRecalculationQuery = `
	UPDATE metadata_recalculations
	SET state = 'done', finished_at = NOW()
	WHERE id = $1
`

// failedRecalculationReason is the error a failed recalculation answers with.
const failedRecalculationReason = "it stopped on an error; the server log says which"

const failRecalculationQuery = `
	UPDATE metadata_recalculations
	SET state = 'failed', finished_at = NOW(), error = $2
	WHERE id = $1
`
