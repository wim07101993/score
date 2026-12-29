-- What a piece is called in the collection, for a book that prints it under
-- another title than the score has. Empty for a piece that is called by its
-- score, which is what every entry from before this is.
ALTER TABLE collection_entries ADD COLUMN title TEXT NOT NULL DEFAULT '';
