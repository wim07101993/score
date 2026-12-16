-- Going back forgets which scores were deleted. The scores themselves stay
-- deleted: their documents are gone, and nothing here could bring them back. A
-- device that has not synced since one was deleted goes on holding it, which is
-- what the version without deleting would have done with a score removed by
-- hand.
DROP TABLE IF EXISTS deleted_scores;
