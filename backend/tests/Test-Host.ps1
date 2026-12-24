<#
.SYNOPSIS
Publishes the content, starts the RDWeb host with the composed backend on a free local port, and asks its routes.

.DESCRIPTION
The tests of this folder run the controllers' code; this check runs what serves it. It asks GET /api/health and GET /api/about over HTTP, and compares the
versions /api/about gives with the ones the site declares (backend/site/Versions.bas) and with the RDCore runtime the host has loaded.
Test-Content.ps1 then asks the other routes, and a host with a wrong SITE_RELEASE must not start. The host is started as deploy/README.md says: with
SITE_RELEASE, the folder the content is published to, a temporary one here, in UTC, and with the one name it answers to.

.PARAMETER PlatformRoot
The folder of the platform, with the RDCore.Web extension in it: the one tools/Get-Platform.ps1 wrote.

.PARAMETER Composition
The composed backend, which `rdc compose` wrote.

.EXAMPLE
./backend/tests/Test-Host.ps1 -PlatformRoot .platform/rdcore -Composition backend/site/bin/Release/Site.rdcomposition
#>
param(
    [Parameter(Mandatory)] [string] $PlatformRoot,
    [Parameter(Mandatory)] [string] $Composition
)

$ErrorActionPreference = 'Stop'
$versions = & (Join-Path $PSScriptRoot '../../tools/Get-Versions.ps1')

$extension = Join-Path (Resolve-Path -LiteralPath $PlatformRoot).Path 'Extensions/RDCore.Web'
$program = (Resolve-Path -LiteralPath $Composition).Path
$executable = Join-Path $extension ($IsWindows ? 'RDCore.Web.Host.exe' : 'RDCore.Web.Host')

function Assert-Equal([string] $What, $Expected, $Actual)
{
    if ($Expected -cne $Actual) { throw "${What}: expected '$Expected', got '$Actual'." }
    Write-Host "${What}: $Actual"
}

$release = Join-Path ([IO.Path]::GetTempPath()) "rdvba-site-$([Guid]::NewGuid().ToString('N'))"
& (Join-Path $PSScriptRoot '../../tools/Publish-Content.ps1') -Destination $release

# the host, with a value of SITE_RELEASE. Port 0: the system picks a free one, and the host writes the address it listens on.
function Start-SiteHost([string] $Setting, $Log, $Errors)
{
    Start-Process -FilePath $executable -PassThru -RedirectStandardOutput $Log -RedirectStandardError $Errors `
        -WorkingDirectory $release -Environment @{ TZ = 'UTC'; AllowedHosts = '127.0.0.1'; SITE_RELEASE = $Setting } `
        -ArgumentList '--RDWeb:Composition', "`"$program`"", '--urls', 'http://127.0.0.1:0'
}

$log = New-TemporaryFile
$errors = New-TemporaryFile
$refusedLog = New-TemporaryFile
$refusedErrors = New-TemporaryFile
$refused = $null
$server = Start-SiteHost $release $log $errors
try
{
    $address = $null
    $deadline = [DateTime]::UtcNow.AddSeconds(60)
    while (-not $address)
    {
        if ($server.HasExited) { throw "The host ended with exit code $($server.ExitCode) before it listened." }
        if ([DateTime]::UtcNow -gt $deadline) { throw 'The host did not listen within 60 seconds.' }
        Start-Sleep -Milliseconds 200
        $listening = Select-String -LiteralPath $log -Pattern 'Now listening on: (http://127\.0\.0\.1:\d+)' | Select-Object -First 1
        if ($listening) { $address = $listening.Matches[0].Groups[1].Value }
    }

    Assert-Equal 'GET /api/health' 'up' (Invoke-RestMethod "$address/api/health" -TimeoutSec 30)

    $about = Invoke-RestMethod "$address/api/about" -TimeoutSec 30
    # PowerShell reads a member in any case, and a JSON client does not.
    Assert-Equal 'GET /api/about, members' 'site, platform' ($about.PSObject.Properties.Name -join ', ')
    Assert-Equal 'GET /api/about, site' $versions.SiteVersion $about.site
    Assert-Equal 'GET /api/about, platform' $versions.PlatformVersion $about.platform

    # the version of an assembly is the package's, then + and the commit it was built from.
    $runtime = (Get-Item -LiteralPath (Join-Path $extension 'RDCore.Runtime.dll')).VersionInfo.ProductVersion
    Assert-Equal "The host's runtime" $versions.PlatformVersion ($runtime -split '\+')[0]

    $other = Invoke-WebRequest "$address/api/health" -Headers @{ Host = 'other.example' } -SkipHttpErrorCheck -TimeoutSec 30
    Assert-Equal 'GET /api/health, by another host name' 400 $other.StatusCode

    & (Join-Path $PSScriptRoot 'Test-Content.ps1') -Address $address -Release $release

    # a wrong setting stops the host when it starts, before it listens. What it writes names the setting, and doesn't repeat its value.
    $refused = Start-SiteHost 'wrong-value/release' $refusedLog $refusedErrors
    if (-not $refused.WaitForExit(60000)) { throw 'The host still runs, 60 seconds after it was started with a wrong SITE_RELEASE.' }
    $refused.WaitForExit()
    $written = (Get-Content -LiteralPath $refusedLog, $refusedErrors -Raw) -join "`n"
    if ($written -match 'Now listening on') { throw 'The host listened, with a wrong SITE_RELEASE.' }
    if ($written -notmatch 'SITE_RELEASE') { throw 'The host ended with a wrong SITE_RELEASE, and does not name the setting.' }
    if ($written -match 'wrong-value') { throw 'What the host wrote has the value of SITE_RELEASE.' }
    Write-Host 'The host does not start with a wrong SITE_RELEASE.'
}
catch
{
    Get-Content -LiteralPath $log, $errors, $refusedLog, $refusedErrors | Write-Host
    throw
}
finally
{
    foreach ($process in $server, $refused)
    {
        if ($process -and -not $process.HasExited) { $process.Kill($true); $process.WaitForExit() }
    }
    # on Windows, a process the host started can hold its log a moment longer than the host: a file left in the temporary folder is not a failure, and must
    # not hide one.
    Remove-Item -LiteralPath $log, $errors, $refusedLog, $refusedErrors -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $release -Recurse -Force -ErrorAction SilentlyContinue
}
