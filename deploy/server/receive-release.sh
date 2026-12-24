#!/bin/bash
# Receives a release and deploys it. sshd runs this, and nothing else, for whoever signs in as rdvba-deploy: a request is
#
#     deploy <release> <the archive's SHA-256>
#
# On its input come the proof of where the archive was built (one line of JSON), a NAME=value line for each setting to write, an empty line, and the archive.
# What this script says goes to a public log, so it says it on its output, in its own words. What the programs write on standard error can name the server, or
# quote a row: it stays here, in errors.log.
#
# The archive is unpacked only once it is proven to come from this repository's main branch, so the key that signs in here can't bring anything else.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 022
# a deployment that has begun goes on to its end when the connection is lost.
trap '' HUP PIPE

readonly repository=rubberduck-vba/rdvba-site
readonly workflow=$repository/.github/workflows/deploy.yml
readonly home=/var/lib/rdvba-deploy
readonly releases=/srv/rdvba/releases
readonly incoming=$releases/.incoming
readonly limit=$((500 * 1024 * 1024))
readonly kept=5
# a release is named by the run that built it, that run's attempt, and the start of its commit: 51496946255-1-c24fea8f0a1b
readonly form='([1-9][0-9]{0,17})-([1-9][0-9]{0,3})-[0-9a-f]{12}'

say() {
    echo "receive-release: $1" || true
}

fail() {
    say "$1"
    exit 1
}

# the release that a link of /srv/rdvba names, or nothing
release_of() {
    local target
    target=$(readlink -- "/srv/rdvba/$1") || return 0
    target=${target#releases/}
    if [[ $target =~ ^$form$ ]]; then echo "$target"; fi
}

[[ ${SSH_ORIGINAL_COMMAND:-} =~ ^deploy\ ($form)\ ([0-9a-f]{64})$ ]] || fail 'the one request is: deploy <release> <sha256>.'
release=${BASH_REMATCH[1]}
run=${BASH_REMATCH[2]}
attempt=${BASH_REMATCH[3]}
sum=${BASH_REMATCH[4]}

cd "$home"
exec 9>deploy.lock
flock --nonblock 9 || fail 'another deployment is running.'
# each deployment starts the file again, and it takes 1 MB at most.
exec 2> >(exec 9>&-; umask 077; head --bytes=1M >errors.log; exec cat >/dev/null)

# an old release can have a fault that a later one repaired, so the key can't bring one back. The way back is on the server: rdvba-release back.
current=$(release_of current)
if [[ $current =~ ^$form$ ]] && ((run < BASH_REMATCH[1] || (run == BASH_REMATCH[1] && attempt < BASH_REMATCH[2]))); then
    fail "$release is older than $current, which the site runs."
fi

# --- the upload

trap 'rm -rf -- "$incoming"' EXIT
rm -rf -- "$incoming"
mkdir -- "$incoming"
archive=$incoming/release.tar.gz

settings=()
lines=0
while IFS= read -r -t 60 -n 200000 line && [[ -n $line ]]; do
    lines=$((lines + 1))
    [[ $lines -le 50 ]] || fail 'there are too many lines before the archive.'
    if [[ $line == '{'* ]]; then printf '%s\n' "$line" >>"$incoming/proof.jsonl"; else settings+=("$line"); fi
done

timeout 900 head --bytes=$((limit + 1)) >"$archive" || fail 'the upload did not end.'
[[ $(stat --format=%s -- "$archive") -le $limit ]] || fail 'the archive is too large.'
[[ $(sha256sum <"$archive") == "$sum  -" ]] || fail 'the archive is not the one that was sent: its checksum differs.'

[[ -s $incoming/proof.jsonl ]] || fail 'the archive came without its proof.'
GH_NO_UPDATE_NOTIFIER=1 gh attestation verify "$archive" --bundle "$incoming/proof.jsonl" --repo "$repository" --signer-workflow "$workflow" \
    --source-ref refs/heads/main --deny-self-hosted-runners </dev/null >/dev/null || fail "the archive is not proven to come from the main branch of $repository."

# --- the release's folder

if [[ $release != "$current" ]]; then
    mkdir -- "$incoming/release"
    tar --extract --gzip --file="$archive" --directory="$incoming/release" --no-same-owner --no-same-permissions
    # the name is in the archive too, where the proof covers it.
    [[ $(cat -- "$incoming/release/RELEASE") == "$release" ]] || fail 'the archive is another release.'
    chmod 755 -- "$incoming/release"
    touch -- "$incoming/release"
    rm -rf -- "${releases:?}/$release"
    mv --no-target-directory -- "$incoming/release" "$releases/$release"
fi
rm -f -- "$archive"

# --- the database

# any server that isn't marked as staging makes a backup, encrypted for a key that isn't here.
if [[ $(cat /etc/rdvba/environment || true) != staging ]]; then
    backup=/var/backups/rdvba/$(date -u +%Y%m%dT%H%M%SZ).dump.age
    if ! (umask 027 && pg_dump --username=rdvba_owner --no-password --format=custom rdvba </dev/null | age -R /etc/rdvba/backup.pub -o "$backup.part"); then
        rm -f -- "$backup.part"
        fail 'the backup failed, so nothing was changed.'
    fi
    mv -- "$backup.part" "$backup"
    say 'the database is backed up.'
fi

# PostgreSQL's errors can quote a row, so they stay on the server too.
if ! (umask 077 && bash "$releases/$release/database/apply-database.sh" </dev/null >"$home/database.log" 2>&1); then
    fail "the database's changes failed, and the site still runs what it ran. The reason is on the server, in $home/database.log."
fi
grep -E '^(Applying [0-9a-z.-]+|The database has every change.*)$' -- "$home/database.log" || true

# --- the switch, which only root can do

printf '%s\n' "$release" "${settings[@]}" | sudo --non-interactive /usr/local/sbin/rdvba-release || exit 1

# --- the old releases: the last five stay, and the two that the links name

current=$(release_of current)
previous=$(release_of previous)
count=0
while read -r _ name; do
    [[ $name =~ ^$form$ ]] || continue
    count=$((count + 1))
    if [[ $count -gt $kept && $name != "$current" && $name != "$previous" ]]; then rm -rf -- "${releases:?}/$name"; fi
done < <(find "$releases" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' | sort --numeric-sort --reverse)
