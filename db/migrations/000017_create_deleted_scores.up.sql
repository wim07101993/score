-- A deleted score leaves its id behind, with when it was deleted, so that the
-- change window can tell every device holding a copy that it is gone.
--
-- Devices sync by asking for what changed since they last asked. A score that
-- simply stopped being there would never turn up in that answer again, and a
-- device that had it would go on listing it for good. This is the same thing
-- deleted_sets and deleted_collections do for those, with less to remember: a
-- score belongs to nobody in particular and is read by every viewer, so there
-- is no owner and nobody it was shared with, only the id and the moment.
--
-- A score that is uploaded again under the same id stops being deleted: its
-- row here goes, and the score is in the window as changed.
CREATE TABLE IF NOT EXISTS deleted_scores
(
    id         UUID PRIMARY KEY,
    deleted_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS deleted_scores_deleted_at_idx ON deleted_scores (deleted_at);
