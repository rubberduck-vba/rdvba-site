#!/usr/bin/env bash
# Runs a release on the server that set-up-server.sh and test-database.sh have set up, and asks the routes that read it. All its data is invented.
# The release runs in the server's container as rdvba-web, with its own settings, so it connects as it does on a server: on PostgreSQL's socket, with no password.
# It empties the downloads, the blog's posts and the messages first, changes the switches, and leaves the server where nothing can connect.
# It runs in GitHub Actions only, on a machine that has the .NET runtime.
# usage: test-routes.sh <container> <release.tar.gz>
set -euo pipefail
export LC_ALL=C
umask 022

[[ ${GITHUB_ACTIONS:-} == true ]] || { echo 'test-routes: this empties a database. It runs in GitHub Actions only.' >&2; exit 1; }

server=$1
archive=$2
work=$(mktemp -d)
finish() {
    local status=$?
    [[ $status -eq 0 ]] || docker exec "$server" cat /tmp/host.log || true
    rm -rf "$work"
    exit "$status"
}
trap finish EXIT

# same <what> <expected> <found>
same() {
    [[ $2 == "$3" ]] || { printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"; exit 1; }
    echo "ok      $1"
}

# sql <system user> <database user>: runs its input
sql() {
    docker exec --interactive --user "$1" "$server" psql --no-psqlrc --no-password --quiet --no-align --tuples-only --set=ON_ERROR_STOP=1 \
        --host=/var/run/postgresql --username="$2" --dbname=rdvba
}

# --- the release, and the runtime it needs, in the container

mkdir "$work/release" "$work/dotnet"
tar --extract --gzip --file="$archive" --directory="$work/release" --no-same-owner --no-same-permissions
installed=$(dirname -- "$(readlink --canonicalize "$(command -v dotnet)")")
(cd "$installed" && cp --recursive --parents dotnet host shared/Microsoft.NETCore.App/11.* shared/Microsoft.AspNetCore.App/11.* "$work/dotnet")
docker cp "$work/release" "$server:/srv/release"
docker cp "$work/dotnet" "$server:/srv/dotnet"

docker exec --detach --user rdvba-web --workdir /srv/release \
    --env DOTNET_ROOT=/srv/dotnet --env TZ=UTC --env ASPNETCORE_URLS=http://0.0.0.0:5000 --env AllowedHosts='*' \
    --env RDWeb__Composition=/srv/release/site/Site.rdcomposition --env SITE_RELEASE=/srv/release \
    "$server" bash -c 'exec ./host/RDCore.Web.Host >/tmp/host.log 2>&1'

# the container publishes no port: this machine reaches it by its own address.
address=http://$(docker inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$server"):5000
for _ in {1..60}; do
    if curl --silent --fail --max-time 5 --output /dev/null "$address/api/health"; then break; fi
    sleep 1
done
same 'the release runs beside the database' '"up"' "$(curl --silent --max-time 30 "$address/api/health")"

# categories: the status of the answer, then its JSON with the members of each object in order
categories() {
    curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code}\n' "$address/api/downloads/categories"
    jq --sort-keys . "$work/answer.json"
}

# item <file>: the status of the answer, and where it sends the visitor
item() {
    curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code} %{redirect_url}' "$address/api/downloads/item/$1"
}

# --- drafts only

sql rdvba-deploy rdvba_owner <<'SQL'
\encoding UTF8
DELETE FROM site.download;
DELETE FROM site.download_category;
INSERT INTO site.download_category (key, title_en, title_fr, description_en, description_fr, position) VALUES
    ('invented-tools', 'Tools', 'Outils', 'Invented tools.', 'Des outils inventés.', 2),
    ('invented-add-ins', 'Add-ins', 'Compléments', '', '', 1),
    ('invented-drafts', 'Marked draft', 'Brouillon marqué', '', '', 0);
INSERT INTO site.download (category_id, title_en, title_fr, description_en, description_fr, version, released_on, url, file_name)
SELECT id, 'Marked draft', 'Brouillon marqué', '', '', '3.0', DATE '2026-12-01', 'https://github.com/invented/tool/releases/download/v3/' || given.file_name, given.file_name
FROM site.download_category JOIN (VALUES ('invented-tools', 'tool.zip'), ('invented-drafts', 'draft.zip')) AS given (key, file_name) USING (key);
SQL
same 'with only drafts, the list is empty' $'200\n[]' "$(categories)"
same 'a draft has no address' '404 ' "$(item draft.zip)"

# --- published files

# added out of order. The second version of the tool is larger than a Long, and nobody knows the day of the old one.
sql rdvba-deploy rdvba_owner <<'SQL'
\encoding UTF8
INSERT INTO site.download (category_id, title_en, title_fr, description_en, description_fr, version, released_on, url, file_name, size_bytes, sha256, position, is_published)
SELECT id, given.title_en, given.title_fr, given.description_en, given.description_fr, given.version, given.released_on::date, given.url, given.file_name,
    given.size_bytes, given.sha256, given.position, true
