-- The genres of a score: what the miscellaneous-fields called genre in its
-- document say (musicxml.Identification.Genres). Read out of the document on
-- upload and written back into it when an editor corrects them, like the
-- composers. NULL when the document has none.
--
-- A score uploaded before this whose document says its genres already is
-- listed without them until its metadata is recalculated. Correcting it before
-- then does not take them out of the document: only what an editor changed is
-- written.
ALTER TABLE scores ADD COLUMN genres TEXT[];
