#!/usr/bin/env bash
# Runs a real release as the server's service, under systemd, and asks its routes. It proves that .NET runs with everything the service is refused.
# It runs as root on a machine that is thrown away, in GitHub Actions only.
# usage: test-service.sh <release.tar.gz>
set -euo pipefail
export LC_ALL=C
umask 022

[[ ${GITHUB_ACTIONS:-} == true ]] || { echo 'test-service: this changes users and services. It runs in GitHub Actions only.' >&2; exit 1; }

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
archive=$1
address=http://127.0.0.1:5000
finish() {
    local status=$?
    [[ $status -eq 0 ]] || journalctl --unit=rdvba-site --no-pager --lines=80
    exit "$status"
}
trap finish EXIT

# same <what> <expected> <found>
same() {
    [[ $2 == "$3" ]] || { printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"; exit 1; }
    echo "ok      $1"
}

useradd --system --no-create-home --shell /usr/sbin/nologin rdvba-web
release=$(tar --extract --gzip --to-stdout --file="$archive" ./RELEASE)
folder=/srv/rdvba/releases/$release
install -d /etc/rdvba "$folder"
tar --extract --gzip --file="$archive" --directory="$folder" --no-same-owner --no-same-permissions
cmp "$here/appsettings.json" "$folder/appsettings.json"
echo "ok      the host's settings are at the release's root"
echo 'AllowedHosts=site.example' | install --mode=600 /dev/stdin /etc/rdvba/site.env
install --mode=644 "$here/server/rdvba-site.service" /etc/systemd/system/rdvba-site.service
install --mode=755 "$here/server/rdvba-release.sh" /usr/local/sbin/rdvba-release
# the blog's job isn't run here: it asks the blog. test-database.sh runs its script, and here systemd reads its units.
useradd --system --no-create-home --shell /usr/sbin/nologin rdvba-blog
install -D --mode=755 "$here/server/refresh-blog.sh" /usr/local/lib/rdvba/refresh-blog
install --mode=644 "$here/server/rdvba-blog.service" "$here/server/rdvba-blog.timer" /etc/systemd/system/

# the database is tested elsewhere: here, rdvba_open connects and nobody else does.
cat >"$RUNNER_TEMP/psql" <<'P'
#!/bin/bash
[[ " $* " == *' --username=rdvba_open '* ]]
P
rm -f /usr/bin/psql
install --mode=755 "$RUNNER_TEMP/psql" /usr/bin/psql

systemctl daemon-reload
rdvba-release <<<"$release"
systemd-analyze verify /etc/systemd/system/rdvba-site.service /etc/systemd/system/rdvba-blog.service /etc/systemd/system/rdvba-blog.timer

# get <path>: the status of the answer, then its text
get() {
    curl --silent --max-time 30 --header "Host: ${2:-site.example}" --write-out ' %{http_code}' "$address$1"
}
same 'the site is the release' "releases/$release" "$(readlink /srv/rdvba/current)"
same 'the health route answers' '"up" 200' "$(get /api/health)"
same 'another name is refused' '400' "$(get /api/health other.example | grep -oE '[0-9]+$')"
pages=("$folder"/content/fr/*.json)
answer=$(get "/api/content/$(basename "${pages[0]}" .json)/fr")
same "a page's text is read from the release" '200' "${answer##* }"

# ask <path> <curl options...>: the status of the answer. Its headers and its body stay in files.
ask() {
    curl --silent --max-time 30 --header 'Host: site.example' --dump-header "$RUNNER_TEMP/headers" --output "$RUNNER_TEMP/body" \
        --write-out '%{http_code}' "${@:2}" "$address$1"
}
# header <name>: its value in the last answer, or nothing
header() {
    sed --quiet "s/^$1: //Ip" "$RUNNER_TEMP/headers" | tr -d '\r'
}
# shows <what> <file of the front end>: the last answer's body is that file
shows() {
    cmp --silent "$folder/wwwroot/$2" "$RUNNER_TEMP/body" || { echo "FAILED  $1"; exit 1; }
    echo "ok      $1"
}
# sends <what>: the last answer has each header of the host's settings
sends() {
    local name value count=0
    while IFS=$'\t' read -r name value; do
        same "$1 has $name" "$value" "$(header "$name")"
        count=$((count + 1))
    done < <(jq -r '.RDWeb.ResponseHeaders | to_entries[] | [.key, .value] | @tsv' "$folder/appsettings.json")
    [[ $count -gt 0 ]] || { echo "FAILED  no header was read from the settings"; exit 1; }
}

same 'an address finds its page' '200' "$(ask /about)"
same 'with no redirect' '' "$(header Location)"
shows 'and it is the page' about.html
same 'a page is asked for again each time' 'no-cache' "$(header Cache-Control)"
sends 'a page'
same 'a route answers' '200' "$(ask /api/health)"
sends 'a route'
same 'an unknown address is not found, for a browser' '404' "$(ask /no-such-page --header 'Accept: text/html')"
shows "and it shows the site's page" 404.html
sends 'the 404'
same 'an unknown address is not found, for a script' '404' "$(ask /no-such-page --header 'Accept: application/json')"
same 'with problem details' 'application/problem+json' "$(header Content-Type | cut -d';' -f1)"
hashed=("$folder"/wwwroot/assets/*.js)
same 'a hashed file is served' '200' "$(ask "/assets/$(basename "${hashed[0]}")")"
same 'and kept for a year' 'max-age=31536000, immutable' "$(header Cache-Control)"

process=$(systemctl show --property=MainPID --value rdvba-site)
same 'the service is rdvba-web' 'rdvba-web' "$(stat --format=%U "/proc/$process")"
same 'it has no capability, and can get none' 'CapEff:0000000000000000 NoNewPrivs:1 Seccomp:2' \
    "$(grep -E '^(CapEff|NoNewPrivs|Seccomp):' "/proc/$process/status" | tr -d '\t' | sort | paste -sd' ')"
# writes <folder>: whether the service's own view of the disk lets its user write there
writes() {
    nsenter --target "$process" --mount -- setpriv --reuid=rdvba-web --regid=rdvba-web --clear-groups bash -c "touch '$1/test' 2>/dev/null && echo yes || echo no"
}
install -d --mode=777 /srv/rdvba/open
same 'it writes in its own folder' 'yes' "$(writes /var/lib/rdvba)"
same 'and in no other, even one that is open to everyone' 'no' "$(writes /srv/rdvba/open)"

systemctl stop rdvba-site
systemd-analyze security --no-pager rdvba-site.service | tail -n 1
echo 'Everything passed.'
