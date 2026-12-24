# Deployment

[`site.env.example`](site.env.example) names the settings of the host that serves the backend, with no values. A setting is an environment variable of the host's process. Leave out the ones you don't need: the host has a default for each, except the program it serves and `SITE_RELEASE`. Always give `AllowedHosts`: its default is any name.

|Setting|What it is|
|---|---|
|`ASPNETCORE_ENVIRONMENT`|`Production` by default. `Development` serves the OpenAPI document and its page.|
|`ASPNETCORE_URLS`|The addresses the host listens on.|
|`AllowedHosts`|The one host name the server answers to: the site's own, with no scheme or port. A request for another name gets a 400. Without this setting, the server answers to any name.|
|`RDWeb__Composition`|The program: the `.rdcomposition` file that `rdc compose` writes, with its `Symbols` folder beside it when it has one.|
|`RDWeb__Pool__MaxMachines`|The requests that run at the same time, at most. The number of processors by default.|
|`RDWeb__ForwardedHeaders__KnownProxies`|The addresses of the proxies the host believes, besides its own machine.|
|`SITE_RELEASE`|Required. The full path of the release's folder, where [`Publish-Content.ps1`](../tools/Publish-Content.ps1) writes the pages' texts and the site's message, in `content`. The program reads them there at each request. Without this setting, or with a path that isn't full, the host doesn't start, and its error names the setting.|
|`TZ`|The time zone of the host's process, on Linux. Give it `UTC`: the dates of the site's message are in UTC, and RD-VBA's `Now` is the local time.|

The [hosting reference](https://rubberduck-vba.github.io/RDCore.Web/specs/rdweb.7.0.hosting.html) of RDCore.Web describes every setting.

The folder the host is started from doesn't say where the texts are: RD-VBA reads a relative path from the folder the program was built in, when that folder exists.

> [!IMPORTANT]
> A file with values never goes in the repository. Git ignores `*.env` files here, and a secret that reaches a commit is replaced, not only deleted.
