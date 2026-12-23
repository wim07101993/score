-- Going back makes every collection its owner's alone: who it was shared with
-- before is not known any more. A device that synced one of somebody else's
-- goes on holding it, since nothing here knows whose devices those are.

ALTER TABLE deleted_collections
    ADD COLUMN IF NOT EXISTS shared_with TEXT[] NOT NULL DEFAULT '{}';
CREATE INDEX IF NOT EXISTS deleted_collections_owner_subject_idx ON deleted_collections (owner_subject);
CREATE INDEX IF NOT EXISTS deleted_collections_shared_with_idx ON deleted_collections USING GIN (shared_with);

CREATE TABLE IF NOT EXISTS collection_shares
(
    collection_id UUID NOT NULL REFERENCES collections (id) ON DELETE CASCADE,
    email         TEXT NOT NULL,
    PRIMARY KEY (collection_id, email)
);

CREATE INDEX IF NOT EXISTS collection_shares_email_idx ON collection_shares (email);

CREATE TABLE IF NOT EXISTS collection_unshares
(
    collection_id UUID        NOT NULL REFERENCES collections (id) ON DELETE CASCADE,
    email         TEXT        NOT NULL,
    unshared_at   TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (collection_id, email)
);

CREATE INDEX IF NOT EXISTS collection_unshares_email_idx ON collection_unshares (email);
