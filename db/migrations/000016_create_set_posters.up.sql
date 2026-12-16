-- The poster of a gig: a picture the owner of a set puts up, and everyone the
-- set is shared with sees.
--
-- It is a table of its own rather than columns on sets, for the same reason a
-- score's document is kept apart from its metadata in score_files: every
-- listing of the sets reads every row of sets, and none of them wants a picture
-- of several megabytes dragged along with it. All a set says about its poster
-- is whether it has one, which is whether there is a row here; the rest is only
-- ever read by the requests for the poster itself.
--
-- There is at most one per set, so the set's id is the key. It goes when the
-- set goes: a deleted set is moved to deleted_sets with nothing but its id and
-- who it was shared with, and one that is brought back comes back empty,
-- poster and all.
--
-- digest is the SHA-256 of content, in lower-case hex, and the poster's entity
-- tag. It is worked out once, when the picture is stored, because it is what
-- every client's If-None-Match is compared against to know whether there is
-- anything to send.
--
-- width and height are the size of the picture as the server read it when it
-- was put up. They are not handed out: they are kept so that what the server
-- checked the picture against is on record with it.
CREATE TABLE IF NOT EXISTS set_posters
(
    set_id     UUID    PRIMARY KEY REFERENCES sets (id) ON DELETE CASCADE,
    media_type TEXT    NOT NULL,
    width      INT     NOT NULL,
    height     INT     NOT NULL,
    digest     TEXT    NOT NULL,
    content    BYTEA   NOT NULL
);
