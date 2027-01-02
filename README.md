# rdvba-site
<sup>_Ce document est disponible en [français](./README.fr.md)_</sup>

![VIVAT CUCUMIS](./assets/vivat-cucumis-stonecore.png)
<h6 align='center'>V I V A T ❤️ C U C U M I S ™</h6>
<p align='center'><small><a href='https://rubberduckvba.ca'>rubberduckvba.ca</a></small></p>
<hr/>

The [rubberduckvba.ca](https://rubberduckvba.ca) site, rewritten in RD-VBA.

This project demonstrates the RDCore platform running in production; it serves an ASP.NET Core API **entirely written in RD-VBA with RDCore.Web**. See also:

 - [RDCore](https://github.com/rubberduck-vba/RDCore): the RD-VBA language core platform ([SDK](https://github.com/rubberduck-vba/RDCore.SDK)).
 - [RDCore.Web](https://github.com/rubberduck-vba/RDCore.Web): the RDCore ASP.NET Core platform extension; supplies the RDWeb library.
 - [RDCore.VSCode](https://github.com/rubberduck-vba/RDCore.VSCode): a Visual Studio Code extension that supplies an RDCore LSP client.

## What works

The front end, in React and TypeScript, writes each page to an HTML file in French and in English. Home, about, FAQ, roadmap and contact have their texts; privacy and terms are placeholders. Downloads and news ask the backend for what they show. When there is no answer, each of these two pages says where else to look.

The backend answers eight routes. None needs a user. Health, about and the pages' texts need no database, and the other routes read it.

|Route|Answer|
|---|---|
|`GET /api/health`|`"up"`|
|`GET /api/about`|The site's version, and the version of the RDCore platform that runs it: `{"site":"0.1.0","platform":"0.8.0-alpha"}`|
|`GET /api/content/{page}/{lang}`|The text of a page, as HTML, in `en` or `fr`: `{"content":"…"}`. A page or a language the site doesn't have is a 404. The one page there is now is a placeholder.|
|`GET /api/admin/sitemessage`|The message that shows at this moment, from the [database](database/README.md#the-message-and-the-switches): `{"key":…,"messageEN":…,"messageFR":…,"kind":…}`. A 204 when none shows.|
|`GET /api/admin/sitestatus`|The site's switches, from the [database](database/README.md#the-message-and-the-switches): each one's state, and its texts in both languages.|
|`GET /api/downloads/categories`|The categories of files, each with its published versions, from the [database](database/README.md). A 404 while the downloads' switch is off.|
|`GET /api/downloads/item/{file}`|Sends the visitor to the newest published version of a file. A file the site doesn't offer is a 404.|
|`GET /api/blog/latest`|The ten newest posts of the blog, newest first, each with its title, address and time, from the [database](database/README.md): `{"items":[…]}`. With no post, the list is empty.|

A route is a procedure of a class module, and annotations make it one. The essentials of [`HealthController`](backend/site/HealthController.cls):

```vb
'@Controller("api")
Option Explicit

'@HttpGet("health")
'@AllowAnonymous
Public Function Health() As String
    Health = "up"
End Function
```

[`Program.Run`](backend/site/Program.bas) says what the backend is made of. The host runs it once, when it starts. It checks the settings first, and with a wrong one the host doesn't start:

```vb
Public Sub Run(ByVal builder As RDWeb.WebApplicationBuilder)
    SiteOptions.Create builder.Configuration
    PublicDatabase.Check builder.Configuration

    AddServices builder.Services
End Sub

' RDWeb calls Create on the class's default instance ('@PredeclaredId).
Private Sub AddServices(ByVal services As RDWeb.ServiceCollection)
    services.AddScoped "ISiteOptions", "SiteOptions"
    services.AddScoped "IContentStore", "ContentFolder"
    services.AddScoped "IPages", "PublishedPages"
    services.AddScoped "IMessages", "SqlMessages"
    services.AddScoped "ISwitches", "SqlSwitches"
    services.AddScoped "IPublicDatabase", "PublicDatabase"
    services.AddScoped "IDownloads", "SqlDownloads"
    services.AddScoped "IPosts", "SqlPosts"
End Sub
```

Each service is an interface and the class that provides it. The class's `Create` function does what a constructor does in ASP.NET Core: its parameters name the services it needs, and RDWeb gives them. A controller that needs services has a `Create` too. For a request to `sitemessage`, RDWeb makes the database, the switches' service and the message's service, then [`SiteController`](backend/site/SiteController.cls). The tests call the same `Create` functions, and give them fakes, such as [`FakeMessages`](backend/tests/FakeMessages.cls), in place of the database and the files.

|Folder|What it holds|
|---|---|
|`frontend`|The pages of the site. See its [README](frontend/README.md).|
|`backend/site`|The backend, an RD-VBA project.|
|`backend/tests`|Its tests, an RD-VBA project too, and the check of the running host.|
|`content`, `database`, `deploy`|The pages' texts, the database's changes and the deployment. Each has a README with its rules.|
|`tools`|The scripts that get the platform, publish the pages' texts, check the backend and make a release.|

## Building from source

With Git, PowerShell 7.4 or later, and the [.NET 11 SDK](https://dotnet.microsoft.com/download/dotnet/11.0), on Linux or Windows (x64), from the repository root:

```powershell
./tools/Get-Platform.ps1
./tools/Test-Backend.ps1
```

The first script gets the published platform, at the versions [`Versions.bas`](backend/site/Versions.bas) declares, into `.platform`. The second checks how the pages' texts are published, compiles the backend, runs its tests, and calls its routes on a local port. Then, to serve the backend yourself on Linux (on Windows, the host is `RDCore.Web.Host.exe`), publish the texts to a folder outside the repository, give the host that folder's full path in `SITE_RELEASE`, tell it how to reach the database, and start it. The host doesn't start without the database's settings, but it does when no database answers: only the routes that read the database are then errors.

```powershell
./tools/Publish-Content.ps1 -Destination ../release
$env:SITE_RELEASE = (Resolve-Path ../release).Path
$env:RDWeb__Data__open__Provider = 'PostgreSQL'
$env:RDWeb__Data__open__ConnectionString = 'Host=localhost;Database=rdvba;Username=rdvba_open'
./.platform/rdcore/Extensions/RDCore.Web/RDCore.Web.Host --RDWeb:Composition backend/site/bin/Release/Site.rdcomposition --urls http://localhost:5000
```

The front end needs Node 22.18 or later:

```bash
cd frontend
npm ci --ignore-scripts
npm run build
npm test
npm run preview
```

The last command serves the pages on <http://localhost:4173>.

[CONTRIBUTING.md](CONTRIBUTING.md) says how to propose a change, and [SECURITY.md](SECURITY.md) how to report a vulnerability.

> [!IMPORTANT]
> **License:** the code of this repository is licensed under the GNU General Public License, version 3 or any later version ([LICENSE-GPLv3.md](LICENSE-GPLv3.md)). The texts of the site's pages, the logo and the trademarks are not under it: all rights reserved. See [NOTICE.md](NOTICE.md). The license file reproduces the official text, in English. A French version of the license is available on request.

<hr/>
<p align='center'><img alt='Logo™ 9562-7303 Québec inc.' src='./assets/vector-ducky.svg' style='width:200px; align:center;' /></p>
<h6 align='center'>V I V A T ❤️ C U C U M I S ™</h6>
<p align='center' style='font-size:8pt;'>
<small>© Copyright <strong>9562-7303 Québec inc.</strong> (2026)<br/><em>If used alone, &quot;Rubberduck&quot; is used as a reference to the legacy open-source project <strong>the same way it has been used publicly since 2015</strong> and without any links or affiliation with any third-party trademark holders of a similar trademark in any jurisdiction.<br/>&quot;Rubberduck VBA&quot;, &quot;RDCore&quot; and &quot;VIVAT CUCUMIS&quot; are trademarks claimed by 9562-7303 Québec inc. (pending). All trademarks belong to their respective owners.<br/>RDCore is not a Microsoft product and is not affiliated with Microsoft, directly or indirectly.</em></small>
</p>
