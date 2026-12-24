#!/usr/bin/env bash
# Sends a release to a server, which deploys it: deploy/server/receive-release.sh is the other end.
# usage: send-release.sh <release.tar.gz> <the proof of where it was built>
#
# The server and the key come from the environment: DEPLOY_HOST, DEPLOY_PORT, DEPLOY_KEY and DEPLOY_KNOWN_HOSTS. They go to ssh in files that only this user
# can read, never on a command line, and what comes on ssh's standard error is never shown: it can name the server.
# What the server's scripts say comes on its output.
set -euo pipefail
umask 077

# The secrets of the site that this job was given, by the names that deploy/server/rdvba-release.sh takes. They go on ssh's input.
settings=()

archive=$1
proof=$2

fail() {
    echo "::error title=Not deployed::$1"
    exit 1
}

[[ $DEPLOY_HOST =~ ^[A-Za-z0-9.:-]+$ ]] || fail 'DEPLOY_HOST is not a name or an address.'
[[ $DEPLOY_PORT =~ ^[0-9]{1,5}$ ]] || fail 'DEPLOY_PORT is not a port.'

release=$(tar --extract --gzip --to-stdout --file="$archive" ./RELEASE)
sum=$(sha256sum <"$archive")
sum=${sum%% *}

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
tr -d '\r' <<<"$DEPLOY_KEY" >"$work/key"
tr -d '\r' <<<"$DEPLOY_KNOWN_HOSTS" >"$work/known_hosts"
cat >"$work/config" <<CONFIG
Host site
    HostName $DEPLOY_HOST
    Port $DEPLOY_PORT
    User rdvba-deploy
    IdentityFile $work/key
    IdentitiesOnly yes
    IdentityAgent none
    PreferredAuthentications publickey
    StrictHostKeyChecking yes
    UserKnownHostsFile $work/known_hosts
    GlobalKnownHostsFile /dev/null
    UpdateHostKeys no
    BatchMode yes
    ConnectTimeout 30
    ServerAliveInterval 30
    ServerAliveCountMax 10
CONFIG

{
    # the proof is one JSON document a line, and the newest is first.
    jq --compact-output . "$proof" | sed --quiet 1p
    for name in "${settings[@]}"; do printf '%s=%s\n' "$name" "${!name}"; done
    echo
    cat -- "$archive"
} >"$work/upload"

echo "Sending $release."
status=0
ssh -T -F "$work/config" -E "$work/log" site "deploy $release $sum" <"$work/upload" 2>"$work/errors" || status=$?
if [[ $status -eq 255 ]]; then
    case $(cat -- "$work/log") in
        *'Host key verification failed'*) fail "the server's key is not the one in DEPLOY_KNOWN_HOSTS, or that line has another name or port than DEPLOY_HOST and DEPLOY_PORT." ;;
        *'Permission denied'*) fail 'the server refused DEPLOY_KEY.' ;;
        *'error in libcrypto'* | *'invalid format'*) fail 'DEPLOY_KEY is not a whole private key.' ;;
        *) fail 'the server could not be reached, or the connection was lost.' ;;
    esac
fi
[[ $status -eq 0 ]] || fail "the server did not take $release. When the lines above don't say why, /var/lib/rdvba-deploy/errors.log does, on the server."

echo "Deployed $release."
if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then echo "Deployed \`$release\`." >>"$GITHUB_STEP_SUMMARY"; fi
