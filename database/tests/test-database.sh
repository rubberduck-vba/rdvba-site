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
