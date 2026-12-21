-- What a score does not have is NULL in the nullable columns of scores: a work
-- without a number, a score without lyricists or without a copyright. Until
-- now only the copyright was written that way; the rest were written as an
-- empty text or an empty list, and the scores stored before are brought in
-- line.
--
-- Nothing a device is told changes, since NULL is read back as the empty
-- value, so the moments of the scores stay where they are.
UPDATE scores SET
    work_number        = NULLIF(work_number, ''),
    movement_number    = NULLIF(movement_number, ''),
    movement_title     = NULLIF(movement_title, ''),
    creators_composers = NULLIF(creators_composers, '{}'),
    creators_lyricists = NULLIF(creators_lyricists, '{}'),
    languages          = NULLIF(languages, '{}'),
    instruments        = NULLIF(instruments, '{}'),
    tags               = NULLIF(tags, '{}');
