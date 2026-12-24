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

# the database is tested elsewhere: here, rdvba_open connects and nobody else does.
cat >"$RUNNER_TEMP/psql" <<'P'
#!/bin/bash
[[ " $* " == *' --username=rdvba_open '* ]]
P
rm -f /usr/bin/psql
install --mode=755 "$RUNNER_TEMP/psql" /usr/bin/psql

systemctl daemon-reload
rdvba-release <<<"$release"
systemd-analyze verify /etc/systemd/system/rdvba-site.service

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
if [[ -d $folder/wwwroot ]]; then same 'the front end is served' '200' "$(get /index.html | grep -oE '[0-9]+$')"; fi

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
