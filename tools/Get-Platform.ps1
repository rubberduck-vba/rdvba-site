<#
.SYNOPSIS
Gets the RDCore platform the site is built, tested and run with: rdc, and the RDCore.Web and RDCore.UnitTesting extensions.

.DESCRIPTION
The versions are the ones backend/site/Versions.bas declares, and tools/checksums.json says what each one is: the SHA-256 of the platform's release archive,
and the commit of each extension's release tag. The script stops at anything else, so a release or a tag that was replaced is never used.

The extensions' releases attach no build, so each one is built from its source at its tag, with its own PublishExtension.ps1, which needs Git and the
.NET 11 SDK. Each one is built on the platform's own version of RDCore.SDK, as the platform loads no extension
built on another major or minor version of it. RDCore.Web is built on the platform's own version of the runtime too, so that the host runs the program on
the version that composed it.

It runs on Linux and Windows, x64.

.PARAMETER Destination
The folder to write to: the platform goes in its rdcore folder, which is replaced, and the downloads beside it. .platform, at the repository's root, unless
given.

.EXAMPLE
./tools/Get-Platform.ps1
#>
param([string] $Destination = (Join-Path $PSScriptRoot '../.platform'))

$ErrorActionPreference = 'Stop'
$versions = & (Join-Path $PSScriptRoot 'Get-Versions.ps1')
$checksums = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'checksums.json') -Raw | ConvertFrom-Json

$folder = (New-Item -ItemType Directory -Force $Destination).FullName
$root = Join-Path $folder 'rdcore'

function Invoke-Checked([string] $Program)
{
    & $Program @args
    if ($LASTEXITCODE -ne 0) { throw "$Program $args ended with exit code $LASTEXITCODE." }
}

# the platform: its release archive, downloaded once, and checked each time. A release's archive names no version, so the file kept here does.
$rid = $IsWindows ? 'win-x64' : 'linux-x64'
$archive = "rdcore-$rid$($IsWindows ? '.zip' : '.tar.gz')"
$file = Join-Path $folder "$($versions.PlatformVersion)-$archive"
if (-not (Test-Path -LiteralPath $file))
{
    Invoke-WebRequest "https://github.com/rubberduck-vba/RDCore/releases/download/v$($versions.PlatformVersion)/$archive" -OutFile $file
}
$hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
if ($hash -ne $checksums.RDCore.$rid)
{
    throw "$file is not the archive tools/checksums.json names: its SHA-256 is $hash."
}

if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
$null = New-Item -ItemType Directory $root
if ($IsWindows) { Expand-Archive -LiteralPath $file -DestinationPath $root } else { Invoke-Checked tar -xzf $file -C $root }

# an extension: its source at its release tag, whose commit is checked before anything of it runs.
function Install-Extension([string] $Name, [string] $Version, [hashtable] $Options = @{})
{
    $source = Join-Path $folder $Name
    if (Test-Path -LiteralPath $source) { Remove-Item -LiteralPath $source -Recurse -Force }
    Invoke-Checked git init --quiet $source
    Invoke-Checked git -C $source fetch --quiet --depth 1 "https://github.com/rubberduck-vba/$Name" "refs/tags/v$Version"
    $commit = Invoke-Checked git -C $source rev-parse 'FETCH_HEAD^{commit}'
    if ($commit -ne $checksums.$Name)
    {
        throw "The tag v$Version of $Name is not the commit tools/checksums.json names: it is $commit."
    }
    Invoke-Checked git -C $source checkout --quiet $commit
    & (Join-Path $source 'PublishExtension.ps1') -PlatformRoot $root -SdkVersion $sdk @Options
}

$sdk = (Get-Content -LiteralPath (Join-Path $root 'release.json') -Raw | ConvertFrom-Json).sdk.version
Install-Extension 'RDCore.Web' $versions.WebVersion @{ HostingVersion = $versions.PlatformVersion }
Install-Extension 'RDCore.UnitTesting' $versions.UnitTestingVersion

Write-Host "The platform is in $root."
