-- A link to a score: a way of reading that one score which asks for no account
-- and no role, and which stops working by itself.
--
-- Everything else here is read by a score_viewer, and a set or a collection is
-- shared by address with somebody who is one. A link is for whoever is not: it
-- is made by somebody who can read the score, and whoever holds its id can read
-- that score until expires_at, and nothing else.
--
-- The id is the whole of what it takes, so the server makes it up, at random,
-- where every other id in here is the client's to name. It is kept as it is
-- rather than as a hash of it: what a link opens is in this same database, so
-- whoever can read the id here can read the score here just as well.
--
-- A link points at the score and holds nothing of it. Opened, it reads the
-- score as it is then, and it goes when the score goes: a deleted score has
-- nothing left to hand over.
--
-- created_by is the subject of whoever made the link, and created_at when.
-- Neither is handed out. They are kept so that a door that stands open to
-- people without an account has on record who opened it.
--
-- A link that has run out is no use to anybody, and nothing is told about one:
-- it is answered the way a link that never was is. So the ones that are over
-- are thrown away, whenever a new one is made, rather than kept. The index on
-- expires_at is what finds them; the one on score_id is what finds the links
-- of a score that is deleted.
CREATE TABLE IF NOT EXISTS score_links
(
    id         UUID        PRIMARY KEY,
    score_id   UUID        NOT NULL REFERENCES scores (id) ON DELETE CASCADE,
    created_by TEXT        NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS score_links_score_id_idx ON score_links (score_id);
CREATE INDEX IF NOT EXISTS score_links_expires_at_idx ON score_links (expires_at);
