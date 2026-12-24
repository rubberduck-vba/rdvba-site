-- Adds or corrects ONE message. The same file run twice gives the same row, and no other row is touched. A time with no offset is in UTC.
-- To withdraw a message, run its own file again with shown set to no. A browser remembers a closed message by its key: a new message has a new key.
-- Double an apostrophe: 'l''outil'.
\set ON_ERROR_STOP on
\encoding UTF8
\set key            'message-key'
\set kind           'info'
\set starts_at      '2026-01-31 08:00'
\set ends_at        '2026-02-28 20:00'
\set text_en        ''
\set text_fr        ''
\set shown          yes

BEGIN;
SET LOCAL timezone = 'UTC';
INSERT INTO site.message (key, kind, starts_at, ends_at, text_en, text_fr, is_shown)
VALUES (:'key', :'kind', :'starts_at', :'ends_at', :'text_en', :'text_fr', :'shown')
ON CONFLICT (key) DO UPDATE SET (kind, starts_at, ends_at, text_en, text_fr, is_shown)
  = (excluded.kind, excluded.starts_at, excluded.ends_at, excluded.text_en, excluded.text_fr, excluded.is_shown)
RETURNING CASE WHEN old.key IS NULL THEN 'added' ELSE 'corrected' END AS result, key;

-- the message that visitors now get: of those that show, the latest to start. No row when none shows.
SELECT key, kind, text_en, text_fr FROM pub.message ORDER BY starts_at DESC, key LIMIT 1;
COMMIT;
