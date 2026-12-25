#!/usr/bin/env bash
# Makes the database as the README says, applies the changes, and tries what each user can and can't do. All its data is invented.
# It runs as root in the container that set-up-server.sh has set up, in GitHub Actions only.
set -euo pipefail
export LC_ALL=C
umask 022

[[ ${GITHUB_ACTIONS:-} == true ]] || { echo 'test-database: this makes a database and its users. It runs in GitHub Actions only.' >&2; exit 1; }

source=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
chmod 755 "$work"
cp -r "$source" "$work/database"
cd "$work"
log=/var/log/postgresql/rdvba.log
failures=0
postgres --version

# --- helpers

declare -A system_user=([rdvba_owner]=rdvba-deploy [rdvba_open]=rdvba-web [rdvba_blog]=rdvba-blog [rdvba_site]=rdvba-test [postgres]=postgres)

# as <system user> <command...>
as() {
    runuser -u "$1" -- env PGHOST=/var/run/postgresql "${@:2}"
}

passed() {
    echo "ok      $1"
}

failed() {
    echo "FAILED  $1"
    [[ -z ${2:-} ]] || printf '%s\n' "$2" | sed 's/^/        /'
    failures=$((failures + 1))
}

# query <database user> <sql>: the rows, or the error as its code alone
query() {
    as "${system_user[$1]}" psql --no-psqlrc --no-password --quiet --no-align --tuples-only \
        --set=ON_ERROR_STOP=1 --set=VERBOSITY=sqlstate --username="$1" --dbname=rdvba --command="$2" 2>&1
}

# allowed <database user> <what> <the rows expected> <sql>
allowed() {
    local found
    if found=$(query "$1" "$4") && [[ $found == "$3" ]]; then passed "$1: $2"; else failed "$1: $2" "$found"; fi
}

# refused <database user> <what> <sql>: 42501 is PostgreSQL's "insufficient privilege", and no other error counts
refused() {
    local found
    if found=$(query "$1" "$3"); then
        failed "$1 can't $2" "it was allowed: $found"
    elif [[ $found == *'ERROR:  42501'* ]]; then
        passed "$1 can't $2"
    else
        failed "$1 can't $2" "$found"
    fi
}

# breaks_rule <what> <the error's code> <sql>: the owner's change to a row is refused by a rule of the table
breaks_rule() {
    local found
    if found=$(query rdvba_owner "$3"); then
        failed "a rule refuses $1" "it was allowed: $found"
    elif [[ $found == *"ERROR:  $2"* ]]; then
        passed "a rule refuses $1"
    else
        failed "a rule refuses $1" "$found"
    fi
}

# no_way_in <system user> <the refusal expected> <psql's options...>
no_way_in() {
    local found
    if found=$(as "$1" psql --no-psqlrc --no-password --command='SELECT 1' "${@:3}" 2>&1); then
        failed "$1 can't connect with ${*:3}" 'it was allowed'
    elif [[ $found == *"$2"* ]]; then
        passed "$1 can't connect with ${*:3}"
    else
        failed "$1 can't connect with ${*:3}" "$found"
    fi
}

# apply [folder]
apply() {
    as rdvba-deploy "$work/database/apply-database.sh" "$@"
}

set_up() {
    as postgres psql --no-psqlrc --quiet --file="$work/database/server/setup.sql"
}

# everything the server holds, without the two lines that pg_dump makes different each time
snapshot() {
    as postgres pg_dumpall | grep -vE '^\\(un)?restrict '
}

# same_as_before <what> <the snapshot before>
same_as_before() {
    snapshot >after.sql
    if found=$(diff "$2" after.sql); then passed "$1"; else failed "$1" "$found"; fi
}

# applies <what> <folder>
applies() {
    local found
    if found=$(apply "$2" 2>&1); then passed "$1"; else failed "$1" "$found"; fi
}

# refuses <what> <part of the message> <folder>: the script fails for that reason, and the server is as it was
refuses() {
    local found
    snapshot >before.sql
    if found=$(apply "$3" 2>&1); then
        failed "$1" "it was applied: $found"
    elif [[ $found == *"$2"* ]]; then
        passed "$1"
    else
        failed "$1" "$found"
    fi
    same_as_before "$1: nothing changed" before.sql
}

# --- setting up, twice

set_up
apply
snapshot >before.sql
if grep -q 'CREATE TABLE site.schema_change' before.sql; then passed 'the snapshot has the tables'; else failed 'the snapshot has the tables'; fi
set_up
apply
same_as_before 'a second run changes nothing' before.sql

