-- Going back makes every collection private again, and forgets that any of
-- them ever was public. A device that synced one only because it was public
-- keeps a collection it can no longer read, which is how it is for an unshare
-- before 000011.
DROP INDEX IF EXISTS deleted_collections_was_public_idx;
ALTER TABLE deleted_collections
    DROP COLUMN IF EXISTS was_public;

DROP INDEX IF EXISTS collections_made_private_at_idx;
DROP INDEX IF EXISTS collections_is_public_idx;
ALTER TABLE collections
    DROP COLUMN IF EXISTS made_private_at;
ALTER TABLE collections
    DROP COLUMN IF EXISTS is_public;
