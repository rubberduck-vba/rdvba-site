#!/usr/bin/env bash
# Sets up a server as the files of deploy/server do, and deploys invented releases to it through ssh, sudo and the real scripts.
# It runs as root in a container that is thrown away. What the container doesn't have is played by small programs, made below: systemd, the site, PostgreSQL,
# age and GitHub's proof. Each writes what it was asked in one file, which the test reads, and four of them write a marked line on standard error, as if it named
# the server: it must never leave it.
set -euo pipefail
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
umask 022

[[ -f /.dockerenv ]] || { echo 'test-server: this changes users, sudo and sshd. It runs in a container only.' >&2; exit 1; }

repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
work=/test
mkdir "$work"
calls=$work/calls
failures=0
apt-get update -qq
apt-get install -qq --yes --no-install-recommends jq openssh-server sudo >/dev/null

# --- helpers

passed() {
    echo "ok      $1"
}

failed() {
    echo "FAILED  $1"
    [[ -z ${2:-} ]] || printf '%s\n' "$2" | sed 's/^/        /'
    failures=$((failures + 1))
}

# same <what> <expected> <found>
same() {
    if [[ $2 == "$3" ]]; then passed "$1"; else failed "$1" "expected: $2"$'\n'"found:    $3"; fi
}

# works <what> <command...>, and refused <what> <part of the message> <command...>. What they said stays in $said.
works() {
    if said=$("${@:2}" 2>&1); then passed "$1"; else failed "$1" "$said"; fi
}
refused() {
    if said=$("${@:3}" 2>&1); then
        failed "$1" "it was accepted: $said"
    elif [[ $said == *"$2"* ]]; then
        passed "$1"
    else
        failed "$1" "$said"
    fi
}

# hidden <what>: none of what the programs wrote is in $said
hidden() {
    if [[ $said == *marked-error* ]]; then failed "$1" "$said"; else passed "$1"; fi
}

link() {
    basename -- "$(readlink "/srv/rdvba/$1" || echo none)"
}

# runs <what> <current> <previous>: the two links
runs() {
    same "$1" "$2 $3" "$(link current) $(link previous)"
}

# play <program>: makes it from the input. note writes one line in the file of calls.
play() {
    { printf '#!/bin/bash\nnote() { echo "$*" >>%s; }\n' "$calls"; cat; } >"/usr/bin/$1"
    chmod 755 "/usr/bin/$1"
}

# --- the programs that the container doesn't have. A file in $work makes one of them fail.

touch "$calls"
chmod 666 "$calls"
play systemctl <<'P'
note "systemctl $*"
echo 'marked-error of systemctl' >&2
P
play sleep <<'P'
P
# the site: it answers when the release that current names isn't marked as broken
play curl <<'P'
read -r header
note "curl $header ${*: -1}"
[[ ! -e /srv/rdvba/current/broken ]] || exit 7
printf '"up"'
P
# GitHub's proof: good when it names the archive's checksum
play gh <<'P'
note "gh ${*:1:2} ${*:4:1} ${*:6}"
echo 'marked-error of gh' >&2
[[ $(jq --raw-output .proves "$5") == "$(sha256sum <"$3" | cut -d' ' -f1)" ]]
P
play psql <<'P'
user=${PGUSER:-}
for argument; do [[ $argument != --username=* ]] || user=${argument#*=}; done
note "psql $user by $(id -un)"
cat >/dev/null
case "$(id -un) $user" in
    'rdvba-web rdvba_open') ;;
    'rdvba-deploy rdvba_owner') [[ ! -e /test/database-fails ]] || { echo 'DETAIL:  Failing row contains (marked-row).' >&2; exit 3; }; echo 'The database has every change, up to 0001.' ;;
    'rdvba-web rdvba_site') [[ -e /test/door-open ]] ;;
    *) exit 2 ;;
esac
P
play pg_dump <<'P'
note "pg_dump by $(id -un)"
echo 'marked-error of pg_dump' >&2
[[ ! -e /test/backup-fails ]] || exit 1
echo dump
P
play age <<'P'
[[ $1 == -R && -s $2 && $3 == -o ]] || exit 1
echo 'marked-error of age' >&2
cat >"$4"
P

# --- a server, up to the point where install.sh is run

