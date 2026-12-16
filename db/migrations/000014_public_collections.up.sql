-- A collection can be made public: readable by everybody who signs in, rather
-- than only by the addresses it is shared with.
--
-- A book is the kind of thing that is worth more to a whole community than to
-- one band. Sharing it by address means knowing every address up front, and the
-- player who would have wanted the collection is exactly the one whose address
-- nobody thought of. So the owner can say it is everybody's to read instead,
-- and everybody finds it in their sync the way they find one shared with them.
-- It is still the owner's to change, exactly as a shared one is.
--
-- Whether it is public is a fact about the collection that its readers are
-- told, unlike who it is shared with: there is nothing private about the
-- answer, since everybody it applies to can read the collection anyway.
ALTER TABLE collections
    ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT FALSE;

-- Making a collection private again has to reach everybody who could read it
-- only because it was public, the way taking an address off one does (see
-- 000011). Who they are is not known — a public collection is read by whoever
-- signs in — so it cannot be written down per address the way an unshare is.
-- What is written down is when it happened, once, on the collection: the
-- listing answers it as gone from that moment to everybody who is neither its
-- owner nor on its list of addresses.
--
-- Making it public again takes the note away, as sharing with an address again
-- takes away theirs; deleting the collection takes it along with the
-- collection, and is told to everybody itself (below).
ALTER TABLE collections
    ADD COLUMN IF NOT EXISTS made_private_at TIMESTAMPTZ;

-- The public collections are a small part of all of them and are asked about by
-- every listing of every user, so they are indexed on their own.
CREATE INDEX IF NOT EXISTS collections_is_public_idx
    ON collections (lastChangedAt)
    WHERE is_public;
CREATE INDEX IF NOT EXISTS collections_made_private_at_idx
    ON collections (made_private_at)
    WHERE made_private_at IS NOT NULL;

-- A deleted collection keeps who has to hear that it is gone (000012). For one
-- that was ever public that is everybody: it was public when it was deleted, or
-- it was made private before and the note saying so goes with the collection.
ALTER TABLE deleted_collections
    ADD COLUMN IF NOT EXISTS was_public BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS deleted_collections_was_public_idx
    ON deleted_collections (deleted_at)
    WHERE was_public;
