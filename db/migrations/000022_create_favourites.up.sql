-- A favourite is what one player wants to find back quickly: a score, a set or
-- a collection. It says something about the player and nothing about what they
-- marked, so it is kept next to it, by whose it is, like how they look at an
-- entry.
--
-- One that is not a favourite any more keeps its row. A device asks for what
-- changed since it last asked, and a row that was gone could not tell it that
-- anything did.
CREATE TABLE IF NOT EXISTS score_favourites
(
    score_id        UUID        NOT NULL REFERENCES scores (id) ON DELETE CASCADE,
    user_subject    TEXT        NOT NULL,
    is_favourite    BOOLEAN     NOT NULL,
    last_changed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (score_id, user_subject)
);

CREATE INDEX IF NOT EXISTS score_favourites_user_subject_idx
    ON score_favourites (user_subject);

CREATE TABLE IF NOT EXISTS set_favourites
(
    set_id          UUID        NOT NULL REFERENCES sets (id) ON DELETE CASCADE,
    user_subject    TEXT        NOT NULL,
    is_favourite    BOOLEAN     NOT NULL,
    last_changed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (set_id, user_subject)
);

CREATE INDEX IF NOT EXISTS set_favourites_user_subject_idx
    ON set_favourites (user_subject);

CREATE TABLE IF NOT EXISTS collection_favourites
(
    collection_id   UUID        NOT NULL REFERENCES collections (id) ON DELETE CASCADE,
    user_subject    TEXT        NOT NULL,
    is_favourite    BOOLEAN     NOT NULL,
    last_changed_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (collection_id, user_subject)
);

CREATE INDEX IF NOT EXISTS collection_favourites_user_subject_idx
    ON collection_favourites (user_subject);
