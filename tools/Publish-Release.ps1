<#
.SYNOPSIS
Makes the release that a deployment takes to a server: one archive with the host and its settings, the composed backend, the pages' texts, the database's
changes and, when it is built, the front end.

.DESCRIPTION
It compiles nothing: it takes what tools/Get-Platform.ps1 and tools/Test-Backend.ps1 left, so what is deployed is what was tested. The archive holds:

RELEASE           the release's name
appsettings.json  the host's settings, from deploy/appsettings.json. The service starts in the release's folder, where the host reads them
host/             RDWeb's host, with its libraries
site/             Site.rdcomposition, and its Symbols folder when it has one
content/          the pages' texts and the site's message, which tools/Publish-Content.ps1 writes
database/         the changes, and apply-database.sh
wwwroot/          the front end's pages, from frontend/dist. Left out when that folder isn't there

It runs on Linux, as the server does.

.PARAMETER Name
The release's name: the number of the run that builds it, the run's attempt, and the first 12 digits of the commit.

.PARAMETER Destination
The archive to write.

.PARAMETER PlatformRoot
The folder of the platform, which tools/Get-Platform.ps1 writes: .platform/rdcore, at the repository's root, unless given.

.EXAMPLE
./tools/Publish-Release.ps1 -Name 51496946255-1-c24fea8f0a1b -Destination ../release.tar.gz
#>
param(
    [Parameter(Mandatory)] [string] $Name,
    [Parameter(Mandatory)] [string] $Destination,
    [string] $PlatformRoot = (Join-Path $PSScriptRoot '../.platform/rdcore')
)

$ErrorActionPreference = 'Stop'
if (-not $IsLinux) { throw 'A release is made on Linux: it has the host for the system it is made on.' }
if ($Name -cnotmatch '^[1-9][0-9]{0,17}-[1-9][0-9]{0,3}-[0-9a-f]{12}\z') { throw "'$Name' is not the name of a release." }

$repository = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$composed = Join-Path $repository 'backend/site/bin/Release'
$pages = Join-Path $repository 'frontend/dist'
$folder = Join-Path ([IO.Path]::GetTempPath()) "rdvba-release-$([Guid]::NewGuid().ToString('N'))"

try
{
    $null = New-Item -ItemType Directory $folder, "$folder/site", "$folder/database"
    Set-Content -LiteralPath "$folder/RELEASE" $Name
    Copy-Item -LiteralPath (Join-Path $repository 'deploy/appsettings.json') $folder

    Copy-Item -LiteralPath (Join-Path $PlatformRoot 'Extensions/RDCore.Web') "$folder/host" -Recurse
    Copy-Item -LiteralPath (Join-Path $composed 'Site.rdcomposition') "$folder/site"
    if (Test-Path -LiteralPath (Join-Path $composed 'Symbols')) { Copy-Item -LiteralPath (Join-Path $composed 'Symbols') "$folder/site" -Recurse }
    & (Join-Path $PSScriptRoot 'Publish-Content.ps1') -Destination $folder
    Copy-Item (Join-Path $repository 'database/*.sql'), (Join-Path $repository 'database/apply-database.sh') "$folder/database"

    if (Test-Path -LiteralPath $pages)
    {
        if (-not (Test-Path -LiteralPath (Join-Path $pages 'index.html'))) { throw 'frontend/dist has no index.html: its build did not end.' }
        Copy-Item -LiteralPath $pages "$folder/wwwroot" -Recurse
    }
    else { Write-Host 'There is no frontend/dist, so the release has no pages.' }

    # the server runs it as another user than the one that owns it.
    & chmod -R 'u=rwX,go=rX' $folder
    & tar --create --gzip --file $Destination --directory $folder --owner=0 --group=0 --numeric-owner .
    if ($LASTEXITCODE -ne 0) { throw "tar ended with exit code $LASTEXITCODE." }
}
finally
{
    if (Test-Path -LiteralPath $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
}

Write-Host "$Destination is the release $Name, of $([Math]::Round((Get-Item -LiteralPath $Destination).Length / 1MB)) MB."
