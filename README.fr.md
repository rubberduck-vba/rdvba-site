# rdvba-site
<sup>_This document is available in [English](./README.md)_</sup>

![VIVAT CUCUMIS](./assets/vivat-cucumis-stonecore.png)
<h6 align='center'>V I V A T ❤️ C U C U M I S ™</h6>
<p align='center'><small><a href='https://rubberduckvba.ca'>rubberduckvba.ca</a></small></p>
<hr/>

Le site [rubberduckvba.ca](https://rubberduckvba.ca), réécrit en RD-VBA.

Ce projet démontre la plateforme RDCore en production, où elle sert une API ASP.NET Core **entièrement écrite en RD-VBA avec RDCore.Web**. Voir aussi :

 - [RDCore](https://github.com/rubberduck-vba/RDCore): la plateforme du langage RD-VBA (et son [SDK](https://github.com/rubberduck-vba/RDCore.SDK)).
 - [RDCore.Web](https://github.com/rubberduck-vba/RDCore.Web): l'extension de la plateforme RDCore pour ASP.NET Core, qui fournit la librairie RDWeb.
 - [RDCore.VSCode](https://github.com/rubberduck-vba/RDCore.VSCode): une extension pour Visual Studio Code qui fournit un client LSP pour RDCore.

## Ce qui fonctionne

L'interface, en React et TypeScript, écrit chaque page dans un fichier HTML, en français et en anglais. L'accueil, À propos, la FAQ, la feuille de route et Nous joindre ont leurs textes; la confidentialité et les conditions sont des pages provisoires. Les téléchargements et les actualités demandent au backend ce qu'ils affichent. Quand il n'y a pas de réponse, chacune de ces deux pages dit où chercher ailleurs.

Le backend répond à huit routes. Aucune ne demande un utilisateur. La santé, À propos et les textes des pages ne demandent pas de base de données, et les autres routes la lisent.

|Route|Réponse|
|---|---|
|`GET /api/health`|`"up"`|
|`GET /api/about`|La version du site, et celle de la plateforme RDCore qui l'exécute : `{"site":"0.1.0","platform":"0.8.0-alpha"}`|
|`GET /api/content/{page}/{lang}`|Le texte d'une page, en HTML, en `en` ou en `fr` : `{"content":"…"}`. Une page ou une langue que le site n'a pas donne un 404. La seule page pour l'instant est une page provisoire.|
|`GET /api/admin/sitemessage`|Le message qui s'affiche en ce moment, tiré de la [base de données](database/README.md#the-message-and-the-switches) : `{"key":…,"messageEN":…,"messageFR":…,"kind":…}`. Un 204 quand aucun ne s'affiche.|
|`GET /api/admin/sitestatus`|Les interrupteurs du site, tirés de la [base de données](database/README.md#the-message-and-the-switches) : l'état de chacun, et ses textes dans les deux langues.|
|`GET /api/downloads/categories`|Les catégories de fichiers, chacune avec ses versions publiées, tirées de la [base de données](database/README.md). Un 404 quand l'interrupteur des téléchargements est désactivé.|
|`GET /api/downloads/item/{file}`|Envoie le visiteur à la plus récente version publiée d'un fichier. Un fichier que le site n'offre pas donne un 404.|
|`GET /api/blog/latest`|Les dix plus récents articles du blogue, du plus récent au plus ancien, chacun avec son titre, son adresse et son moment, tirés de la [base de données](database/README.md) : `{"items":[…]}`. Sans article, la liste est vide.|

Une route est une procédure d'un module de classe, et ce sont des annotations qui en font une. L'essentiel de [`HealthController`](backend/site/HealthController.cls) :

```vb
'@Controller("api")
Option Explicit

'@HttpGet("health")
'@AllowAnonymous
Public Function Health() As String
    Health = "up"
End Function
```

[`Program.Run`](backend/site/Program.bas) dit de quoi le backend est fait. L'hôte l'exécute une fois, à son démarrage. La procédure vérifie d'abord les paramètres, et l'hôte ne démarre pas si l'un d'eux est mauvais :

```vb
Public Sub Run(ByVal builder As RDWeb.WebApplicationBuilder)
    SiteOptions.Create builder.Configuration
    PublicDatabase.Check builder.Configuration

    AddServices builder.Services
End Sub

' RDWeb appelle Create sur l'instance par défaut de la classe ('@PredeclaredId).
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

Chaque service est une interface et la classe qui la fournit. La fonction `Create` de la classe fait ce qu'un constructeur fait dans ASP.NET Core : ses paramètres nomment les services dont elle a besoin, et RDWeb les lui donne. Un contrôleur qui a besoin de services a aussi sa fonction `Create`. Pour une requête à `sitemessage`, RDWeb crée la base de données, le service des interrupteurs et celui du message, puis [`SiteController`](backend/site/SiteController.cls). Les tests appellent les mêmes fonctions `Create`, et leur donnent des doublures, comme [`FakeMessages`](backend/tests/FakeMessages.cls), à la place de la base de données et des fichiers.

|Dossier|Contenu|
|---|---|
|`frontend`|Les pages du site. Voir son [README](frontend/README.md), en anglais.|
|`backend/site`|Le backend, un projet RD-VBA.|
|`backend/tests`|Ses tests, un projet RD-VBA aussi, et la vérification de l'hôte en marche.|
|`content`, `database`, `deploy`|Les textes des pages, les changements de la base de données et le déploiement. Chacun a un README avec ses règles, en anglais.|
|`tools`|Les scripts qui obtiennent la plateforme, publient les textes des pages, vérifient le backend et font une version à déployer.|

## Compiler à partir des sources

Avec Git, PowerShell 7.4 ou plus récent, et le [SDK .NET 11](https://dotnet.microsoft.com/download/dotnet/11.0), sous Linux ou Windows (x64), à partir de la racine du référentiel :

```powershell
./tools/Get-Platform.ps1
./tools/Test-Backend.ps1
```

Le premier script obtient la plateforme publiée, aux versions que [`Versions.bas`](backend/site/Versions.bas) déclare, dans `.platform`. Le second vérifie la publication des textes des pages, compile le backend, exécute ses tests, et appelle ses routes sur un port local. Ensuite, pour servir le backend vous-même sous Linux (sous Windows, l'hôte est `RDCore.Web.Host.exe`), publiez les textes dans un dossier hors du référentiel, donnez à l'hôte le chemin complet de ce dossier dans `SITE_RELEASE`, dites-lui comment joindre la base de données, et démarrez-le. L'hôte ne démarre pas sans les paramètres de la base de données, mais il démarre quand aucune base de données ne répond : seules les routes qui lisent la base de données donnent alors une erreur.

```powershell
./tools/Publish-Content.ps1 -Destination ../release
$env:SITE_RELEASE = (Resolve-Path ../release).Path
$env:RDWeb__Data__open__Provider = 'PostgreSQL'
$env:RDWeb__Data__open__ConnectionString = 'Host=localhost;Database=rdvba;Username=rdvba_open'
./.platform/rdcore/Extensions/RDCore.Web/RDCore.Web.Host --RDWeb:Composition backend/site/bin/Release/Site.rdcomposition --urls http://localhost:5000
```

L'interface demande Node 22.18 ou plus récent :

```bash
cd frontend
npm ci --ignore-scripts
npm run build
npm test
npm run preview
```

La dernière commande sert les pages sur <http://localhost:4173>.

[CONTRIBUTING.md](CONTRIBUTING.md) dit comment proposer un changement, et [SECURITY.md](SECURITY.md) comment signaler une faille.

> [!IMPORTANT]
> **Licence :** le code de ce référentiel est sous licence publique générale GNU, version 3 ou toute version ultérieure ([LICENSE-GPLv3.md](LICENSE-GPLv3.md)). Les textes des pages du site, le logo et les marques de commerce n'en font pas partie : tous droits réservés. Voir [NOTICE.md](NOTICE.md). Le fichier de licence reproduit le texte officiel, en anglais. Une version française de la licence est disponible sur demande.

<hr/>
<p align='center'><img alt='Logo™ 9562-7303 Québec inc.' src='./assets/vector-ducky.svg' style='width:200px; align:center;' /></p>
<h6 align='center'>V I V A T ❤️ C U C U M I S ™</h6>
<p align='center' style='font-size:8pt;'>
<small>© Copyright <strong>9562-7303 Québec inc.</strong> (2026)<br/><em>Seul, &quot;Rubberduck&quot; est utilisé pour fins de référence au projet open-source legacy <strong>utilisé publiquement ainsi depuis 2015</strong> et sans lien ni affiliation avec tout tiers détenteur d'une marque semblable dans quelque juridiction que ce soit.<br/>&quot;Rubberduck VBA&quot;, &quot;RDCore&quot; et &quot;VIVAT CUCUMIS&quot; sont des marques de commerce revendiquées par 9562-7303 Québec inc. (en attente); Toutes les marques appartiennent à leur détenteur respectif.<br/>RDCore n'est pas un produit de Microsoft et n'est pas affilié à Microsoft, ni directement, ni indirectement.</em><br/></small>
</p>
