-- Adds or corrects ONE version of a file. The same file run twice gives the same row, and no other row is touched.
-- To withdraw a version, run its own file again with published set to no. Double an apostrophe: 'l''outil'.
\set ON_ERROR_STOP on
\encoding UTF8
\set category       'category-key'
\set file_name      'file.zip'
\set version        '0.0.0'
\set released_on    '2026-01-31'
\set url            'https://'
\set size_bytes     0
\set sha256         ''
\set title_en       ''
\set title_fr       ''
\set description_en ''
\set description_fr ''
\set position       0
\set published      yes

BEGIN;
INSERT INTO site.download (category_id, file_name, version, released_on, url, size_bytes, sha256,
    title_en, title_fr, description_en, description_fr, position, is_published)
VALUES ((SELECT id FROM site.download_category WHERE key = :'category'), :'file_name', :'version', :'released_on', :'url', :size_bytes, :'sha256',
    :'title_en', :'title_fr', :'description_en', :'description_fr', :position, :'published')
ON CONFLICT (file_name, version) DO UPDATE SET (category_id, released_on, url, size_bytes, sha256,
    title_en, title_fr, description_en, description_fr, position, is_published)
  = (excluded.category_id, excluded.released_on, excluded.url, excluded.size_bytes, excluded.sha256,
    excluded.title_en, excluded.title_fr, excluded.description_en, excluded.description_fr, excluded.position, excluded.is_published)
RETURNING CASE WHEN old.id IS NULL THEN 'added' ELSE 'corrected' END AS result, file_name, version;

SELECT version, released_on, is_published AS published,
    id IS NOT DISTINCT FROM (SELECT id FROM pub.download WHERE file_name = :'file_name' ORDER BY released_on DESC NULLS LAST, id DESC LIMIT 1) AS is_the_link
FROM site.download WHERE file_name = :'file_name' ORDER BY released_on DESC NULLS LAST, id DESC;
COMMIT;
