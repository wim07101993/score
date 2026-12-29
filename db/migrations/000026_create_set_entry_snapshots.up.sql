-- The music of an entry as it was when the score was put in the set, so that
-- somebody correcting the score the day before the gig does not change what the
-- band has rehearsed. It stays until the owner of the set asks for the newest.
--
-- Every entry has a copy of its own, which goes when the entry goes, rather
-- than one that is shared between entries and has to be cleaned up after the
-- last of them.
CREATE TABLE IF NOT EXISTS set_entry_snapshots
(
    entry_id UUID PRIMARY KEY REFERENCES set_entries (id) ON DELETE CASCADE,
    digest   TEXT NOT NULL,
    content  TEXT NOT NULL
);

-- The SHA-256 of the document, in lower-case hex. It is how a snapshot is told
-- to be another document than the one in the library without reading either.
ALTER TABLE score_files
    ADD COLUMN IF NOT EXISTS digest TEXT;

UPDATE score_files
SET digest = encode(sha256(convert_to(content, 'UTF8')), 'hex')
WHERE content IS NOT NULL;

-- What a set played until now is lost when the score was changed since. What is
-- there today is the nearest to it.
INSERT INTO set_entry_snapshots (entry_id, digest, content)
SELECT e.id, f.digest, f.content
FROM set_entries AS e
         JOIN score_files AS f ON f.id = e.score_id
WHERE f.digest IS NOT NULL
ON CONFLICT DO NOTHING;
