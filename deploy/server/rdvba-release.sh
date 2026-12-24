#!/bin/bash
# Makes a release the one the site runs, and puts the one before it back when it doesn't answer. It runs as root.
#
#     rdvba-release         the release's name is the first line of the input. A NAME=value line for each setting to write can follow
#     rdvba-release back    goes back to the previous release
#
# rdvba-deploy can run it through sudo with no argument, so everything it is given is on the input, and is checked here.
# What it says is on its output, and can be public. What the programs it runs write is on standard error.
# It runs nothing of a release itself: the service does, as rdvba-web.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 022
trap '' HUP PIPE
cd /

# The settings that a deployment can write, in /etc/rdvba/secrets.env. A name that isn't here is refused: some variables would make .NET load other code.
readonly names=()

readonly root=/srv/rdvba
readonly service=rdvba-site.service
readonly health=http://127.0.0.1:5000/api/health
readonly form='[1-9][0-9]{0,17}-[1-9][0-9]{0,3}-[0-9a-f]{12}'

say() {
    echo "rdvba-release: $1" || true
}

fail() {
    say "$1"
    exit 1
}

# the release that a link names, or nothing
release_of() {
    local target
    target=$(readlink -- "$root/$1") || return 0
    target=${target#releases/}
    if [[ $target =~ ^$form$ ]]; then echo "$target"; fi
}

# point <link> <release>: a rename replaces the link at once, so there is always one.
point() {
    ln --symbolic --force --no-dereference -- "releases/$2" "$root/.$1.new"
    mv --force --no-target-directory -- "$root/.$1.new" "$root/$1"
}

# restarts the service, and asks the health route until it answers
answers() {
    systemctl restart "$service" >&2 || return 1
    for _ in {1..30}; do
        if [[ $(curl --silent --fail --noproxy '*' --max-time 5 --header @- "$health" <<<"Host: $host") == '"up"' ]]; then return 0; fi
        sleep 2
    done
    return 1
}

# connects <database user>: whether the site's system user can connect as that one
connects() {
    runuser -u rdvba-web -- psql --no-psqlrc --no-password --quiet --username="$1" --dbname=rdvba --command='SELECT 1' </dev/null >/dev/null 2>&1
}

exec 9>/run/rdvba-release.lock
flock --wait 300 9 || fail 'another release is being started.'

settings=()
if [[ $# -eq 1 && $1 == back ]]; then
    release=$(release_of previous)
    [[ -n $release ]] || fail 'there is no previous release.'
elif [[ $# -eq 0 ]]; then
    IFS= read -r release || true
    [[ $release =~ ^$form$ ]] || fail 'the name is not that of a release.'
    while IFS= read -r line; do settings+=("$line"); done
else
    fail 'usage: rdvba-release [back]'
fi

folder=$root/releases/$release
[[ -d $folder && ! -L $folder && -x $folder/host/RDCore.Web.Host ]] || fail "$release is not on this server."

# the one name the site answers to
host=$(sed --quiet 's/^AllowedHosts=//p' /etc/rdvba/site.env | tail --lines=1)
[[ $host =~ ^[A-Za-z0-9.-]+$ ]] || fail '/etc/rdvba/site.env gives no name in AllowedHosts, or more than one.'

if [[ $# -eq 0 ]]; then
    # the site reads what is public, and nothing else, whatever its settings say.
    connects rdvba_open || fail "the site can't connect to the database as rdvba_open."
    for user in rdvba_site rdvba_owner; do
        if connects "$user"; then fail "the site can connect to the database as $user, and must not."; fi
    done
fi

if [[ ${#settings[@]} -gt 0 ]]; then
    for line in "${settings[@]}"; do
        # only what systemd reads as it is written: no space, quote or backslash.
        [[ $line =~ ^([A-Za-z_][A-Za-z0-9_]*)=([A-Za-z0-9+/=_.~:@-]{1,4000})$ ]] || fail 'a setting is not written NAME=value, or its value has a character that is not taken.'
        [[ " ${names[*]} " == *" ${BASH_REMATCH[1]} "* ]] || fail "${BASH_REMATCH[1]} is not a setting that a deployment writes."
    done
    file=$(mktemp /etc/rdvba/.secrets.XXXXXXXX)
    printf '%s\n' "${settings[@]}" >"$file"
    mv --force -- "$file" /etc/rdvba/secrets.env
fi

before=$(release_of current)
point current "$release"
if answers; then
    if [[ -n $before && $before != "$release" ]]; then point previous "$before"; fi
    say "the site runs $release."
    exit 0
fi

say "$release doesn't answer. Its log is on the server: journalctl -u rdvba-site"
if [[ -z $before ]]; then
    rm -f -- "$root/current"
    systemctl stop "$service" >&2 || true
    fail 'there was no release before it, so the site is stopped.'
fi
[[ $before != "$release" ]] || fail 'it is the release that was running, so there is nothing to put back.'
point current "$before"
answers || fail "$before was put back, and doesn't answer either."
fail "the site runs $before again."
