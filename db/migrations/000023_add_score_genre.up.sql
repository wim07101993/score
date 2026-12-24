-- The genre of a score: what the miscellaneous-field called genre in its
-- document says (musicxml.Identification.Genre). Read out of the document on
-- upload and written back into it when an editor corrects it, like the
-- copyright. NULL when the document has none.
--
-- A score uploaded before this whose document says its genre already is listed
-- without one until its metadata is recalculated. Correcting it before then
-- does not take the genre out of the document: only what an editor changed is
-- written.
ALTER TABLE scores ADD COLUMN genre TEXT;
