#!/usr/bin/env bash
# Applies the changes of this folder that the database doesn't have yet, in the order of their numbers.
# usage: apply-database.sh [folder]
#
# It connects as rdvba_owner to the database rdvba, unless psql's own variables (PGUSER, PGDATABASE, PGHOST, PGPORT) say otherwise.
# Each change is one transaction with its line in site.schema_change: the first error undoes its change and ends the script.
# A change that ends that transaction itself is refused too, but only once it has run, and what it did can stay.
set -euo pipefail
export LC_ALL=C
export PGUSER=${PGUSER:-rdvba_owner} PGDATABASE=${PGDATABASE:-rdvba} PGCLIENTENCODING=UTF8

fail() {
    echo "apply-database: $1" >&2
    exit 1
}

unset CDPATH
cd -- "${1:-$(dirname -- "${BASH_SOURCE[0]}")}"
shopt -s nullglob
files=(*.sql)
[[ ${#files[@]} -gt 0 ]] || fail 'the folder has no change.'

# everything is read and checked before the database is asked anything.
known=''
changes=''
number=0
for file in "${files[@]}"; do
    [[ $file =~ ^[0-9]{4}(-[a-z0-9]+)+\.sql$ ]] || fail "$file: a change is named like 0001-create-news.sql."
    number=$((number + 1))
    expected=$(printf '%04d' "$number")
    [[ ${file:0:4} == "$expected" ]] || fail "$file: number $expected was expected here."

    # a change that ended its transaction could stay half done, and a psql command could end it too.
    # a function's body has BEGIN with no semicolon, which is allowed. It also has END;, so a change that ends its transaction that way is noticed after it ran.
    if grep -qiE '^[[:space:]]*(\\|begin[[:space:]]*(;|work|transaction|isolation|read)|start[[:space:]]+transaction|(commit|rollback|abort)([^[:alnum:]_]|$))' -- "$file"; then
        fail "$file: a change has no psql command, and doesn't begin or end a transaction."
    fi

    sum=$(sha256sum <"$file")
    sum=${sum%% *}
    known+="${known:+, }($number, '$file', '$sum')"

    # psql reads the file only when the change is new.
    changes+="
SELECT NOT EXISTS (SELECT FROM site.schema_change WHERE number = $number) AS is_new \\gset
\\if :is_new
\\echo Applying $file
BEGIN;
SELECT pg_current_xact_id() AS change_transaction \\gset
\\i $file
SELECT pg_current_xact_id() <> :'change_transaction'::xid8 AS ended_early \\gset
\\if :ended_early
DO \$\$
BEGIN
    RAISE EXCEPTION '$file ended its own transaction, so it could not be undone. The database can hold all of it or a part, with no line in site.schema_change. Remove what it left, correct the file, then run this again.';
END
\$\$;
\\endif
INSERT INTO site.schema_change (number, name, sha256) VALUES ($number, '$file', '$sum');
COMMIT;
\\endif
"
done

# one connection does it all, because the lock lasts as long as its connection. The names and sums were checked above, so they need no quoting.
psql --no-psqlrc --no-password --quiet --set=ON_ERROR_STOP=1 --file=- <<SQL
SET client_min_messages = warning;
SET lock_timeout = '30s';

DO \$\$
BEGIN
    IF current_user <> 'rdvba_owner' THEN
        RAISE EXCEPTION 'the changes are applied by rdvba_owner, not by %.', current_user;
    END IF;
    PERFORM pg_advisory_lock(hashtext('apply-database'));
END
\$\$;

BEGIN;
CREATE SCHEMA IF NOT EXISTS site;
CREATE TABLE IF NOT EXISTS site.schema_change (
    number integer PRIMARY KEY,
    name text NOT NULL,
    sha256 text NOT NULL,
    applied_at timestamptz NOT NULL DEFAULT now()
);
COMMIT;

DO \$\$
DECLARE
    edited text;
BEGIN
    SELECT string_agg(applied.name, ', ' ORDER BY applied.number) INTO edited
    FROM site.schema_change AS applied
    JOIN (VALUES $known) AS file (number, name, sha256) USING (number)
    WHERE (applied.name, applied.sha256) <> (file.name, file.sha256);
    IF edited IS NOT NULL THEN
        RAISE EXCEPTION 'edited or renamed after it was applied: %. Undo that, and add a new change.', edited;
    END IF;
END
\$\$;
$changes
\\echo The database has every change, up to $file.
SQL
