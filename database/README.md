# Database

The site's PostgreSQL database: its changes, as numbered SQL files, the script that applies them, and the server's setup. PostgreSQL 18 is the version the tests run on.

|Path|What it is|
|---|---|
|`0001-create-schemas.sql` and the files after it|The changes.|
|`apply-database.sh`|Applies the changes that the database doesn't have yet.|
|`scripts/`|Templates that add or correct a row by hand.|
|`server/`|What a new server needs once: the database, its users and PostgreSQL's settings.|
|`tests/`|The tests that continuous integration runs on a new server.|

## Changes

- One file per change, in PostgreSQL's SQL. Its name is its number, in four digits, then what it does: `0002-create-news.sql`.
- The files run once each, in the order of their numbers. No number is skipped.
- A file that is merged is never edited, not even a comment: `apply-database.sh` compares its checksum and refuses it. The next change is the next number.
- A change never breaks the version of the site before it.
- Names carry their schema: `site.news`.
- A change has no psql command, and doesn't begin or end a transaction: the script puts each one in its own.
- No file holds data about a person, a password or a server's address.

`./database/apply-database.sh` takes a lock, checks every file, then applies the new ones. The table `site.schema_change` has a line for each: its number, name, SHA-256 and time. The first error undoes the change it is in and ends the script. The changes before it stay, and the next run continues from there.

One mistake can't be undone: a change that ends its own transaction. The script refuses the usual ways before it runs anything. It can't refuse a line that is only `END;`, because a PL/pgSQL function has one too, so it compares the transaction's number before and after each file. When the number differs, the script stops with a message that names the file. The database can then hold all of that change or a part of it, with no line in `site.schema_change`, and no later change is applied. If a line after the `END;` fails first, the script stops at that error, and shows it instead. In both cases, remove what it left, correct the file, then run the script again.

## Users

|User|Used by|Rights|
|---|---|---|
|`rdvba_owner`|The deployment|Owns the database, and the schemas `site` and `pub`|
|`rdvba_site`|Nothing yet|Can read `pub`. In `site`, only what a change grants|
|`rdvba_open`|The backend, for public routes|Can read `pub`|
|`rdvba_blog`|[The hourly job that reads the blog's posts](../deploy/README.md#the-blogs-posts)|In `site`, only what a change grants|

`site` holds the tables, and `pub` the views that visitors' answers are read from. A view made in `pub` can be read by `rdvba_site` and `rdvba_open` at once. A table or a function of `site` can be used by its owner only, until its change grants a right.

**A change that grants a right adds its line to [`tests/rights.txt`](tests/rights.txt).** The test compares that file with every right the three users have.

## Adding a version of a file

Add the file's category first, when it isn't there yet: fill a copy of `scripts/category.sql` outside the repository, and run it on the server as `rdvba-deploy`. It adds or corrects one category, then lists them all with their numbers of published downloads; visitors are not shown a category that has none.

```bash
psql -X -U rdvba_owner -d rdvba -f - < category.sql
```

`scripts/download.sql` adds one version of a file to the downloads, or corrects it. Fill a copy outside the repository, then run it on the server as `rdvba-deploy`:

```bash
psql -X -U rdvba_owner -d rdvba -f - < download.sql
```

It prints `added` or `corrected`, then every version of that file: its date, whether it is published, and whether it is the newest published one (`is_the_link`). The same copy run twice gives the same row. An error, such as an unknown category, a title missing in one language or an address elsewhere than on GitHub and the site, leaves the database as it was.

## The message and the switches

The message that every page shows, and the switches, are rows. `scripts/message.sql` adds or corrects one message, and `scripts/switch.sql` changes one switch and its texts: what is left empty stays as it is. Fill a copy outside the repository, then run it as above:

```bash
psql -X -U rdvba_owner -d rdvba -f - < message.sql
```

- A message shows while it is set to show, from its start and until its end, by the database's clock. When two show, visitors get the one that started last, or the first by key when both started at the same time. A time with no offset is in UTC.
- `kind` is `info`, `success`, `warning` or `danger`. To withdraw a message, run its own copy again with `shown` set to `no`.
- A browser remembers a closed message by its key, so a new message has a new key.
- To turn a switch on or off, give `switch.sql` its key, and `yes` or `no` as `on`.
- A new switch's row comes with the change that brings the code which asks for its key, and the script adds none. A key with no row is off.

Each script prints what visitors now get. The same copy run twice gives the same row, and an error leaves the database as it was.

## Setting up a server

There is no password: PostgreSQL listens on the machine's own socket only, and recognizes the system's users.

1. Make the system users `rdvba-deploy`, `rdvba-web` and `rdvba-blog`.
2. In the folder of PostgreSQL's configuration, replace `pg_hba.conf` and `pg_ident.conf` with those of `server/`, and copy `server/rdvba.conf` to `conf.d`. Restart PostgreSQL.
3. As the system user `postgres`, run `psql -X -f database/server/setup.sql`. Running it again puts the same settings back.
4. As `rdvba-deploy`, run `./database/apply-database.sh`.

## Tests

Continuous integration starts PostgreSQL in a container. `tests/set-up-server.sh` does steps 1 and 2 in it. `tests/test-database.sh` does steps 3 and 4, then tries what each user can and can't do. It also runs the [blog's job](../deploy/README.md#the-blogs-posts) on feeds that it makes, with a `curl` of its own, so no test asks the blog. `tests/test-routes.sh` then runs the release of the site in the same container, adds invented files, posts and messages, and compares the answers of the routes that read them, field by field, with what [`api.ts`](../frontend/src/api.ts) expects. It also changes the switches, and compares their answer with the rows that the changes add. It all runs in GitHub Actions only.