FROM site.download_category JOIN (VALUES
    (1, 'invented-tools', 'Guide', 'Guide', 'How to use it.', 'Comment s''en servir.', '1.0', '2026-12-20', 'https://rubberduckvba.ca/invented/guide.pdf', 'guide.pdf', 500, repeat('d4', 32), 1),
    (2, 'invented-tools', 'Old tool', 'Vieil outil', '', '', '0.9', NULL, 'https://github.com/invented/old/releases/download/v0/old.zip', 'old.zip', 900, repeat('c3', 32), 0),
    (3, 'invented-tools', 'Tool', 'Outil', 'The first one.', 'Le premier.', '1.0', '2026-01-31', 'https://github.com/invented/tool/releases/download/v1/tool.zip', 'tool.zip', 1000, repeat('a1', 32), 0),
    (4, 'invented-tools', 'Tool', 'Outil', 'The "second" one.', 'Le « deuxième ».', '2.0', '2026-11-02', 'https://rubberduckvba.ca/invented/tool.zip', 'tool.zip', 3000000000, repeat('b2', 32), 0),
    (5, 'invented-add-ins', 'Add-in', 'Complément', '', '', '5.1-beta', '2026-06-30', 'https://github.com/invented/add-in/releases/download/v5/add-in.zip', 'add-in.zip', 1, repeat('e5', 32), 0)
) AS given (line, key, title_en, title_fr, description_en, description_fr, version, released_on, url, file_name, size_bytes, sha256, position) USING (key)
ORDER BY given.line;
SQL

# the shapes of frontend/src/api.ts, every member of them, in the order the page shows them.
expected=$(jq --sort-keys . <<'JSON'
[
  {
    "key": "invented-add-ins", "title": "Add-ins", "titleFR": "Compléments", "descriptionEN": "", "descriptionFR": "",
    "downloadItems": [
      {
        "title": "Add-in", "titleFR": "Complément", "descriptionEN": "", "descriptionFR": "",
        "version": "5.1-beta", "avlbSinceDate": "2026-06-30T00:00:00Z",
        "downloadAssetExternalUrl": "https://github.com/invented/add-in/releases/download/v5/add-in.zip", "downloadFileName": "add-in.zip",
        "size": 1, "sha256": "e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5"
      }
    ]
  },
  {
    "key": "invented-tools", "title": "Tools", "titleFR": "Outils", "descriptionEN": "Invented tools.", "descriptionFR": "Des outils inventés.",
    "downloadItems": [
      {
        "title": "Tool", "titleFR": "Outil", "descriptionEN": "The \"second\" one.", "descriptionFR": "Le « deuxième ».",
        "version": "2.0", "avlbSinceDate": "2026-11-02T00:00:00Z",
        "downloadAssetExternalUrl": "https://rubberduckvba.ca/invented/tool.zip", "downloadFileName": "tool.zip",
        "size": 3000000000, "sha256": "b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2"
      },
      {
        "title": "Tool", "titleFR": "Outil", "descriptionEN": "The first one.", "descriptionFR": "Le premier.",
        "version": "1.0", "avlbSinceDate": "2026-01-31T00:00:00Z",
        "downloadAssetExternalUrl": "https://github.com/invented/tool/releases/download/v1/tool.zip", "downloadFileName": "tool.zip",
        "size": 1000, "sha256": "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"
      },
      {
        "title": "Old tool", "titleFR": "Vieil outil", "descriptionEN": "", "descriptionFR": "",
        "version": "0.9", "avlbSinceDate": null,
        "downloadAssetExternalUrl": "https://github.com/invented/old/releases/download/v0/old.zip", "downloadFileName": "old.zip",
        "size": 900, "sha256": "c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3"
      },
      {
        "title": "Guide", "titleFR": "Guide", "descriptionEN": "How to use it.", "descriptionFR": "Comment s'en servir.",
        "version": "1.0", "avlbSinceDate": "2026-12-20T00:00:00Z",
        "downloadAssetExternalUrl": "https://rubberduckvba.ca/invented/guide.pdf", "downloadFileName": "guide.pdf",
        "size": 500, "sha256": "d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4"
      }
    ]
  }
]
JSON
)
same 'the list has every published file, field by field, and no draft' "200"$'\n'"$expected" "$(categories)"

same 'the address of a file is its newest published version' '302 https://rubberduckvba.ca/invented/tool.zip' "$(item tool.zip)"
same 'a file whose day nobody knows has its address too' '302 https://github.com/invented/old/releases/download/v0/old.zip' "$(item old.zip)"
same 'a draft still has none' '404 ' "$(item draft.zip)"
same 'neither does a file there is not' '404 ' "$(item no-such-file.zip)"
same "SQL in a file's name is a name" '404 ' "$(item 'x%27%20OR%20%271%27=%271')"

