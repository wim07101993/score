ALTER TABLE score_files
    DROP COLUMN IF EXISTS digest;

DROP TABLE IF EXISTS set_entry_snapshots;
