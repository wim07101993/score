-- What a player pencils on the music of an entry: a breath, a fingering, a
-- circle around the sharp they keep missing. It is theirs alone, like how they
-- look at the entry, and kept next to that rather than in it: the two are
-- written at different moments, and neither write should have to say the other
-- again.
--
-- The strokes are read and written as one, so they are one value rather than a
-- row each.
CREATE TABLE IF NOT EXISTS set_entry_annotations
(
    entry_id        UUID        NOT NULL REFERENCES set_entries (id) ON DELETE CASCADE,
    user_subject    TEXT        NOT NULL,
    strokes         JSONB       NOT NULL,
    last_changed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (entry_id, user_subject)
);

CREATE INDEX IF NOT EXISTS set_entry_annotations_user_subject_idx
    ON set_entry_annotations (user_subject);