changes=("$source"/*.sql)
count=${#changes[@]}
recorded=$(for change in "${changes[@]}"; do
    sum=$(sha256sum <"$change")
    echo "$(basename "$change") ${sum%% *}"
done)
allowed rdvba_owner 'each change has its line, with its checksum' "$recorded" "SELECT name || ' ' || sha256 FROM site.schema_change ORDER BY number"

allowed rdvba_owner 'accented letters have a lower case' 'éçœ' "SELECT lower('ÉÇŒ')"

# --- who connects

no_way_in rdvba-web 'Peer authentication failed' --username=rdvba_site --dbname=rdvba
no_way_in rdvba-web 'Peer authentication failed' --username=rdvba_owner --dbname=rdvba
no_way_in rdvba-web 'Peer authentication failed' --username=postgres --dbname=rdvba
no_way_in rdvba-blog 'Peer authentication failed' --username=rdvba_open --dbname=rdvba
no_way_in rdvba-web 'no pg_hba.conf entry' --username=rdvba_open --dbname=postgres
no_way_in rdvba-web 'Connection refused' --username=rdvba_open --dbname=rdvba --host=127.0.0.1

# --- the rights, all of them

grep -vE '^(#|$)' "$source/tests/rights.txt" | sort >expected.txt
as postgres psql --no-psqlrc --no-align --tuples-only --set=ON_ERROR_STOP=1 --dbname=rdvba --file="$work/database/tests/rights.sql" | sort >found.txt
if found=$(diff expected.txt found.txt); then
    passed 'the rights are those of rights.txt'
else
    failed 'the rights are those of rights.txt (< is missing in PostgreSQL, > is not in the file)' "$found"
fi

# --- the rights, tried

# an invented table and its view, made by the owner as a change would
query rdvba_owner "
    CREATE TABLE site.test_item (id integer PRIMARY KEY, title text NOT NULL, is_published boolean NOT NULL);
    INSERT INTO site.test_item VALUES (1, 'Published', true), (2, 'Draft', false);
    CREATE VIEW pub.test_item WITH (security_barrier) AS SELECT id, title FROM site.test_item WHERE is_published;
    CREATE FUNCTION site.test_function() RETURNS integer LANGUAGE sql AS 'SELECT 1';"

for user in rdvba_open rdvba_site; do
    allowed "$user" 'reads a view of pub, without the drafts' 'Published' 'SELECT title FROM pub.test_item'
    refused "$user" 'write through a view' "UPDATE pub.test_item SET title = 'Changed'"
done
refused rdvba_blog 'read pub' 'SELECT title FROM pub.test_item'

for user in rdvba_open rdvba_site rdvba_blog; do
    allowed "$user" 'has 5 seconds for a statement' '5s' 'SHOW statement_timeout'
    allowed "$user" 'has 2 seconds for a lock' '2s' 'SHOW lock_timeout'
    refused "$user" 'read a table that no change opened to it' 'SELECT title FROM site.test_item'
    refused "$user" 'run a function that no change opened to it' 'SELECT site.test_function()'
    refused "$user" 'read the list of changes' 'SELECT name FROM site.schema_change'
    refused "$user" 'edit the list of changes' 'DELETE FROM site.schema_change'
    refused "$user" 'make a table in site' 'CREATE TABLE site.mine (id integer)'
    refused "$user" 'make a table in pub' 'CREATE TABLE pub.mine (id integer)'
    refused "$user" 'make a table in public' 'CREATE TABLE public.mine (id integer)'
    refused "$user" 'make a temporary table' 'CREATE TEMPORARY TABLE mine (id integer)'
    refused "$user" 'make a schema' 'CREATE SCHEMA mine'
    refused "$user" 'make a large object' 'SELECT lo_create(0)'
    refused "$user" 'make a user' 'CREATE ROLE mine'
    refused "$user" 'become the owner' 'SET ROLE rdvba_owner'
done

# --- the downloads

# invented rows: a tool with two published versions and a draft of the next, and a category that has only a draft
query rdvba_owner "
    INSERT INTO site.download_category (key, title_en, title_fr, description_en, description_fr, position) VALUES
        ('invented-tools', 'Tools', 'Outils', 'Invented.', 'Inventés.', 1),
        ('invented-drafts', 'Drafts', 'Brouillons', 'Invented.', 'Inventés.', 2);
    INSERT INTO site.download (category_id, title_en, title_fr, description_en, description_fr, version, url, file_name, size_bytes, sha256, is_published)
    SELECT category.id, 'Tool', 'Outil', 'Invented.', 'Inventé.', given.version, given.url, given.file_name, given.size_bytes, given.sha256, given.is_published
    FROM (VALUES
        ('invented-tools', '1.0', 'https://github.com/invented/tool/releases/download/v1/tool.zip', 'tool.zip', 1000, repeat('a1', 32), true),
        ('invented-tools', '2.0', 'https://rubberduckvba.ca/invented/tool.zip', 'tool.zip', 2000, repeat('b2', 32), true),
        ('invented-tools', '3.0', 'https://github.com/invented/tool/releases/download/v3/tool.zip', 'tool.zip', NULL, NULL, false),
        ('invented-drafts', '0.1', 'https://github.com/invented/other/releases/download/v0/other.zip', 'other.zip', NULL, NULL, false)
    ) AS given (key, version, url, file_name, size_bytes, sha256, is_published)
    JOIN site.download_category AS category USING (key)
    ORDER BY given.version;"

for user in rdvba_open rdvba_site; do
    allowed "$user" 'reads the published downloads, and no draft' $'tool.zip 1.0\ntool.zip 2.0' "SELECT file_name || ' ' || version FROM pub.download ORDER BY version"
    allowed "$user" 'reads the categories, and none that has only drafts' 'invented-tools' 'SELECT key FROM pub.download_category'
done
for user in rdvba_open rdvba_site rdvba_blog; do
    refused "$user" 'read the table of downloads' 'SELECT version FROM site.download'
    refused "$user" 'read the table of categories' 'SELECT key FROM site.download_category'
    refused "$user" 'edit a download' "UPDATE pub.download SET url = 'https://github.com/invented/changed'"
    refused "$user" 'delete a download' 'DELETE FROM pub.download'
    refused "$user" 'edit a category' "UPDATE pub.download_category SET title_en = 'Changed'"
    refused "$user" 'delete a category' 'DELETE FROM pub.download_category'
done
refused rdvba_blog 'read the published downloads' 'SELECT version FROM pub.download'
refused rdvba_blog 'read the categories' 'SELECT key FROM pub.download_category'

# each one changes a row that follows every rule, so only the rule it names can refuse it
breaks_rule 'an address that only looks like GitHub' 23514 "UPDATE site.download SET url = 'https://github.com@elsewhere.example/tool.zip' WHERE version = '1.0'"
breaks_rule 'an address without https' 23514 "UPDATE site.download SET url = 'http://github.com/invented/tool.zip' WHERE version = '1.0'"
breaks_rule 'a file name with a folder' 23514 "UPDATE site.download SET file_name = '../tool.zip' WHERE version = '1.0'"
breaks_rule 'an empty file' 23514 "UPDATE site.download SET size_bytes = 0 WHERE version = '1.0'"
breaks_rule 'a checksum that is not a SHA-256' 23514 "UPDATE site.download SET sha256 = 'a1' WHERE version = '1.0'"
breaks_rule 'a published download without its size' 23514 "UPDATE site.download SET size_bytes = NULL WHERE version = '1.0'"
breaks_rule 'a published download without its checksum' 23514 "UPDATE site.download SET sha256 = NULL WHERE version = '1.0'"
breaks_rule 'to publish a draft that has neither' 23514 "UPDATE site.download SET is_published = true WHERE version = '3.0'"
breaks_rule 'a version of a file added twice' 23505 "UPDATE site.download SET version = '2.0' WHERE version = '1.0'"
breaks_rule 'a download with no French title' 23514 "UPDATE site.download SET title_fr = ' ' WHERE version = '1.0'"
breaks_rule 'a description in English only' 23514 "UPDATE site.download SET description_en = 'Invented', description_fr = '' WHERE version = '1.0'"
allowed rdvba_owner 'can leave a description out, in both languages' '3.0' "UPDATE site.download SET description_en = '', description_fr = '' WHERE version = '3.0' RETURNING version"
breaks_rule 'an empty version' 23514 "UPDATE site.download SET version = '' WHERE version = '1.0'"
breaks_rule 'a category with no English title' 23514 "UPDATE site.download_category SET title_en = '' WHERE key = 'invented-tools'"
breaks_rule 'a category described in French only' 23514 "UPDATE site.download_category SET description_en = '', description_fr = 'Inventé' WHERE key = 'invented-tools'"
breaks_rule 'a key with a space' 23514 "UPDATE site.download_category SET key = 'invented tools' WHERE key = 'invented-tools'"
breaks_rule 'a key used twice' 23505 "UPDATE site.download_category SET key = 'invented-tools' WHERE key = 'invented-drafts'"
breaks_rule 'to delete a category that has downloads' 23503 "DELETE FROM site.download_category WHERE key = 'invented-tools'"

# scripts/download.sql, as the README says to run it. fill <template's name> <value>: a copy keeps the last value given
cp "$source/scripts/download.sql" filled.sql
fill() {
    grep -q "^\\\\set $1 " filled.sql || { echo "test-database: the template has no $1." >&2; exit 1; }
    sed -i "s|^\\\\set $1 .*|\\\\set $1 '$2'|" filled.sql
}
run_script() {
    as rdvba-deploy psql -X -U rdvba_owner -d rdvba --no-align --tuples-only -f - <"$1" 2>&1
}
downloads="SELECT download FROM site.download ORDER BY id"

query rdvba_owner "$downloads" >before.txt
for refused_script in "$source/scripts/download.sql" filled.sql; do
    if found=$(run_script "$refused_script"); then failed 'the script refuses a template left unfilled, or an unknown category' "$found"
    elif [[ $found == *'violates'* ]]; then passed 'the script refuses a template left unfilled, or an unknown category'
    else failed 'the script refuses a template left unfilled, or an unknown category' "$found"; fi
    fill file_name tool.zip
    fill version 4.0
    fill released_on 2026-01-31
    fill url https://github.com/invented/tool/releases/download/v4/tool.zip
    fill size_bytes 4000
    fill sha256 "$(printf 'c3%.0s' {1..32})"
    fill title_en Tool
    fill title_fr "L''outil"
    fill description_en Invented.
    fill description_fr Inventé.
done
if found=$(diff before.txt <(query rdvba_owner "$downloads")); then passed 'and changes nothing'; else failed 'and changes nothing' "$found"; fi

fill category invented-tools
found=$(run_script filled.sql) || true
if [[ $found == *'added|tool.zip|4.0'*'4.0|2026-01-31|t|t'*'2.0||t|f'* ]]; then passed 'the script adds a version, and says which one the address gives'; else failed 'the script adds a version, and says which one the address gives' "$found"; fi
query rdvba_owner "$downloads" >added.txt
if found=$(diff before.txt <(grep -v ',4.0,' added.txt)); then passed 'and changes no other row'; else failed 'and changes no other row' "$found"; fi
allowed rdvba_open 'reads the version that the script added' "L'outil" "SELECT title_fr FROM pub.download WHERE version = '4.0'"

found=$(run_script filled.sql) || true
if [[ $found == *'corrected|tool.zip|4.0'* ]]; then passed 'the script runs again'; else failed 'the script runs again' "$found"; fi
if found=$(diff added.txt <(query rdvba_owner "$downloads")); then passed 'and gives the same row'; else failed 'and gives the same row' "$found"; fi

fill published no
found=$(run_script filled.sql) || true
if [[ $found == *'4.0|2026-01-31|f|f'*'2.0||t|t'* ]]; then passed 'the script withdraws a version'; else failed 'the script withdraws a version' "$found"; fi
allowed rdvba_open 'no longer reads it' '0' "SELECT count(*) FROM pub.download WHERE version = '4.0'"

# scripts/category.sql, run the same way
cp "$source/scripts/category.sql" filled.sql
categories="SELECT download_category FROM site.download_category ORDER BY id"
query rdvba_owner "$categories" >before.txt
if found=$(run_script filled.sql); then failed 'the category script refuses a template left unfilled' "$found"
elif [[ $found == *'violates check constraint'* ]]; then passed 'the category script refuses a template left unfilled'
else failed 'the category script refuses a template left unfilled' "$found"; fi
if found=$(diff before.txt <(query rdvba_owner "$categories")); then passed 'and changes nothing'; else failed 'and changes nothing' "$found"; fi

fill key invented-manuals
fill title_en Manuals
fill title_fr "Guides de l''outil"
fill description_en Invented.
fill description_fr Inventés.
fill position 3
found=$(run_script filled.sql) || true
if [[ $found == *'added|invented-manuals'*'invented-tools|Tools|Outils|1|2'*'invented-drafts|Drafts|Brouillons|2|0'*"invented-manuals|Manuals|Guides de l'outil|3|0"* ]]; then
    passed 'the script adds a category, and lists each one with its published downloads'
else failed 'the script adds a category, and lists each one with its published downloads' "$found"; fi
query rdvba_owner "$categories" >added.txt
found=$(run_script filled.sql) || true
if [[ $found == *'corrected|invented-manuals'* ]]; then passed 'the category script runs again'; else failed 'the category script runs again' "$found"; fi
if found=$(diff added.txt <(query rdvba_owner "$categories")); then passed 'and gives the same row'; else failed 'and gives the same row' "$found"; fi

fill title_en Handbooks
fill title_fr "Manuels de l''outil"
fill description_en Corrected.
fill description_fr Corrigés.
fill position 0
found=$(run_script filled.sql) || true
if [[ $found == *'corrected|invented-manuals'*"invented-manuals|Handbooks|Manuels de l'outil|0|0"*'invented-tools|'* ]]; then
    passed 'the script corrects a category, and lists it at its new position'
else failed 'the script corrects a category, and lists it at its new position' "$found"; fi
allowed rdvba_owner 'and its descriptions are the new ones' 'Corrected. Corrigés.' \
    "SELECT description_en || ' ' || description_fr FROM site.download_category WHERE key = 'invented-manuals'"
if found=$(diff before.txt <(query rdvba_owner "$categories" | grep -v ',invented-manuals,')); then passed 'and changes no other category'
else failed 'and changes no other category' "$found"; fi

# the category that the script made takes a download from scripts/download.sql
cp "$source/scripts/download.sql" filled.sql
fill category invented-manuals
fill file_name manual.pdf
fill version 1.0
fill url https://github.com/invented/manual/releases/download/v1/manual.pdf
fill size_bytes 500
fill sha256 "$(printf 'd4%.0s' {1..32})"
fill title_en Manual
fill title_fr Manuel
found=$(run_script filled.sql) || true
if [[ $found == *'added|manual.pdf|1.0'* ]]; then passed 'the new category takes a download'; else failed 'the new category takes a download' "$found"; fi
allowed rdvba_open 'reads the category that the script added, with its download' 'Handbooks manual.pdf' \
    "SELECT c.title_en || ' ' || d.file_name FROM pub.download_category AS c JOIN pub.download AS d ON d.category_id = c.id WHERE c.key = 'invented-manuals'"

# --- the blog

# refresh-blog.sh runs as the server's job does, with a curl of the test's in front of the real one: it gives the file that the test made, and says what it was
# asked. So no test asks the blog, or anything else outside.
mkdir -p blog/bin
chmod 755 blog blog/bin
cat >blog/bin/curl <<'P'
#!/bin/bash
folder=$(dirname -- "$0")/..
printf '%s\n' "$@" >"$folder/asked.txt"
[[ ! -e $folder/unreachable ]] || exit 7
while [[ $# -gt 0 ]]; do
    [[ $1 != --output ]] || output=$2
    shift
done
cp -- "$folder/feed.xml" "$output"
cat -- "$folder/status"
P
chmod 755 blog/bin/curl
: >blog/asked.txt
chmod 666 blog/asked.txt
echo 200 >blog/status

refresh() {
    as rdvba-blog env PATH="$work/blog/bin:$PATH" /srv/refresh-blog.sh 2>&1
}
# post <title, as XML> <url> <date>
post() {
    printf '<item><title>%s</title><link>%s</link><pubDate>%s</pubDate></item>\n' "$1" "$2" "$3"
}
# feed <item...>: the feed of the test, as WordPress writes one
feed() {
    {
        printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' '<!-- invented -->' '<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">' \
            '<channel><title>Invented</title><link>https://rubberduckvba.blog</link>'
        printf '%s\n' "$@"
        printf '%s\n' '</channel></rss>'
    } >blog/feed.xml
}
posts="SELECT url || ' ' || to_char(posted_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI') || ' ' || title FROM site.blog_post ORDER BY url"
home=https://rubberduckvba.blog

# refreshes <what> <number of posts kept> <the table's rows expected>
refreshes() {
    local found
    if found=$(refresh) && [[ $found == *"posts kept: $2."* ]]; then passed "$1"; else failed "$1" "$found"; fi
    allowed rdvba_owner "$1: the table" "$3" "$posts"
}

# keeps <what> <the reason said>: the job fails for that reason, and the posts are as they were
keeps() {
    local found before
    before=$(query rdvba_owner "$posts")
    if found=$(refresh); then
        failed "$1 changes nothing" "the job succeeded: $found"
    elif [[ $found != *"$2"*'The last posts stay.'* ]]; then
        failed "$1 changes nothing" "$found"
    else
        allowed rdvba_owner "$1 changes nothing" "$before" "$posts"
    fi
}

# a title with quotes, markup, accents, and text that a shell or SQL would run if it were put in a command
# shellcheck disable=SC2016 # nothing in it may be expanded
title='&#8220;Quotes&#8221; &amp; l&#8217;été &lt;b&gt;marked&lt;/b&gt; '\''); DROP TABLE site.blog_post; -- $(id) `id` \set x'
feed "$(post "$title" "$home/2026/02/01/quotes/" 'Sun, 01 Feb 2026 05:30:00 +0200')" \
    "$(post $'<![CDATA[An  older\n\tpost]]>' "$home/2026/01/15/older/" 'Thu, 15 Jan 2026 15:00:00 +0000')"
# shellcheck disable=SC1111 # the curly quotes are what the title must keep
refreshes 'the job stores the posts of the feed' 2 \
"$home/2026/01/15/older/ 2026-01-15 15:00 An older post
$home/2026/02/01/quotes/ 2026-02-01 03:30 “Quotes” & l’été <b>marked</b> '); DROP TABLE site.blog_post; -- \$(id) \`id\` \\set x"
asked=$(sed 's|^/.*/feed\.xml$|FILE|' blog/asked.txt | paste -sd' ')
expected='--disable --silent --show-error --proto =https --max-time 60 --max-filesize 5242880 --output FILE --write-out %{http_code} https://rubberduckvba.blog/feed/'
if [[ $asked == "$expected" ]]; then
    passed "it asks the blog's feed alone, over https, with its limits and no redirect"
else
    failed "it asks the blog's feed alone, over https, with its limits and no redirect" "$asked"
fi

# one post is corrected, one is gone, two are new, and each of the others has one thing wrong
long=$(printf 'a%.0s' {1..300})
date='Mon, 02 Feb 2026 12:00:00 +0000'
feed "$(post 'Corrected' "$home/2026/02/01/quotes/" 'Sun, 01 Feb 2026 03:30:00 +0000')" \
    "$(post "$long" "$home/long/" "$date")" \
    "$(post 'The first of two' "$home/twice/" "$date")" \
    "$(post 'The second of two' "$home/twice/" "$date")" \
    "$(post "${long}a" "$home/too-long/" "$date")" \
    "$(post ' ' "$home/no-title/" "$date")" \
    "$(post 'Elsewhere' 'https://rubberduckvba.blog.example/a/' "$date")" \
    "$(post 'Elsewhere' 'https://rubberduckvba.blog@example.com/a/' "$date")" \
    "$(post 'Without https' 'http://rubberduckvba.blog/a/' "$date")" \
    "$(post 'A script' 'javascript:alert(1)' "$date")" \
    "$(post 'A space' "$home/a b/" "$date")" \
    "$(post 'A mark' "$home/&quot;&gt;/" "$date")" \
    "$(post 'No day' "$home/infinity/" 'infinity')" \
    "$(post 'Not a day' "$home/february/" 'Mon, 31 Feb 2026 12:00:00 +0000')" \
    "<item><title>No date</title><link>$home/no-date/</link></item>"
refreshes 'the job leaves out what it must not store, and follows the feed' 3 \
"$home/2026/02/01/quotes/ 2026-02-01 03:30 Corrected
$home/long/ 2026-02-02 12:00 $long
$home/twice/ 2026-02-02 12:00 The first of two"

# each feed below that can has a post that the table hasn't, so a feed that was wrongly read would show
new=$(post 'New' "$home/new/" "$date")

feed "$new"
echo 301 >blog/status
keeps 'a redirect' 'answered 301.'
echo 500 >blog/status
keeps 'an error of the blog' 'answered 500.'
echo 200 >blog/status
touch blog/unreachable
keeps 'a blog out of reach' 'not received.'
rm blog/unreachable
feed "$new" "<!--$(head -c 5242880 /dev/zero | tr '\0' a)-->"
keeps 'a feed over 5 MiB' 'too large.'
: >blog/feed.xml
keeps 'an empty feed' 'is empty.'
feed "$new" '<item><title>Cut marked-feed-9d2a'
keeps 'a broken feed' 'could not be read'
printf '<html><body>%s</body></html>\n' "$new" >blog/feed.xml
keeps 'a page that is no feed' 'no post that can be kept.'
feed
keeps 'a feed with no post' 'no post that can be kept.'
feed "$(post 'Elsewhere' 'https://example.com/a/' "$date")"
keeps 'a feed whose posts are all refused' 'no post that can be kept.'
# a document type, with an entity of its own and then one that reads a file of the server
for entity in '"expanded"' 'SYSTEM "file:///etc/passwd"'; do
    feed "$(post '&e;' "$home/new/" "$date")" "$new"
    sed -i "s|^<rss |<!DOCTYPE rss [<!ENTITY e $entity>]>\n<rss |" blog/feed.xml
    keeps "a feed with a document type, entity $entity," 'no post that can be kept.'
done

# the server logs a statement that failed, and the feed was its parameter, not a part of it
for _ in {1..50}; do
    logged=$(cat "$log")
    [[ $logged != *'invalid XML document'* ]] || break
    sleep 0.2
done
if [[ $logged == *'invalid XML document'* && $logged != *marked-feed-9d2a* ]]; then passed 'the log has no feed'; else failed 'the log has no feed'; fi

for user in rdvba_open rdvba_site; do
    allowed "$user" 'reads the posts' '3' 'SELECT count(*) FROM pub.blog_post'
    refused "$user" 'read the table of posts' 'SELECT title FROM site.blog_post'
    refused "$user" 'edit a post' "UPDATE pub.blog_post SET title = 'Changed'"
    refused "$user" 'delete a post' 'DELETE FROM pub.blog_post'
done
refused rdvba_blog 'read the posts that visitors read' 'SELECT title FROM pub.blog_post'
refused rdvba_blog 'empty the table of posts at once' 'TRUNCATE site.blog_post'

# the table's own rules, whoever writes. Each changes a row that follows them
breaks_rule 'a post elsewhere' 23514 "UPDATE site.blog_post SET url = 'https://example.com/a/' WHERE url = '$home/long/'"
breaks_rule 'a post with no title' 23514 "UPDATE site.blog_post SET title = ' ' WHERE url = '$home/long/'"
breaks_rule 'a title of 301 characters' 23514 "UPDATE site.blog_post SET title = title || 'a' WHERE url = '$home/long/'"

# --- the message and the switches

for user in rdvba_open rdvba_site; do
    allowed "$user" 'reads the switches that the change adds, each at its state' $'downloads true\ngithub false\nsignups false' \
        "SELECT key || ' ' || is_on FROM pub.switch ORDER BY key"
done

# invented rows: of four messages, one is to come, one shows, one is over, and the last one is in its dates but nobody said to show it
query rdvba_owner "
    INSERT INTO site.message (key, text_en, text_fr, kind, starts_at, ends_at, is_shown) VALUES
        ('invented-to-come', 'Soon.', 'Bientôt.', 'info', now() + interval '1 day', now() + interval '2 days', true),
        ('invented-now', 'Now.', 'Maintenant.', 'warning', now() - interval '1 day', now() + interval '1 day', true),
        ('invented-over', 'Over.', 'Fini.', 'info', now() - interval '2 days', now() - interval '1 day', true);
    INSERT INTO site.message (key, text_en, text_fr, kind, starts_at, ends_at) VALUES
        ('invented-hidden', 'Hidden.', 'Caché.', 'info', now() - interval '1 day', now() + interval '1 day');"

for user in rdvba_open rdvba_site; do
    allowed "$user" 'reads the message that shows now: not one to come, over or hidden' 'invented-now' 'SELECT key FROM pub.message'
done
for user in rdvba_open rdvba_site rdvba_blog; do
    refused "$user" 'read the table of messages' 'SELECT key FROM site.message'
    refused "$user" 'read the table of switches' 'SELECT key FROM site.switch'
    refused "$user" 'edit a message' "UPDATE pub.message SET text_en = 'Changed'"
    refused "$user" 'delete a message' 'DELETE FROM pub.message'
    refused "$user" 'turn a switch on' 'UPDATE pub.switch SET is_on = true'
    refused "$user" 'delete a switch' 'DELETE FROM pub.switch'
done
refused rdvba_blog 'read the messages that visitors read' 'SELECT key FROM pub.message'
refused rdvba_blog 'read the switches' 'SELECT key FROM pub.switch'

# now() is the same in the whole of one command, so these two are at the exact moments. The row is rolled back.
edge="INSERT INTO site.message (key, text_en, text_fr, kind, starts_at, ends_at, is_shown) VALUES ('invented-edge', 'Edge.', 'Bord.', 'info'"
allowed rdvba_owner 'a message shows from its start' $'invented-edge\ninvented-now' \
    "BEGIN; $edge, now(), now() + interval '1 day', true); SELECT key FROM pub.message ORDER BY key; ROLLBACK;"
allowed rdvba_owner 'and no longer at its end' 'invented-now' \
    "BEGIN; $edge, now() - interval '1 day', now(), true); SELECT key FROM pub.message ORDER BY key; ROLLBACK;"

# each one changes a row that follows every rule, so only the rule it names can refuse it
change="UPDATE site.message SET"
of_it="WHERE key = 'invented-now'"
breaks_rule 'a message of a kind the pages do not have' 23514 "$change kind = 'error' $of_it"
breaks_rule 'a message with no English text' 23514 "$change text_en = ' ' $of_it"
breaks_rule 'a message with no French text' 23514 "$change text_fr = '' $of_it"
breaks_rule 'a message with no key' 23514 "$change key = ' ' $of_it"
breaks_rule 'a message that ends when it starts' 23514 "$change ends_at = starts_at $of_it"
breaks_rule 'a message key used twice' 23505 "$change key = 'invented-over' $of_it"
for column in title_en title_fr off_en off_fr on_en on_fr; do
    breaks_rule "a switch with an empty $column" 23514 "UPDATE site.switch SET $column = ' ' WHERE key = 'github'"
done
breaks_rule 'a switch with no key' 23514 "UPDATE site.switch SET key = '' WHERE key = 'github'"
breaks_rule 'a switch key used twice' 23505 "UPDATE site.switch SET key = 'signups' WHERE key = 'github'"
allowed rdvba_owner 'a switch added with no state is off' 'f' "
    INSERT INTO site.switch (key, title_en, title_fr, off_en, off_fr, on_en, on_fr)
    VALUES ('invented-switch', 'Invented', 'Inventé', 'Off.', 'Fermé.', 'On.', 'Ouvert.') RETURNING is_on"

# scripts/message.sql, run as the README says. A day ago and tomorrow are the test's, so the message shows whenever it runs.
cp "$source/scripts/message.sql" filled.sql
messages="SELECT message FROM site.message ORDER BY key"
query rdvba_owner "$messages" >before.txt
if found=$(run_script filled.sql); then failed 'the message script refuses a template left unfilled' "$found"
elif [[ $found == *'violates check constraint'* ]]; then passed 'the message script refuses a template left unfilled'
else failed 'the message script refuses a template left unfilled' "$found"; fi
if found=$(diff before.txt <(query rdvba_owner "$messages")); then passed 'and changes nothing'; else failed 'and changes nothing' "$found"; fi

# an hour ago: it starts after invented-now, so of the two that show, it is the one visitors get.
starts=$(date -u -d '1 hour ago' '+%F %H:%M')
fill key invented-script
fill kind danger
fill starts_at "$starts"
fill ends_at "$(date -u -d tomorrow '+%F %H:%M')"
fill text_en Careful.
fill text_fr "Prudence, l''été."
# the person's own time zone is not UTC here, and the script must not read the times in it.
found=$(as rdvba-deploy env PGTZ=EST5 psql -X -U rdvba_owner -d rdvba --no-align --tuples-only -f - <filled.sql 2>&1) || true
if [[ $found == *'added|invented-script'*"invented-script|danger|Careful.|Prudence, l'été."* ]]; then passed 'the script adds a message, and says which one visitors get'
else failed 'the script adds a message, and says which one visitors get' "$found"; fi
allowed rdvba_owner 'and reads a time with no offset as UTC' "$starts" "SELECT to_char(starts_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI') FROM site.message WHERE key = 'invented-script'"
query rdvba_owner "$messages" >added.txt
if found=$(diff before.txt <(grep -v '^(invented-script,' added.txt)); then passed 'and changes no other message'; else failed 'and changes no other message' "$found"; fi

found=$(run_script filled.sql) || true
if [[ $found == *'corrected|invented-script'* ]]; then passed 'the message script runs again'; else failed 'the message script runs again' "$found"; fi
if found=$(diff added.txt <(query rdvba_owner "$messages")); then passed 'and gives the same row'; else failed 'and gives the same row' "$found"; fi

fill shown no
found=$(run_script filled.sql) || true
if [[ $found == *'corrected|invented-script'*'invented-now|warning|Now.|Maintenant.'* ]]; then passed 'the script withdraws a message, and visitors get the one that was behind it'
else failed 'the script withdraws a message, and visitors get the one that was behind it' "$found"; fi

# scripts/switch.sql, on the invented switch: the ones of the change stay as they are, for test-routes.sh.
cp "$source/scripts/switch.sql" filled.sql
switches="SELECT switch FROM site.switch ORDER BY key"
query rdvba_owner "$switches" >before.txt
for refused_script in "$source/scripts/switch.sql" filled.sql; do
    if found=$(run_script "$refused_script"); then failed 'the switch script refuses a template left unfilled, or an unknown key' "$found"
    elif [[ $found == *'violates'* ]]; then passed 'the switch script refuses a template left unfilled, or an unknown key'
    else failed 'the switch script refuses a template left unfilled, or an unknown key' "$found"; fi
    fill title_en Invented
    fill title_fr Inventé
    fill off_en Off.
    fill off_fr Fermé.
    fill on_en On.
    fill on_fr "Ouvert, l''été."
done
if found=$(diff before.txt <(query rdvba_owner "$switches")); then passed 'and changes nothing'; else failed 'and changes nothing' "$found"; fi

fill key invented-switch
fill on yes
found=$(run_script filled.sql) || true
if [[ $found == *'changed|invented-switch'*"invented-switch|t|Invented|Inventé|On.|Ouvert, l'été."* ]]; then passed 'the script turns a switch on, and says what visitors get'
else failed 'the script turns a switch on, and says what visitors get' "$found"; fi
allowed rdvba_open 'reads the switch as the script left it' 't' "SELECT is_on FROM pub.switch WHERE key = 'invented-switch'"
query rdvba_owner "$switches" >changed.txt
if found=$(diff <(grep -v '^(invented-switch,' before.txt) <(grep -v '^(invented-switch,' changed.txt)); then passed 'and changes no other switch'; else failed 'and changes no other switch' "$found"; fi

found=$(run_script filled.sql) || true
if [[ $found == *'changed|invented-switch'* ]]; then passed 'the switch script runs again'; else failed 'the switch script runs again' "$found"; fi
if found=$(diff changed.txt <(query rdvba_owner "$switches")); then passed 'and gives the same row'; else failed 'and gives the same row' "$found"; fi

fill on no
found=$(run_script filled.sql) || true
if [[ $found == *'invented-switch|f|Invented|Inventé|Off.|Fermé.'* ]]; then passed 'the script turns a switch off'; else failed 'the script turns a switch off' "$found"; fi

for text in title_en title_fr off_en off_fr on_en on_fr; do fill "$text" ''; done
fill on yes
found=$(run_script filled.sql) || true
if [[ $found == *'changed|invented-switch'* ]] && diff changed.txt <(query rdvba_owner "$switches") >/dev/null; then passed 'a text left empty stays as it is'
else failed 'a text left empty stays as it is' "$found"; fi

fill on ''
fill title_en Renamed
found=$(run_script filled.sql) || true
if [[ $found == *'invented-switch|t|Renamed|Inventé|'* ]]; then passed 'a switch whose state is left empty stays on, with its new text'
else failed 'a switch whose state is left empty stays on, with its new text' "$found"; fi
query rdvba_owner "DELETE FROM site.switch WHERE key = 'invented-switch'"

# --- the log

# the error quotes the row to the one who sent it, and the log doesn't
marker='marked-value-7c1f'
answer=$(as rdvba-deploy psql --no-psqlrc --no-password --username=rdvba_owner --dbname=rdvba 2>&1 <<SQL || true
INSERT INTO site.test_item (id, title) VALUES (\$1, \$2) \\bind 3 '$marker' \\g
SQL
)
# the server writes its log after it answers, so the error's own line is waited for.
for _ in {1..50}; do
    logged=$(cat "$log")
    [[ $logged != *'violates not-null constraint'* ]] || break
    sleep 0.2
done
if [[ $answer == *"DETAIL:  Failing row contains"*"$marker"* ]] && [[ $logged == *'violates not-null constraint'* ]]; then
    passed 'an error that quotes a row reached the log'
else
    failed 'an error that quotes a row reached the log' "$answer"
fi
if [[ $logged == *'DETAIL:'* || $logged == *"$marker"* ]]; then failed 'the log quotes no row'; else passed 'the log quotes no row'; fi
allowed postgres 'the log has no parameter' '0' 'SHOW log_parameter_max_length'
allowed postgres 'the log has no parameter of an error' '0' 'SHOW log_parameter_max_length_on_error'

# --- apply-database.sh, on the changes and invented ones after them

mkdir next
cp "${changes[@]}" next/
first=$(printf '%04d' $((count + 1)))
second=$(printf '%04d' $((count + 2)))
third=$(printf '%04d' $((count + 3)))
fourth=$(printf '%04d' $((count + 4)))
fifth=$(printf '%04d' $((count + 5)))
lines='SELECT count(*) FROM site.schema_change'

echo 'CREATE TABLE site.test_first (id integer);' >"next/$first-first.sql"
printf '%s\n' 'CREATE TABLE site.test_second (id integer);' 'SELECT 1 / 0;' >"next/$second-second.sql"
echo 'CREATE TABLE site.test_third (id integer);' >"next/$third-third.sql"
if found=$(apply "$work/next" 2>&1); then
    failed 'an error in a change fails the script' "it was applied: $found"
elif [[ $found == *'division by zero'* ]]; then
    passed 'an error in a change fails the script'
else
    failed 'an error in a change fails the script' "$found"
fi
allowed rdvba_owner 'the change before the error is there' 't' "SELECT to_regclass('site.test_first') IS NOT NULL"
allowed rdvba_owner 'nothing of the change with the error is there' 't' "SELECT to_regclass('site.test_second') IS NULL"
allowed rdvba_owner 'nor the change after it' 't' "SELECT to_regclass('site.test_third') IS NULL"
allowed rdvba_owner 'only the changes that are there have a line' "$((count + 1))" "$lines"

echo 'CREATE TABLE site.test_second (id integer);' >"next/$second-second.sql"
applies 'once repaired, the changes left are applied' "$work/next"
allowed rdvba_owner 'and have their lines' "$((count + 3))" "$lines"

cp -r next edited
echo '-- edited' >>"edited/$first-first.sql"
echo 'CREATE TABLE site.test_fourth (id integer);' >"edited/$fourth-fourth.sql"
refuses 'an edited change is refused' "edited or renamed after it was applied: $first-first.sql" "$work/edited"

cp -r next renamed
mv "renamed/$first-first.sql" "renamed/$first-other.sql"
refuses 'a renamed change is refused' "edited or renamed after it was applied: $first-first.sql" "$work/renamed"

cp -r next missing
rm "missing/$second-second.sql"
refuses 'a missing number is refused' "number $second was expected here" "$work/missing"

cp -r next double
echo 'CREATE TABLE site.test_fourth (id integer);' >"double/$third-twin.sql"
refuses 'a number used twice is refused' "number $fourth was expected here" "$work/double"

cp -r next misnamed
echo 'CREATE TABLE site.test_fourth (id integer);' >"misnamed/${fourth}_Fourth.sql"
refuses 'a change with another kind of name is refused' 'a change is named like' "$work/misnamed"

cp -r next ending
printf '%s\n' 'CREATE TABLE site.test_fourth (id integer);' 'COMMIT;' 'SELECT 1 / 0;' >"ending/$fourth-fourth.sql"
refuses 'a change that ends its transaction is refused' "doesn't begin or end a transaction" "$work/ending"

# END; is also how a function's body ends, so this one is noticed once it has run: what it did is there, and nothing after it
cp -r next ended
printf '%s\n' 'CREATE TABLE site.test_ended (id integer);' 'END;' >"ended/$fourth-ended.sql"
echo 'CREATE TABLE site.test_after (id integer);' >"ended/$fifth-after.sql"
if found=$(apply "$work/ended" 2>&1); then
    failed 'a change that ended its transaction fails the script' "it was applied: $found"
elif [[ $found == *"$fourth-ended.sql ended its own transaction"* ]]; then
    passed 'a change that ended its transaction fails the script'
else
    failed 'a change that ended its transaction fails the script' "$found"
fi
allowed rdvba_owner 'what it did before its end stays, as the message says' 't' "SELECT to_regclass('site.test_ended') IS NOT NULL"
allowed rdvba_owner 'the change after it is not applied' 't' "SELECT to_regclass('site.test_after') IS NULL"
allowed rdvba_owner 'neither has a line' "$((count + 3))" "$lines"
query rdvba_owner 'DROP TABLE IF EXISTS site.test_ended, site.test_after'

snapshot >before.sql
applies 'the previous release, with fewer changes, is accepted' "$work/database"
same_as_before 'the previous release changes nothing' before.sql

if found=$(as rdvba-test env PGUSER=rdvba_site "$work/database/apply-database.sh" "$work/next" 2>&1); then
    failed 'only the owner applies the changes' "$found"
elif [[ $found == *'applied by rdvba_owner, not by rdvba_site'* ]]; then
    passed 'only the owner applies the changes'
else
    failed 'only the owner applies the changes' "$found"
fi

# the change takes a second, so the two runs overlap: the one that waits finds it done
printf '%s\n' 'CREATE TABLE site.test_fourth (id integer);' 'SELECT pg_sleep(1);' >"next/$fourth-fourth.sql"
apply "$work/next" >one.txt 2>&1 &
one=$!
apply "$work/next" >two.txt 2>&1 &
two=$!
if wait "$one" && wait "$two"; then passed 'two runs at once both succeed'; else failed 'two runs at once both succeed' "$(cat one.txt two.txt)"; fi
allowed rdvba_owner 'and the change was applied once' "$((count + 4))" "$lines"

cat >"next/$fifth-function.sql" <<'SQL'
CREATE FUNCTION site.test_twice(given integer) RETURNS integer LANGUAGE plpgsql AS $$
BEGIN
    RETURN given * 2;
END;
$$;
SQL
applies 'a change with a PL/pgSQL function is applied' "$work/next"
allowed rdvba_owner 'and the function runs' '42' 'SELECT site.test_twice(21)'

# --- the end

if [[ $failures -gt 0 ]]; then
    echo "$failures failed. The end of the server's log:"
    tail -n 40 "$log"
    exit 1
fi
echo 'Everything passed.'