# --- the blog's posts

# posts: the status of the answer, then its JSON with the members of each object in order
posts() {
    curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code}\n' "$address/api/blog/latest"
    jq --sort-keys . "$work/answer.json"
}

sql rdvba-deploy rdvba_owner <<'SQL'
DELETE FROM site.blog_post;
SQL
same 'with no post, the list is empty' "200"$'\n'"$(jq --null-input --sort-keys '{items: []}')" "$(posts)"

# added out of order: two older than the ten that are answered, eight days of January, and two at one same moment, which their addresses order.
sql rdvba-deploy rdvba_owner <<'SQL'
\encoding UTF8
INSERT INTO site.blog_post (url, title, posted_at)
SELECT 'https://rubberduckvba.blog/invented/' || day || '/', 'Day ' || day, make_timestamptz(2026, 1, day, 12, 0, 0, 'UTC')
FROM generate_series(1, 8) AS day;
INSERT INTO site.blog_post (url, title, posted_at) VALUES
    ('https://rubberduckvba.blog/invented/old/', 'Old', '2025-01-01 12:00:00+00'),
    ('https://rubberduckvba.blog/invented/b/', 'The second of one moment', '2026-02-01 05:30:00+02'),
    ('https://rubberduckvba.blog/invented/older/', 'Older', '2024-01-01 12:00:00+00'),
    ('https://rubberduckvba.blog/invented/a/', 'Le "canard" de l''été : <b>gras</b> & \ /', '2026-02-01 03:30:00+00');
SQL

# the shape of frontend/src/api.ts, every member of it: the ten newest, newest first.
expected=$(jq --null-input --sort-keys '
    def post(path; title; at): {title: title, url: ("https://rubberduckvba.blog/invented/" + path + "/"), postedAt: at};
    {items: ([
        post("a"; "Le \"canard\" de l\u0027été : <b>gras</b> & \\ /"; "2026-02-01T03:30:00Z"),
        post("b"; "The second of one moment"; "2026-02-01T03:30:00Z")
    ] + [range(8; 0; -1) | post(tostring; "Day " + tostring; "2026-01-0" + tostring + "T12:00:00Z")])}')
same 'the list has the ten newest posts, field by field' "200"$'\n'"$expected" "$(posts)"

# --- the switches

# status: the status of the answer, then its JSON with the members of each object in order
status() {
    curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code}\n' "$address/api/admin/sitestatus"
    jq --sort-keys . "$work/answer.json"
}

# switches <whether the downloads are on>: what the site answers for the switches as the change added them
switches() {
    # shellcheck disable=SC2016 # the $ name is jq's
    jq --sort-keys --argjson downloads "$1" '.items[0].value = $downloads' <<'JSON'
{
  "items": [
    {
      "key": "downloads", "value": true, "titleEN": "Downloads", "titleFR": "Téléchargements",
      "userDescriptionEN": "Site downloads are currently not available.",
      "userDescriptionFR": "Les téléchargements ne sont présentement pas disponibles sur le site.",
      "userDescriptionEnabledEN": "Download links are enabled.", "userDescriptionEnabledFR": "Les liens de téléchargement sont disponibles."
    },
    {
      "key": "github", "value": false, "titleEN": "GitHub accounts", "titleFR": "Comptes GitHub",
      "userDescriptionEN": "GitHub accounts cannot currently be linked.", "userDescriptionFR": "Il n'est présentement pas possible de lier un compte GitHub.",
      "userDescriptionEnabledEN": "GitHub accounts can be linked.", "userDescriptionEnabledFR": "Il est possible de lier un compte GitHub."
    },
    {
      "key": "signups", "value": false, "titleEN": "Sign-ups", "titleFR": "Inscriptions",
      "userDescriptionEN": "New accounts cannot currently be created.", "userDescriptionFR": "Il n'est présentement pas possible de créer un compte.",
      "userDescriptionEnabledEN": "New accounts can be created.", "userDescriptionEnabledFR": "Il est possible de créer un compte."
    }
  ]
}
JSON
}

# flip <sql>: the owner changes the switches, as scripts/switch.sql does
flip() {
    echo "$1" | sql rdvba-deploy rdvba_owner
}

