#!/usr/bin/env bash
# Reads the blog's feed, and makes site.blog_post hold the posts it has. rdvba-blog.timer runs it each hour, as rdvba-blog.
# usage: refresh-blog.sh
#
# A feed that can't be reached, is too large, can't be read or has no post that can be kept changes nothing: the last posts stay.
# What the feed says is text from outside. It goes to the database as the one parameter of a statement, so it is never a command of the shell or of SQL.
#
# It connects as rdvba_blog to the database rdvba, unless psql's own variables (PGUSER, PGDATABASE, PGHOST, PGPORT) say otherwise.
set -euo pipefail
export LC_ALL=C
export PGUSER=${PGUSER:-rdvba_blog} PGDATABASE=${PGDATABASE:-rdvba} PGCLIENTENCODING=UTF8

readonly address=https://rubberduckvba.blog/feed/
readonly limit=$((5 * 1024 * 1024))

fail() {
    echo "refresh-blog: $1 The last posts stay." >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export FEED_FILE=$work/feed.xml
: >"$FEED_FILE"

# https only, and no redirect is followed, so no other host is asked. --disable comes first: no .curlrc adds to this.
status=$(curl --disable --silent --show-error --proto '=https' --max-time 60 --max-filesize "$limit" --output "$FEED_FILE" \
    --write-out '%{http_code}' "$address") || fail 'the feed was not received.'
[[ $status == 200 ]] || fail "the feed answered $status."
[[ $(stat --format=%s -- "$FEED_FILE") -le $limit ]] || fail 'the feed is too large.'
[[ -s $FEED_FILE ]] || fail 'the feed is empty.'

# one statement, so the posts change all at once or not at all. It gives the number of posts that the table keeps from the feed.
count=$(psql --no-psqlrc --no-password --quiet --no-align --tuples-only --set=ON_ERROR_STOP=1 --file=- <<'SQL'
\set feed `cat "$FEED_FILE"`
WITH given (body) AS (
    VALUES ($1::text)
), item AS (
    SELECT part.*
    FROM given, XMLTABLE('/rss/channel/item' PASSING (
        -- a document type, which can declare entities, comes before the first element: only rss itself can be that element here.
        CASE WHEN given.body ~ '^([[:space:]]|<\?([^?]|\?+[^?>])*\?+>|<!--([^-]|-[^-])*-->)*<rss[[:space:]>]' THEN XMLPARSE(DOCUMENT given.body) END)
        COLUMNS place FOR ORDINALITY, title text PATH 'title[1]', url text PATH 'link[1]', posted text PATH 'pubDate[1]') AS part
), entry AS (
    SELECT place, btrim(url, E' \t\r\n') AS url, btrim(regexp_replace(title, '\s+', ' ', 'g')) AS title,
        -- the date as RSS writes it, so that a word such as "infinity" or "now" is not one.
        CASE WHEN posted ~ '^\s*(Mon|Tue|Wed|Thu|Fri|Sat|Sun), \d{1,2} (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) [12]\d{3} \d\d:\d\d:\d\d ([+-]\d{4}|GMT)\s*$'
            AND pg_input_is_valid(posted, 'timestamptz') THEN posted::timestamptz END AS posted_at
    FROM item
), post AS (
    -- a post that the table would refuse is left out, so that it doesn't stop the others.
    SELECT DISTINCT ON (url) url, title, posted_at
    FROM entry
    WHERE url ~ '^https://rubberduckvba\.blog/[A-Za-z0-9._~:/?#@!$&''()*+,;=%-]*$' AND char_length(url) <= 2000
        AND title <> '' AND title !~ '[[:cntrl:]]' AND char_length(title) <= 300
        AND posted_at IS NOT NULL
    ORDER BY url, place
), gone AS (
    DELETE FROM site.blog_post
    WHERE EXISTS (SELECT FROM post) AND url NOT IN (SELECT url FROM post)
), kept AS (
    INSERT INTO site.blog_post (url, title, posted_at)
    SELECT url, title, posted_at FROM post
    ON CONFLICT (url) DO UPDATE SET title = excluded.title, posted_at = excluded.posted_at
    RETURNING url
)
SELECT count(*) FROM kept
\bind :feed \g
SQL
) || fail 'the feed could not be read, or the database could not be written.'
[[ $count != 0 ]] || fail 'the feed has no post that can be kept.'

echo "refresh-blog: the feed's posts: $count."
