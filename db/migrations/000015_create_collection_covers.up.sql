-- A collection can have cover art: the front of the book it is, a photo of the
-- band whose repertoire it is. Something to find it by at a glance in a list of
-- them, which a title in a list of titles is not.
--
-- It is an image the owner uploads, kept here next to the collection the same
-- way a score's MusicXML is kept next to the score, so that there is one place a
-- collection lives and one backup that holds all of it.
--
-- A table of its own rather than columns on collections. A collection is read
-- at every sync of everyone it is shared with, and the image is changed about
-- once in its life; kept apart, nothing that reads or writes what a collection
-- is ever drags the bytes along, and a collection has at most one cover because
-- the collection is the key.
CREATE TABLE IF NOT EXISTS collection_covers
(
    collection_id UUID PRIMARY KEY REFERENCES collections (id) ON DELETE CASCADE,
    -- What the image is, as it is served back. Only what the server reads
    -- before it stores one: a PNG or a JPEG.
    media_type    TEXT  NOT NULL,
    content       BYTEA NOT NULL,
    -- The SHA-256 of content, in lower-case hex. It goes out with the
    -- collection instead of the image, and a device fetches the image only when
    -- the digest is not one it already has — which is what keeps a cover from
    -- being downloaded again at every sync.
    digest        TEXT  NOT NULL,
    CONSTRAINT collection_covers_media_type_check
        CHECK (media_type IN ('image/png', 'image/jpeg'))
);
