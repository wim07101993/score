-- Every collection is there for everybody who may look at scores. A book is
-- worth more to all the players who would want it than to the ones whose
-- address somebody thought of, so there is nobody left to share one with, and
-- nobody to take off it. A set is still shared by address: a gig is the
-- business of the band that plays it.
--
-- A device asks for what changed since it last asked, and has never been told
-- of a collection that was not shared with it. So all of them count as changed
-- now, which is what brings them to every device at its next sync.
UPDATE collections
SET lastChangedAt = now();

DROP TABLE IF EXISTS collection_shares;
DROP TABLE IF EXISTS collection_unshares;

-- Everybody could read a collection, so everybody is told that it is gone.
DROP INDEX IF EXISTS deleted_collections_shared_with_idx;
DROP INDEX IF EXISTS deleted_collections_owner_subject_idx;
ALTER TABLE deleted_collections
    DROP COLUMN IF EXISTS shared_with;
