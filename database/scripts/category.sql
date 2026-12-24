-- Adds or corrects ONE category of downloads. The same file run twice gives the same row, and no other row is touched.
-- A description is in both languages, or it is empty in both. Double an apostrophe: 'l''outil'.
\set ON_ERROR_STOP on
\encoding UTF8
\set key            'category-key'
\set title_en       ''
\set title_fr       ''
\set description_en ''
\set description_fr ''
\set position       0

BEGIN;
INSERT INTO site.download_category (key, title_en, title_fr, description_en, description_fr, position)
VALUES (:'key', :'title_en', :'title_fr', :'description_en', :'description_fr', :position)
ON CONFLICT (key) DO UPDATE SET (title_en, title_fr, description_en, description_fr, position)
  = (excluded.title_en, excluded.title_fr, excluded.description_en, excluded.description_fr, excluded.position)
RETURNING CASE WHEN old.id IS NULL THEN 'added' ELSE 'corrected' END AS result, key;

-- every category in the page's order. Visitors are not shown one that has no published download.
SELECT category.key, category.title_en, category.title_fr, category.position, count(download.id) AS published
FROM site.download_category AS category LEFT JOIN site.download AS download ON download.category_id = category.id AND download.is_published
GROUP BY category.id ORDER BY category.position, category.id;
COMMIT;
