-- The copyright of a score: what the rights elements of its document say, a
-- line for each line of each, without the space around them and without the
-- blank ones (musicxml.Identification.Copyright). Read out of the document on
-- upload and written back into it when an editor corrects it, like the
-- creators. NULL when the document has none.
ALTER TABLE scores ADD COLUMN copyright TEXT;

-- The scores uploaded before this have it in their documents already. Left
-- NULL here, the first correction of one would send the empty copyright the
-- listing shows and take the rights out of the document. So it is read out of
-- them now, the way an upload reads it.
--
-- A score that turns out to have one has changed, as far as a device is
-- concerned: its copy says nothing about a copyright, and it only fetches a
-- score again when the score is in the window of what changed since it last
-- asked. So its moment moves too.
--
-- A document Postgres cannot read as XML is skipped rather than failing the
-- migration, and with it the start of the server: it has no copyright until
-- it is uploaded again. A byte order mark in front is not XML, and is
-- set aside first.
--
-- The documents are sorted out first, in a step of their own: were the check
-- in the same WHERE as the parsing, nothing would hold the planner to running
-- it before a document it should have kept out is parsed.
WITH readable AS MATERIALIZED (
    SELECT id, regexp_replace(content, '^\uFEFF', '') AS content
    FROM score_files
    WHERE xml_is_well_formed_document(regexp_replace(content, '^\uFEFF', ''))
),
rights AS (
    SELECT
        readable.id,
        string_agg(btrim(lines.line), E'\n' ORDER BY element.position, lines.number) AS copyright
    FROM readable
    CROSS JOIN LATERAL XMLTABLE(
        '/score-partwise/identification/rights'
        PASSING XMLPARSE(DOCUMENT readable.content)
        COLUMNS position FOR ORDINALITY, value TEXT PATH '.'
    ) AS element
    CROSS JOIN LATERAL regexp_split_to_table(element.value, E'\n')
        WITH ORDINALITY AS lines(line, number)
    WHERE btrim(lines.line) <> ''
    GROUP BY readable.id
)
UPDATE scores
SET copyright = rights.copyright,
    lastChangedAt = NOW()
FROM rights
WHERE scores.id = rights.id;