same 'the switches are those that the change adds, field by field' "200"$'\n'"$(switches true)" "$(status)"
flip "UPDATE site.switch SET is_on = false WHERE key = 'downloads';"
same 'a switch turned off says so at the next request' "200"$'\n'"$(switches false)" "$(status)"
same 'and the list of files is not found' '404' "$(curl --silent --max-time 30 --output /dev/null --write-out '%{http_code}' "$address/api/downloads/categories")"
same 'nor the address of a file' '404 ' "$(item tool.zip)"
flip "UPDATE site.switch SET is_on = true WHERE key = 'downloads';"
same 'turned on again, the file has its address again' '302 https://rubberduckvba.ca/invented/tool.zip' "$(item tool.zip)"
flip "DELETE FROM site.switch WHERE key = 'downloads';"
same 'a key with no row is off' '404 ' "$(item tool.zip)"

# --- the message

# message: the status of the answer, then its JSON with its members in order. A 204 has none.
message() {
    rm -f "$work/answer.json"
    curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code}\n' "$address/api/admin/sitemessage"
    if [[ -s $work/answer.json ]]; then jq --sort-keys . "$work/answer.json"; fi
}

# shown <key> <kind> <English> <French>: the answer for that message, in the shape of frontend/src/api.ts
shown() {
    printf '200\n'
    # shellcheck disable=SC2016 # the $ names are jq's
    jq --null-input --sort-keys --arg key "$1" --arg kind "$2" --arg en "$3" --arg fr "$4" '{key: $key, messageEN: $en, messageFR: $fr, kind: $kind}'
}

sql rdvba-deploy rdvba_owner <<'SQL'
DELETE FROM site.message;
SQL
same 'with no message, the answer is a 204' '204' "$(message)"

sql rdvba-deploy rdvba_owner <<'SQL'
\encoding UTF8
INSERT INTO site.message (key, text_en, text_fr, kind, starts_at, ends_at, is_shown) VALUES
    ('invented-to-come', 'Soon.', 'Bientôt.', 'info', now() + interval '1 day', now() + interval '2 days', true),
    ('invented-over', 'Over.', 'Fini.', 'info', now() - interval '2 days', now() - interval '1 day', true),
    ('invented-hidden', 'Hidden.', 'Caché.', 'info', now() - interval '1 hour', now() + interval '1 day', false);
SQL
same 'a message to come, one over and a hidden one are a 204' '204' "$(message)"

# three show. Two start at the same moment, the later one, and their keys order them: they are added in the other order.
sql rdvba-deploy rdvba_owner <<'SQL'
\encoding UTF8
INSERT INTO site.message (key, text_en, text_fr, kind, starts_at, ends_at, is_shown) VALUES
    ('invented-b', 'The second of one moment.', 'Le deuxième du même instant.', 'info', now() - interval '1 day', now() + interval '1 day', true),
    ('invented-a', 'A "marked" & <b>bold</b> message.', 'Un message « marqué » de l''été.', 'danger', now() - interval '1 day', now() + interval '1 day', true),
    ('invented-early', 'Earlier.', 'Plus tôt.', 'success', now() - interval '2 days', now() + interval '1 day', true);
SQL
same 'of those that show, the latest to start, field by field' \
    "$(shown invented-a danger 'A "marked" & <b>bold</b> message.' "Un message « marqué » de l'été.")" "$(message)"
echo "UPDATE site.message SET is_shown = false WHERE key IN ('invented-a', 'invented-b');" | sql rdvba-deploy rdvba_owner
same 'hidden, it no longer shows at the next request' "$(shown invented-early success 'Earlier.' 'Plus tôt.')" "$(message)"

# --- the database out of reach

# nothing can connect without the socket's file where it was, and the connections that the site keeps open are closed.
docker exec --user postgres "$server" bash -c 'mkdir /var/run/postgresql/moved && mv /var/run/postgresql/.s.PGSQL.5432 /var/run/postgresql/moved/'
docker exec --user postgres "$server" psql --no-psqlrc --quiet --output=/dev/null --set=ON_ERROR_STOP=1 --host=/var/run/postgresql/moved --dbname=postgres \
    --command="SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE usename = 'rdvba_open'"

# out_of_reach <what> <path>: the answer is an error, and says nothing of the database
out_of_reach() {
    same "$1" 500 "$(curl --silent --max-time 30 --output "$work/answer.json" --write-out '%{http_code}' "$address/api/$2")"
    same "$1, and says no more" 500 "$(jq .status "$work/answer.json")"
    if grep --ignore-case --extended-regexp 'rdvba|postgres|npgsql|select|socket' "$work/answer.json"; then echo "FAILED  $1: the answer tells of the database"; exit 1; fi
}
out_of_reach 'without its database, the list is an error, and not an empty one' downloads/categories
out_of_reach "and a file's address is an error, and not a missing file" downloads/item/tool.zip
out_of_reach 'and the posts are an error, and not an empty list' blog/latest
out_of_reach 'and the switches are an error, and not an empty list' admin/sitestatus
out_of_reach 'and the message is an error, and not no message' admin/sitemessage
same 'the other routes answer' '"up"' "$(curl --silent --max-time 30 "$address/api/health")"
echo 'Everything passed.'
