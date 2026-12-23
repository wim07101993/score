-- A recalculation reads the metadata of every score out of its document again.
-- It takes as long as the library is large, so it is a job: asked for, queued,
-- run in the background by the server, and looked up by its id.
--
-- The queue is kept short on purpose: at most one running and one pending.
-- Asking while one is pending gets the pending one, and nothing is queued
-- behind it, since a recalculation that starts later already reads everything
-- the one asked for in between would have. The two indexes below are what
-- holds the queue to that, whatever asks at once.
--
-- It is kept here rather than in the server's memory so that it outlives the
-- server: a job that was running when the process stopped is found running
-- when it starts again, and is run again from the start, unless the server is
-- told not to.
CREATE TYPE metadata_recalculation_state AS ENUM (
    'pending',
    'running',
    'done',
    'failed',
    'interrupted'
);

CREATE TABLE IF NOT EXISTS metadata_recalculations
(
    id           UUID PRIMARY KEY,
    state        metadata_recalculation_state NOT NULL,
    requested_at TIMESTAMPTZ NOT NULL,
    started_at   TIMESTAMPTZ,
    finished_at  TIMESTAMPTZ,
    -- How many documents there were to read when it started.
    total        INTEGER,
    -- How many of them it has read, and which scores came out of that listed
    -- differently or not at all. Written as it goes, so that a job can be
    -- followed while it runs.
    scores       INTEGER NOT NULL DEFAULT 0,
    changed      UUID[]  NOT NULL DEFAULT '{}',
    unreadable   UUID[]  NOT NULL DEFAULT '{}',
    -- Why it failed or was interrupted.
    error        TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS metadata_recalculations_one_pending
    ON metadata_recalculations ((true)) WHERE state = 'pending';
CREATE UNIQUE INDEX IF NOT EXISTS metadata_recalculations_one_running
    ON metadata_recalculations ((true)) WHERE state = 'running';
