-- Every collection is there for everybody who may look at scores, and sharing
-- one with an address is letting that person change it. Sets stay with their
-- owner and the people they are shared with.
--
-- The shares there are were given for reading, which everybody can do now, and
-- nobody meant them for changing anything. So they all go, and who may change a
-- collection is for its owner to say anew.
DELETE FROM collection_shares;

-- A device asks for what changed since it last asked, and has never been told
-- of a collection that was not shared with it. So all of them count as changed
-- now, which is what brings them to every device at its next sync.
UPDATE collections
SET lastChangedAt = now();

-- Taking somebody off does not take anything away from their devices any more:
-- they go on reading it like everybody else.
DROP TABLE IF EXISTS collection_unshares;

-- Everybody could read a collection, so everybody is told it is gone.
DROP INDEX IF EXISTS deleted_collections_shared_with_idx;
DROP INDEX IF EXISTS deleted_collections_owner_subject_idx;
ALTER TABLE deleted_collections
    DROP COLUMN IF EXISTS shared_with;
