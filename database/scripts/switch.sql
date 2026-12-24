-- Changes ONE switch: whether it is on (yes or no), and its texts. What is left empty stays as it is. The same file run twice gives the same row, and no
-- other row is touched.
-- It adds no switch: one comes with the change that brings the code which asks for its key. Double an apostrophe: 'l''outil'.
\set ON_ERROR_STOP on
\encoding UTF8
\set key            'switch-key'
\set on             ''
\set title_en       ''
\set title_fr       ''
\set off_en         ''
\set off_fr         ''
\set on_en          ''
\set on_fr          ''

BEGIN;
-- an unknown key gives no key here, which the table refuses.
INSERT INTO site.switch (key, is_on, title_en, title_fr, off_en, off_fr, on_en, on_fr)
SELECT present.key,
    coalesce(nullif(:'on', '')::boolean, present.is_on),
    coalesce(nullif(:'title_en', ''), present.title_en),
    coalesce(nullif(:'title_fr', ''), present.title_fr),
    coalesce(nullif(:'off_en', ''), present.off_en),
    coalesce(nullif(:'off_fr', ''), present.off_fr),
    coalesce(nullif(:'on_en', ''), present.on_en),
    coalesce(nullif(:'on_fr', ''), present.on_fr)
FROM (VALUES (:'key')) AS given (key) LEFT JOIN site.switch AS present ON present.key = given.key
ON CONFLICT (key) DO UPDATE SET (is_on, title_en, title_fr, off_en, off_fr, on_en, on_fr)
  = (excluded.is_on, excluded.title_en, excluded.title_fr, excluded.off_en, excluded.off_fr, excluded.on_en, excluded.on_fr)
RETURNING 'changed' AS result, key;

-- every switch as visitors now get it, with the text the pages show at its state.
SELECT key, is_on, title_en, title_fr, CASE WHEN is_on THEN on_en ELSE off_en END AS text_en, CASE WHEN is_on THEN on_fr ELSE off_fr END AS text_fr
FROM pub.switch ORDER BY key;
COMMIT;
