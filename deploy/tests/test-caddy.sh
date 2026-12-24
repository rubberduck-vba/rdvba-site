#!/usr/bin/env bash
# Runs deploy/server/Caddyfile in Caddy's container, for a name of this machine, in front of a server that answers 200 once it has read the request.
# It takes the machine's ports 80, 443 and 5000, in GitHub Actions only.
# usage: test-caddy.sh <Caddy's image>
set -euo pipefail
export LC_ALL=C

[[ ${GITHUB_ACTIONS:-} == true ]] || { echo 'test-caddy: this takes the ports of the site. It runs in GitHub Actions only.' >&2; exit 1; }

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
image=$1
name=site.localhost
upstream=
finish() {
    local status=$?
    [[ $status -eq 0 ]] || docker logs test-caddy || true
    docker rm --force test-caddy >/dev/null 2>&1 || true
    [[ -z $upstream ]] || kill "$upstream" 2>/dev/null || true
    exit "$status"
}
trap finish EXIT

# same <what> <expected> <found>
same() {
    [[ $2 == "$3" ]] || { printf 'FAILED  %s\n        expected: %s\n        found:    %s\n' "$1" "$2" "$3"; exit 1; }
    echo "ok      $1"
}

sed "s/SITE_NAME/$name/" "$here/server/Caddyfile" >"$RUNNER_TEMP/Caddyfile.test"

python3 -I -c '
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

# a .localhost name gets a certificate that Caddy signs itself.
docker run --detach --name test-caddy --network host --volume "$RUNNER_TEMP/Caddyfile.test:/etc/caddy/Caddyfile:ro" "$image" >/dev/null

# ask <name> <path> <curl options...>: the status of the answer, and where it redirects to
ask() {
    curl --silent --insecure --noproxy '*' --max-time 30 --resolve "$1:443:127.0.0.1" --output /dev/null --write-out '%{http_code} %{redirect_url}' \
        "${@:3}" "https://$1$2"
}

for _ in {1..30}; do
    if [[ $(ask "$name" / || true) == '200 ' ]]; then break; fi
    sleep 1
done
same 'the site is passed on' '200 ' "$(ask "$name" /)"
same 'www is sent to the name, for good, with its path and query' "301 https://$name/about?lang=fr" "$(ask "www.$name" '/about?lang=fr')"

# body <bytes>: the status of the answer to a request with that many bytes
body() {
    head --bytes="$1" /dev/zero | ask "$name" / --data-binary @-
}
same 'a request of 64 kB is passed on' '200 ' "$(body 64000)"
# Caddy stops reading in the middle of the request, so the status can be its own or that of a request it could not pass on.
same 'a larger one is refused' 'yes' "$([[ $(body 64001) =~ ^(413|502)\  ]] && echo yes || echo no)"
echo 'Everything passed.'