useradd --system --create-home --home-dir /var/lib/rdvba-deploy --shell /bin/bash rdvba-deploy
useradd --system --no-create-home --shell /usr/sbin/nologin rdvba-web
useradd --system --no-create-home --shell /usr/sbin/nologin rdvba-blog
install -d /srv/rdvba /etc/rdvba /run/sshd
install -d -o rdvba-deploy -g rdvba-deploy /srv/rdvba/releases
install -d -o rdvba-deploy -m 750 /var/backups/rdvba
ssh-keygen -q -t ed25519 -N '' -C 'someone@somewhere' -f "$work/key"
ssh-keygen -q -t ed25519 -N '' -f "$work/other"
printf 'Port 2222\nListenAddress 127.0.0.1\n' >/etc/ssh/sshd_config.d/00-test.conf
install=$repository/deploy/server/install.sh

refused 'install.sh wants an environment' 'usage' bash "$install" test "$work/key.pub"
refused 'install.sh wants the public half of the key' 'not the one line' bash "$install" staging "$work/key"
refused 'install.sh refuses to lock everyone else out' 'lock you out' bash "$install" staging "$work/key.pub"
same 'and installed nothing' 'none' "$(ls /etc/ssh/sshd_config.d/10-rdvba-deploy.conf 2>/dev/null || echo none)"
echo 'AllowUsers root' >>/etc/ssh/sshd_config.d/00-test.conf
refused 'install.sh wants the key of the backups in production' 'backup.pub' bash "$install" production "$work/key.pub"
works 'install.sh installs' bash "$install" staging "$work/key.pub"
same 'with the job that reads the blog, started by its timer' '755 644 644 1' \
    "$(stat --format=%a /usr/local/lib/rdvba/refresh-blog /etc/systemd/system/rdvba-blog.{service,timer} | paste -sd' ') $(grep -c '^systemctl enable .*rdvba-blog.timer' "$calls")"
works 'install.sh installs again' bash "$install" staging "$work/key.pub"
same 'the key is restricted, and its comment is left out' \
    "restrict,command=\"/usr/local/lib/rdvba/receive-release\" $(cut -d' ' -f1,2 "$work/key.pub") deploy" "$(cat /etc/rdvba/deploy.keys)"
same 'the settings are root only' '600 root' "$(stat --format='%a %U' /etc/rdvba/site.env)"
works 'sudo takes its file' visudo --check
echo 'AllowedHosts=site.example' >/etc/rdvba/site.env
/usr/sbin/sshd
export DEPLOY_HOST=127.0.0.1 DEPLOY_PORT=2222 DEPLOY_KEY DEPLOY_KNOWN_HOSTS
DEPLOY_KEY=$(cat "$work/key")
DEPLOY_KNOWN_HOSTS="[127.0.0.1]:2222 $(cut -d' ' -f1,2 /etc/ssh/ssh_host_ed25519_key.pub)"

# --- invented releases

