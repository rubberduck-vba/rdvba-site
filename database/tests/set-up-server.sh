#!/usr/bin/env bash
# Sets up the PostgreSQL server of a container as the README says, for test-database.sh to run in it.
# usage: set-up-server.sh <container>
set -euo pipefail

server=$1
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

docker cp "$here" "$server:/srv/database"
# the blog's job is a file of the server's setup, which test-database.sh runs as the server does.
docker cp "$here/../deploy/server/refresh-blog.sh" "$server:/srv/refresh-blog.sh"
docker exec -i "$server" bash -euo pipefail <<'SETUP'
for user in rdvba-deploy rdvba-web rdvba-blog rdvba-test; do
    useradd --system --no-create-home "$user"
done

cd /srv/database/server
cp pg_hba.conf "$PGDATA/pg_hba.conf"

# rdvba_site has no line of its own yet. Only the test's user can be it.
{
    cat pg_ident.conf
    echo 'rdvba rdvba-test rdvba_site'
} >"$PGDATA/pg_ident.conf"

# the image's configuration has no conf.d folder, and its log goes to the container's output, which the test can't read.
mkdir "$PGDATA/conf.d"
cp rdvba.conf "$PGDATA/conf.d/rdvba.conf"
install -d -o postgres -g postgres /var/log/postgresql
cat >>"$PGDATA/postgresql.conf" <<'CONF'
include_dir = 'conf.d'
logging_collector = on
log_directory = '/var/log/postgresql'
log_filename = 'rdvba.log'
log_rotation_age = 0
CONF
SETUP

docker restart "$server" >/dev/null
for _ in {1..60}; do
    if docker exec --user postgres "$server" pg_isready --quiet; then exit 0; fi
    sleep 1
done
docker logs --tail 40 "$server" >&2
echo 'set-up-server: the server did not start again within 60 seconds.' >&2
exit 1
