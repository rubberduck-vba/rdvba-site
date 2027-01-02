#!/usr/bin/env bash
# Runs deploy/server/Caddyfile in Caddy's container, for a name of this machine, in front of a server that answers 200 once it has read the request.
# Caddy and that server share a network of their own, which has a loopback and nothing else: the machine's ports stay free, and what holds them doesn't matter.
# It enters that network with sudo, so it runs in GitHub Actions only.
# usage: test-caddy.sh <Caddy's image>
set -euo pipefail
export LC_ALL=C

[[ ${GITHUB_ACTIONS:-} == true ]] || { echo 'test-caddy: this uses docker and sudo. It runs in GitHub Actions only.' >&2; exit 1; }

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
image=$1
name=site.localhost
caddy=
upstream=
finish() {
    local status=$?
    [[ $status -eq 0 ]] || docker logs test-caddy || true
    # before the container goes: its process names the network.
    [[ -z $upstream ]] || stop_upstream || true
    docker rm --force test-caddy >/dev/null 2>&1 || true
    exit "$status"
}
trap finish EXIT

# same <what> <expected> <found>
same() {
    [[ $2 == "$3" ]] || { printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"; exit 1; }
    echo "ok      $1"
}
running() {
    [[ $(docker inspect --format '{{.State.Running}}' test-caddy) == true ]] || { echo "FAILED  Caddy's container has ended. Its log follows."; exit 1; }
}
# inside <command...>: runs one of the machine's programs in Caddy's network
inside() {
    sudo nsenter --net="/proc/$caddy/ns/net" -- "$@"
}
# found by its network: sudo doesn't pass on a signal from the script that started it.
stop_upstream() {
    sudo pkill --ns "$caddy" --nslist net python3
}

sed "s/SITE_NAME/$name/" "$here/server/Caddyfile" >"$RUNNER_TEMP/Caddyfile.test"

# a .localhost name gets a certificate that Caddy signs itself.
docker run --detach --name test-caddy --network none --tmpfs /var/lib/caddy --volume "$RUNNER_TEMP/Caddyfile.test:/etc/caddy/Caddyfile:ro" "$image" >/dev/null
running
caddy=$(docker inspect --format '{{.State.Pid}}' test-caddy)

inside python3 -I -c '
import http.server

class Upstream(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.rfile.read(int(self.headers.get("Content-Length", 0)))
        self.send_response(200)
        self.send_header("Content-Length", "0")
        self.end_headers()
    do_POST = do_GET

http.server.ThreadingHTTPServer(("127.0.0.1", 5000), Upstream).serve_forever()
' &
upstream=$!

# ask <name> <path> <curl options...>: the status of the answer, and where it redirects to
ask() {
    inside curl --silent --insecure --noproxy '*' --max-time 30 --resolve "$1:443:127.0.0.1" --output /dev/null --write-out '%{http_code} %{redirect_url}' \
        "${@:3}" "https://$1$2"
}

for _ in {1..30}; do
    running
    # each name has a certificate of its own.
    if [[ $(ask "$name" / || true) == '200 ' && $(ask "www.$name" / || true) == '301 '* ]]; then break; fi
    sleep 1
done
same 'the site is passed on' '200 ' "$(ask "$name" /)"
same 'search engines are told to leave the name out' 'noindex' \
    "$(inside curl --silent --insecure --noproxy '*' --max-time 30 --resolve "$name:443:127.0.0.1" --output /dev/null --write-out '%header{x-robots-tag}' "https://$name/")"
same 'www is sent to the name, for good, with its path and query' "301 https://$name/about?lang=fr" "$(ask "www.$name" '/about?lang=fr')"

# body <bytes>: the status of the answer to a request with that many bytes
body() {
    head --bytes="$1" /dev/zero | ask "$name" / --data-binary @-
}
same 'a request of 64 kB is passed on' '200 ' "$(body 64000)"
same 'a larger one is refused' '413 ' "$(body 64001)"

if inside curl --silent --noproxy '*' --max-time 5 --output /dev/null http://127.0.0.1:2019/config/; then
    same "no other program reads or changes Caddy's settings" 'no answer' 'an answer'
fi
echo "ok      no other program reads or changes Caddy's settings"
docker exec test-caddy caddy reload --force --config /etc/caddy/Caddyfile >/dev/null 2>&1 || same 'Caddy itself takes them again' 'reloaded' 'refused'
echo 'ok      Caddy itself takes them again'

stop_upstream
wait "$upstream" 2>/dev/null || true
upstream=
same 'a site that is down is a 502' '502 ' "$(ask "$name" /while-down)"
same "and Caddy's log has nothing of the request" 0 "$(docker logs test-caddy 2>&1 | grep --count while-down || true)"
echo 'Everything passed.'