commit=0123456789ab
# make <release> [the name inside it]: an archive and its proof
make() {
    local tree=$work/$1
    mkdir -p "$tree/host" "$tree/database"
    echo "${2:-$1}" >"$tree/RELEASE"
    printf '#!/bin/bash\n' >"$tree/host/RDCore.Web.Host"
    chmod 755 "$tree/host/RDCore.Web.Host"
    cp "$repository"/database/*.sql "$repository/database/apply-database.sh" "$tree/database/"
    pack "$1"
}
pack() {
    tar --create --gzip --file "$work/$1.tar.gz" --directory "$work/$1" .
    jq --null-input --arg sum "$(sha256sum <"$work/$1.tar.gz" | cut -d' ' -f1)" '{proves: $sum}' >"$work/$1.proof"
}
# send <release>
send() {
    bash "$repository/deploy/send-release.sh" "$work/$1.tar.gz" "$work/$1.proof"
}
# sent <release> <proof> <checksum>: the same request with a part changed, and with everything the server lets out
sent() {
    { jq --compact-output . "$2"; echo; cat "$work/$1.tar.gz"; } | ssh -i "$work/key" "${options[@]}" rdvba-deploy@127.0.0.1 "deploy $1 $3"
}
sum_of() {
    sha256sum <"$work/$1.tar.gz" | cut -d' ' -f1
}
kept=/var/lib/rdvba-deploy/errors.log
one=101-1-$commit two=102-1-$commit three=103-1-$commit

# --- what the key opens

options=(-T -F /dev/null -p 2222 -o BatchMode=yes -o IdentitiesOnly=yes -o "UserKnownHostsFile=$work/known" -o StrictHostKeyChecking=yes)
echo "$DEPLOY_KNOWN_HOSTS" >"$work/known"
# asks <what the client asks>, with nothing on the input
asks() {
    ssh -i "$work/key" "${options[@]}" rdvba-deploy@127.0.0.1 "$@" </dev/null
}
request='the one request is'
sum=$(printf 'x' | sha256sum | cut -d' ' -f1)
refused 'the key opens no shell' "$request" asks
for command in id 'bash -i' "deploy ../$one $sum" "deploy $one" "deploy $one $sum; id" "deploy $one $sum"$'\nid' "deploy 0$one $sum" "deploy $one ${sum^^}" \
    "deploy 1234567890123456789-1-$commit $sum" 'back' '/usr/lib/openssh/sftp-server'; do
    refused "the key can't ask for ${command@Q}" "$request" asks "$command"
done
refused 'the key forwards no port' 'administratively prohibited' ssh -i "$work/key" "${options[@]}" -W 127.0.0.1:2222 rdvba-deploy@127.0.0.1
refused 'another key is refused' 'Permission denied' ssh -i "$work/other" "${options[@]}" rdvba-deploy@127.0.0.1 id

as_deploy() {
    runuser -u rdvba-deploy -- "$@"
}
refused 'the user is root for no other program' 'a password is required' as_deploy sudo -n id
refused 'nor for the script with an argument' 'a password is required' as_deploy sudo -n /usr/local/sbin/rdvba-release back
for name in '' ../releases "$one/.." "$one x" 101-1 "$three"; do
    refused "root's script refuses the release '$name'" 'rdvba-release: ' as_deploy sudo -n /usr/local/sbin/rdvba-release <<<"$name"
done

# --- deployments

make "$one"
: >"$calls"
works 'the first release is deployed' send "$one"
runs 'the site runs it' "$one" none
same 'in order: the proof, the changes, the rights of the site, the restart, the health route' "\
gh attestation verify --bundle --repo rubberduck-vba/rdvba-site --signer-workflow rubberduck-vba/rdvba-site/.github/workflows/deploy.yml --source-ref refs/heads/main --deny-self-hosted-runners
psql rdvba_owner by rdvba-deploy
psql rdvba_open by rdvba-web
psql rdvba_site by rdvba-web
psql rdvba_owner by rdvba-web
systemctl restart rdvba-site.service
curl Host: site.example http://127.0.0.1:5000/api/health" "$(cat "$calls")"
works 'the same release again is taken' sent "$one" "$work/$one.proof" "$(sum_of "$one")"
hidden 'what the programs wrote stays on the server'
same 'in a file of its own' '600 rdvba-deploy marked-error of gh marked-error of systemctl' "$(stat --format='%a %U' "$kept") $(grep marked-error "$kept" | paste -sd' ')"
runs 'and there is still none before it' "$one" none

make "$two"
works 'the next release is deployed' send "$two"
runs 'and the first is the way back' "$two" "$one"
same 'nothing is left of the upload' 'none' "$(ls -d /srv/rdvba/releases/.incoming 2>/dev/null || echo none)"
refused 'an older release is refused' 'is older than' send "$one"

make "$three"
touch "$work/$three/broken"
pack "$three"
refused 'a release that does not answer fails' "the site runs $two again" send "$three"
runs 'and the one before it is back' "$two" "$one"

# --- what is refused, with the site as it was

good=104-1-$commit
make "$good"
right=$(sum_of "$good")
refused 'an archive with another checksum' 'its checksum differs' sent "$good" "$work/$good.proof" "$sum"
refused 'an archive that another proof is for' 'is not proven' sent "$good" "$work/$one.proof" "$right"
hidden "and gh's own words stay on the server"
echo '{"proves": ""}' >"$work/none.proof"
refused 'an archive with a proof of nothing' 'is not proven' sent "$good" "$work/none.proof" "$right"
no_proof() {
    { echo; cat "$work/$good.tar.gz"; } | ssh -i "$work/key" "${options[@]}" rdvba-deploy@127.0.0.1 "deploy $good $right"
}
refused 'an archive with no proof' 'without its proof' no_proof
make "105-1-$commit" "$good"
refused 'an archive that is another release' 'is another release' sent "105-1-$commit" "$work/105-1-$commit.proof" \
    "$(sum_of "105-1-$commit")"
same 'none of them was unpacked' 'none' "$(ls -d "/srv/rdvba/releases/$good" "/srv/rdvba/releases/105-1-$commit" 2>/dev/null || echo none)"

touch "$work/database-fails"
refused 'a change that fails' 'the site still runs what it ran' send "$good"
if [[ $said == *marked-row* ]]; then failed 'its error stays on the server' "$said"; else passed 'its error stays on the server'; fi
same 'where root reads it' '1' "$(grep -c marked-row /var/lib/rdvba-deploy/database.log)"
rm "$work/database-fails"
touch "$work/door-open"
refused 'a site that can write in the database' 'as rdvba_site, and must not' send "$good"
rm "$work/door-open"
runs 'the site runs what it ran' "$two" "$one"

# --- a setting

# with <line>: root's script, as a deployment calls it
with() {
    printf '%s\n' "$two" "$1" | as_deploy sudo -n /usr/local/sbin/rdvba-release
}
refused 'a setting that no part has named' 'DOTNET_STARTUP_HOOKS is not a setting' with 'DOTNET_STARTUP_HOOKS=/tmp/x.dll'
sed -i 's/^readonly names=()$/readonly names=(Test__Secret)/' /usr/local/sbin/rdvba-release
works 'a setting that one has named' with 'Test__Secret=marked-secret'
if [[ $said == *marked-secret* ]]; then failed 'its value is not shown' "$said"; else passed 'its value is not shown'; fi
same 'root alone can read it' '600 root Test__Secret=marked-secret' "$(stat --format='%a %U' /etc/rdvba/secrets.env) $(cat /etc/rdvba/secrets.env)"
refused 'a value with a quote' 'has a character' with 'Test__Secret=marked"secret'
if [[ $said == *marked* ]]; then failed 'nor is a refused value' "$said"; else passed 'nor is a refused value'; fi

# --- production, and the old releases

# the server that was staging becomes production, with a key of its own
echo 'a key' >/etc/rdvba/backup.pub
ssh-keygen -q -t ed25519 -N '' -f "$work/production"
works 'install.sh makes a staging server a production one' bash "$install" production "$work/production.pub"
same 'it is marked as one, and keeps its settings' 'production AllowedHosts=site.example' "$(cat /etc/rdvba/environment /etc/rdvba/site.env | paste -sd' ')"
runs 'it runs what it ran' "$two" "$one"
refused 'the key it had as staging opens nothing' 'Permission denied' asks
mv --force "$work/production" "$work/key"
mv --force "$work/production.pub" "$work/key.pub"
DEPLOY_KEY=$(cat "$work/key")
touch "$work/backup-fails"
: >"$calls"
refused 'production: a backup that fails stops everything' 'the backup failed' sent "$good" "$work/$good.proof" "$right"
hidden "and pg_dump's own words stay on the server"
same 'before any change' '0' "$(grep -c psql "$calls" || true)"
rm "$work/backup-fails"
: >"$calls"
works 'production: a release is deployed' sent "$good" "$work/$good.proof" "$right"
hidden 'with the words of its backup kept on the server'
same 'where the four programs wrote them' '4' "$(grep -c marked-error "$kept")"
same 'after its backup' 'pg_dump by rdvba-deploy psql rdvba_owner by rdvba-deploy' "$(grep -E 'pg_dump|psql' "$calls" | head -n 2 | paste -sd' ')"
same 'which is whole' '1 0' "$(find /var/backups/rdvba -name '*.dump.age' | wc -l) $(find /var/backups/rdvba -name '*.part' | wc -l)"
rm /etc/rdvba/environment
: >"$calls"
works 'a server that says nothing' send "$good"
same 'makes a backup too' '1' "$(grep -c pg_dump "$calls")"
echo staging >/etc/rdvba/environment

for run in 106 107 108; do
    make "$run-1-$commit"
    works "release $run is deployed" send "$run-1-$commit"
done
same 'the last five releases stay' "$three $good 106-1-$commit 107-1-$commit 108-1-$commit" "$(cd /srv/rdvba/releases && echo *)"
works 'the way back' /usr/local/sbin/rdvba-release back
runs 'is the release before' "107-1-$commit" "108-1-$commit"

# --- what the workflow says: never the server's name

receive=/usr/local/lib/rdvba/receive-release
mv "$receive" "$work/receive-release"
printf '#!/bin/bash\necho "marked-error at 127.0.0.1" >&2\nexit 1\n' >"$receive"
chmod 755 "$receive"
refused 'a server that fails before its script begins' 'did not take' send "108-1-$commit"
hidden 'and what it wrote is not shown'
mv "$work/receive-release" "$receive"
DEPLOY_PORT=1
refused 'a server that is not there' 'could not be reached' send "108-1-$commit"
if [[ $said == *127.0.0.1* ]]; then failed 'nor is its address' "$said"; else passed 'nor is its address'; fi
DEPLOY_PORT=2222

DEPLOY_KNOWN_HOSTS="[127.0.0.1]:2222 $(cut -d' ' -f1,2 "$work/other.pub")"
refused "a server with another key" 'is not the one in DEPLOY_KNOWN_HOSTS' send "108-1-$commit"
if [[ $said == *127.0.0.1* ]]; then failed 'the message does not name the server' "$said"; else passed 'the message does not name the server'; fi

[[ $failures -eq 0 ]] || { echo "$failures failed."; exit 1; }
echo 'Everything passed.'
