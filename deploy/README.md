# Deployment

A merge to `main` whose checks are green reaches the staging server by itself, when there is one. Production takes the same archive when someone starts it and its reviewer approves.

|Path|What it is|
|---|---|
|[`deploy.yml`](../.github/workflows/deploy.yml)|The workflow that deploys.|
|`check-secrets.sh`, `check-drafts.sh`, `send-release.sh`|Its steps: is there a server, does the release have a draft, and sending it.|
|`appsettings.json`|The settings of the host that are the same on every server. Each release has it at its root.|
|`server/`|What a server needs once: `install.sh` installs the service, the deployment's two scripts, what its key can do, and the [job that reads the blog](#the-blogs-posts).|
|`site.env.example`|The settings of the host, by name.|
|`tests/`|The tests that continuous integration runs, in a container and on a machine that are thrown away.|

## From a merge to the site

1. **Build and Test** checks everything, then [`Publish-Release.ps1`](../tools/Publish-Release.ps1) puts the host and its settings, the composed backend, the pages' texts, the database's changes and the front end in one archive. Its name is the run, the attempt and the commit: `51496946255-1-c24fea8f0a1b`.
2. **Deploy** follows a green run on `main`. It signs a [proof](https://docs.github.com/en/actions/concepts/security/artifact-attestations) that the archive comes from there, and sends both to staging. When staging has no server, the release is offered to production all the same, and the run's summary says that it wasn't tried.
3. **For production,** start Deploy by hand on `main` with the number of the run that offered the release, which is in the address of that run's page. It builds nothing, and takes only a release that such a run offered, for 90 days. If staging had a server at that time, staging ran the release. The summary of production's run says whether it did. Production refuses one that has a page marked as a draft: approve the text, remove the mark, and let that be offered in its turn.

The server then, in this order:

1. refuses a release older than the one it runs, an archive with another checksum, and one with no proof;
2. unpacks it in a folder of its own, in `/srv/rdvba/releases`;
3. makes an encrypted backup of the database, unless it is marked as staging;
4. applies the database's changes;
5. checks that the site's user can only read what is public;
6. points `/srv/rdvba/current` at the release, restarts the service, and asks `GET /api/health` on the machine itself;
7. puts the previous release back when there is no answer, and the workflow fails.

The last five releases stay. A failure before step 6 leaves the site as it was. The changes of the database stay even when a release is put back, since a change never breaks the version before it.

**What the server's programs write stays there:** the workflow's log is public, and an error can name the server. Only the scripts' own sentences leave it. The rest of the last deployment is in `/var/lib/rdvba-deploy`: `errors.log`, of 1 MB at most, and `database.log` for the database's changes.

**To go back to the previous release,** on the server: `sudo rdvba-release back`.

## Secrets

Each of the two environments of the repository, `staging` and `production`, has its own four. Without them nothing is deployed there: the workflow says so, and doesn't fail. As soon as `staging` has its four, a release that fails there is no longer offered to production.

|Secret|What it is|
|---|---|
|`DEPLOY_HOST`|The server's name or address.|
|`DEPLOY_PORT`|The port of its SSH.|
|`DEPLOY_KEY`|The private key that signs in as `rdvba-deploy`. Its public half is on the server.|
|`DEPLOY_KNOWN_HOSTS`|The line of the server's own key, as a `known_hosts` file has it, with the same name and port as above. A server with another key is refused.|

Both environments accept the `main` branch only, and `production` has a required reviewer.

**The key opens no command line.** Whoever has it can only ask for a deployment, and the server checks the proof itself, so it takes nothing but a release that this workflow signed on `main`. The proof doesn't say that production's reviewer approved: whoever has production's key can deploy there any release that the workflow signed.

**A secret of the site itself** goes the same way, on SSH's input, to `/etc/rdvba/secrets.env`, which only root can read. There is none yet. To add one, put its name in `names` in [`rdvba-release.sh`](server/rdvba-release.sh) and in `settings` in [`send-release.sh`](send-release.sh), and its value in the workflow's `Deploy` steps, from the environment's secret. Run `install.sh` on the servers again too: until then, they refuse the new name and the deployment fails. A value has letters, digits and `+/=_.~:@-` only.

## Setting up a server

The system users and the database come first: see [the database's README](../database/README.md#setting-up-a-server). `rdvba-deploy` needs a login shell, such as `/bin/bash`: sshd runs its command through it. The server needs the ASP.NET Core 11 runtime, Caddy, PostgreSQL's client, `age`, `curl` and the GitHub CLI, which checks the proof and needs no account. The blog's job reads XML in the database, so PostgreSQL has to be built with XML support, as the packages of Debian and Ubuntu are. With a `curl` older than 8.4, the job's size limit doesn't stop a transfer of unknown length; the job still refuses the file afterwards.

`install.sh` also expects these, and makes none of them:

|What|Details|
|---|---|
|`/srv/rdvba/releases`|Owned by `rdvba-deploy`.|
|`/etc/rdvba`|Owned by root.|
|`/var/lib/rdvba-deploy`|Owned by `rdvba-deploy`.|
|`/var/backups/rdvba`, in production|Owned by `rdvba-deploy`, mode 750.|
|`/etc/rdvba/backup.pub`, in production|The `age` public key that backups are encrypted for. Its private half stays off the server.|
|`AllowUsers` in sshd's settings|It names your own user already, so that adding `rdvba-deploy` doesn't lock you out.|

1. Make a key for this server only: `ssh-keygen -t ed25519`, with no passphrase.
2. Copy this folder and the key's `.pub` file to the server, and run `sudo bash deploy/server/install.sh staging <key.pub>`, or `production`. Running it again updates the files. A deployment never does, so run it after each change of `server/`.
3. Give `AllowedHosts` its value in `/etc/rdvba/site.env`, restart SSH, and start the timer of the [blog's job](#the-blogs-posts) with `sudo systemctl start rdvba-blog.timer`.
4. Copy [`server/Caddyfile`](server/Caddyfile) to `/etc/caddy/Caddyfile` on the server, replace each `SITE_NAME` in that copy, and run `sudo systemctl restart caddy`. The first time, a reload fails: it looks for Caddy at the address that this file sets, and Caddy isn't there yet. `install.sh` doesn't copy this file: do this step again after each change of it. Its second block sends `www.SITE_NAME` to `SITE_NAME`: in production, give the `www` name a DNS record too, or Caddy can't get its certificate. On staging, which has no `www` name, remove that block. In production, remove the `X-Robots-Tag` line instead: it tells search engines to leave the site out.
5. In the repository's settings, protect `main` first: require a pull request and green checks for each change, and block forced pushes. This matters because the server accepts any release that the workflow signs on `main`. Then limit the environment to the `main` branch, and give `production` its required reviewer. Add the four secrets last.

## Going live

One server can be staging first, under the name that its provider gave it, and then become production. As staging, it takes drafts, and each merge reaches it by itself. Its certificate puts that name in public logs, so nothing private may be on the server.

**Before the day:**

1. Approve the texts that are still drafts, remove their `<!-- draft -->` marks, and merge that. Production refuses a release with a draft.
2. Add the site's own [downloads](../database/README.md#adding-a-version-of-a-file), and withdraw the ones that were only a trial: run each one's own `download.sql` copy again with `published` set to `no`.
3. Prepare the two things that only production has: the folder and the key of the backups, [above](#setting-up-a-server).
4. In the DNS, look at the records of the site's name and of its `www` name. Write down each value and its lifetime (TTL): they are the way back. Then lower the lifetime to 5 minutes at least a day before the move, and earlier still when the old lifetime is longer than a day. Mail has records of its own: leave them. If the `MX` record points to the site's own name, give the mail server another name first, or mail stops when the site moves.
5. Check that the old site can take the visitors back: `https://` works on both names, its certificate is good for some weeks more, and the site's name isn't redirected to `www`. A browser that has visited the new site keeps using `https` for a day, and may remember that `www` leads to the site's name.

**Make the server production:**

6. In the repository's settings, delete the four secrets from the `staging` environment, and wait for a running deployment to end. If they stayed, each merge would still reach the server with no approval.
7. Make a new key, as in step 1 above, copy its `.pub` file and this folder to the server, and run `sudo bash deploy/server/install.sh production <new key.pub>`. The server keeps its settings, its releases and the one it runs. The key of staging opens nothing any more.
8. Check that the `production` environment has its reviewer and takes only `main`, then add its four secrets, with the new key.
9. Start Deploy by hand, with the number of the run that offered the newest release. It makes the first backup, and refuses a draft. Then read the site once more, under the name it still has.

**Change the name:**

10. On the server, prepare the files, and reload nothing yet. In `/etc/rdvba/site.env`, `AllowedHosts` becomes the site's name. In `/etc/caddy/Caddyfile`, the site's name replaces the provider's, the block of the `www` name comes back from [`server/Caddyfile`](server/Caddyfile), and the `X-Robots-Tag` line goes. Check that file with `sudo caddy validate --config /etc/caddy/Caddyfile`.
11. In the DNS, give both names the server's address. If they have an `AAAA` record, give it the server's IPv6 address or delete it. If there is a `CAA` record, it must allow Let's Encrypt.
12. Ask a public resolver, for example with `dig +short <name> @1.1.1.1`, until both names give the new address. Then, at once: `sudo systemctl restart rdvba-site && sudo systemctl reload caddy`. Caddy can get the certificates only now, and visitors who already have the new address see an error until it does. If Caddy tries too many times before then, Let's Encrypt refuses it for a while.

**Check:**

- `curl -I https://<name>/` answers 200, with no `X-Robots-Tag`;
- `http://` and the `www` name lead to `https://<name>/`;
- a page in each language, the news, and one download work, from a phone that is not on your network;
- the provider's name no longer shows the site. It has no block in Caddy's file any more, on purpose: nobody was given that address, and a second one would only compete with the site's. It still works for SSH.

**To go back,** put the old values back in the DNS. Visitors are on the old site again within about 5 minutes, so leave it running for a few weeks. The server can stay as it is meanwhile. When all has gone well for some days, give the records their old lifetime again.

## The blog's posts

The news page shows the recent posts of <https://rubberduckvba.blog>. The site's program asks the blog nothing: `rdvba-blog.timer` runs [`refresh-blog.sh`](server/refresh-blog.sh) each hour, as `rdvba-blog`, which reads the blog's feed and writes the table that the site reads.

- It asks `https://rubberduckvba.blog/feed/` only. It follows no redirect, and takes 60 seconds and 5 MiB at most.
- The table then holds the posts of the feed. A post is left out when its address is not an `https` address of the blog or is longer than 2000 characters, its title is empty or longer than 300 characters, or its date can't be read. Of two posts with one address, the first is kept.
- A feed that can't be reached, answers anything but 200, is too large, is broken, has a document type or has no post that can be kept changes nothing.

Its log is `sudo journalctl -u rdvba-blog`, and `sudo systemctl start rdvba-blog.service` runs it at once. It fails until a deployment has made the table.

## Settings

[`appsettings.json`](appsettings.json) holds settings of the host that are the same on every server. The host reads that file in the folder it starts in, which on a server is the release's, so code and settings go forward and back together. It has:

- `RDWeb:Pool:RequestTimeout`: a request gets 10 seconds, from its arrival to its answer;
- `RDWeb:StaticFiles`, `RDWeb:ResponseHeaders` and `RDWeb:Data`: the pages, the headers of the answers and the database. The front end's preview sends the same headers.

An environment variable wins over the file, so a name in `/etc/rdvba/site.env`, such as `RDWeb__Pool__RequestTimeout`, replaces the file's value on that server.

[`site.env.example`](site.env.example) names, with no values, the environment variables of the host's process that a server may set. Leave out the ones you don't need: the host has a default for each, or `appsettings.json` gives it, except the program the host serves and `SITE_RELEASE`. Always give `AllowedHosts`: its default is any name.

On a server, [`rdvba-site.service`](server/rdvba-site.service) gives `ASPNETCORE_URLS`, `RDWeb__Composition`, `SITE_RELEASE` and `TZ`, and `/etc/rdvba/site.env` gives the server's own, such as `AllowedHosts`. A name in that file wins over the service's, even with no value.

|Setting|What it is|
|---|---|
|`ASPNETCORE_ENVIRONMENT`|`Production` by default. `Development` serves the OpenAPI document and its page.|
|`ASPNETCORE_URLS`|The addresses the host listens on.|
|`AllowedHosts`|The one host name the server answers to: the site's own, with no scheme or port. A request for another name gets a 400. Without this setting, the server answers to any name.|
|`RDWeb__Composition`|The program: the `.rdcomposition` file that `rdc compose` writes, with its `Symbols` folder beside it when it has one.|
|`RDWeb__Pool__MaxMachines`|The requests that run at the same time, at most. The number of processors by default.|
|`RDWeb__ForwardedHeaders__KnownProxies`|The addresses of the proxies the host believes, besides its own machine.|
|`RDWeb__Data__open__Provider`, `RDWeb__Data__open__ConnectionString`|Required. The database `open`, which the public routes read as `rdvba_open`: `PostgreSQL`, and how to reach it. `appsettings.json` gives them on a server. Without them, the host doesn't start, and its error names the setting. It starts when the database doesn't answer: only the routes that read it are then errors.|
|`SITE_RELEASE`|Required. The full path of the release's folder, where [`Publish-Content.ps1`](../tools/Publish-Content.ps1) writes the pages' texts, in `content`. The program reads them there at each request. Without this setting, or with a path that isn't full, the host doesn't start, and its error names the setting.|
|`TZ`|The time zone of the host's process, on Linux. Give it `UTC`: RD-VBA's `Now` is the local time.|

The [hosting reference](https://rubberduck-vba.github.io/RDCore.Web/specs/rdweb.7.0.hosting.html) of RDCore.Web describes every setting.

The folder the host is started from doesn't say where the texts are: RD-VBA reads a relative path from the folder the program was built in, when that folder exists.

> [!IMPORTANT]
> `appsettings.json` has no secret and no server's address. A file with either never goes in the repository. Git ignores `*.env` files here, and a secret that reaches a commit is replaced, not only deleted.
