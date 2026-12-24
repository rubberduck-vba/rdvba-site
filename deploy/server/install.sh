#!/bin/bash
# Installs, or updates, what a deployment needs on the server. Run it as root, from a copy of this folder:
#
#     install.sh staging|production <the deployment key's .pub file>
#
# It restarts nothing: the last lines say what is left to do. deploy/README.md says what each file is.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 022

fail() {
    echo "install: $1" >&2
    exit 1
}

[[ $# -eq 2 && ($1 == staging || $1 == production) ]] || fail 'usage: install.sh staging|production <key.pub>'
[[ $EUID -eq 0 ]] || fail 'run it with sudo.'
environment=$1
key=$(tr -d '\r' <"$2")
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

# --- everything is checked first

[[ $key =~ ^ssh-ed25519\ ([A-Za-z0-9+/=]+)(\ [^$'\n']*)?$ ]] || fail 'the key is not the one line of an ssh-ed25519 .pub file.'
key="ssh-ed25519 ${BASH_REMATCH[1]}"
ssh-keygen -l -f - <<<"$key" >/dev/null || fail 'the key is damaged.'

for user in rdvba-deploy rdvba-web rdvba-blog; do
    id "$user" >/dev/null 2>&1 || fail "the user $user is missing."
done
for folder in /srv/rdvba/releases /etc/rdvba /var/lib/rdvba-deploy; do
    [[ -d $folder ]] || fail "the folder $folder is missing."
done
for program in age curl gh pg_dump psql; do
    command -v "$program" >/dev/null || fail "$program is not installed."
done
[[ $environment == staging || -s /etc/rdvba/backup.pub ]] || fail '/etc/rdvba/backup.pub, the key that backups are encrypted for, is missing.'
visudo --check --quiet --file=sudoers || fail 'the sudoers file is refused.'
# if AllowUsers named nobody yet, naming rdvba-deploy would shut everyone else out.
sshd -T | grep -i '^allowusers ' | grep -qivw 'rdvba-deploy' || fail 'sshd has no AllowUsers with your own user in it yet, so this would lock you out.'

# --- the files

install -D --mode=755 receive-release.sh /usr/local/lib/rdvba/receive-release
install -D --mode=755 rdvba-release.sh /usr/local/sbin/rdvba-release
install -D --mode=755 refresh-blog.sh /usr/local/lib/rdvba/refresh-blog
install --mode=644 rdvba-site.service /etc/systemd/system/rdvba-site.service
install --mode=644 rdvba-blog.service rdvba-blog.timer /etc/systemd/system/
install --mode=440 sudoers /etc/sudoers.d/rdvba-deploy
echo "$environment" >/etc/rdvba/environment
echo "restrict,command=\"/usr/local/lib/rdvba/receive-release\" $key deploy" >/etc/rdvba/deploy.keys
[[ -e /etc/rdvba/site.env ]] || install --mode=600 /dev/null /etc/rdvba/site.env

install -D --mode=644 sshd.conf /etc/ssh/sshd_config.d/10-rdvba-deploy.conf
if ! sshd -t; then
    rm -f /etc/ssh/sshd_config.d/10-rdvba-deploy.conf
    fail 'sshd refuses its new file, so it was removed.'
fi

systemctl daemon-reload
systemctl enable rdvba-site.service rdvba-blog.timer

echo "Installed for $environment. Left to do:"
echo '  - AllowedHosts in /etc/rdvba/site.env'
echo '  - sudo systemctl restart ssh.service, with a second session open'
echo '  - sudo systemctl start rdvba-blog.timer, which reads the blog each hour'
