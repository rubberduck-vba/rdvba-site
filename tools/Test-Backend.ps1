<#
.SYNOPSIS
Checks the backend: its code compiles, its tests pass, and the host serves it.

.DESCRIPTION
Three steps, and the first that fails ends the script:
1. `rdc compose` of the site, then of its tests: a syntax error or a name that is not declared is an error.
2. `rdc test` of the tests. A run that finds no test fails.
3. backend/tests/Test-Host.ps1: the host serves the composed site on a local port, and its routes answer.

.PARAMETER PlatformRoot
The folder of the platform, which tools/Get-Platform.ps1 writes: .platform/rdcore, at the repository's root, unless given.

.EXAMPLE
./tools/Test-Backend.ps1
#>
param([string] $PlatformRoot = (Join-Path $PSScriptRoot '../.platform/rdcore'))

$ErrorActionPreference = 'Stop'
$backend = (Resolve-Path (Join-Path $PSScriptRoot '../backend')).Path
$rdc = Join-Path (Resolve-Path -LiteralPath $PlatformRoot).Path ($IsWindows ? 'rdc.exe' : 'rdc')
$composition = Join-Path $backend 'site/bin/Release/Site.rdcomposition'

foreach ($project in 'site', 'tests')
{
    & $rdc compose (Join-Path $backend $project) --configuration Release
    if ($LASTEXITCODE -ne 0) { throw "backend/$project does not compile." }
}

& $rdc test (Join-Path $backend 'tests') | Tee-Object -Variable report
if ($LASTEXITCODE -ne 0) { throw 'The tests failed.' }
if (-not ($report -match 'Passed: [1-9]')) { throw 'No test ran.' }

& (Join-Path $backend 'tests/Test-Host.ps1') -PlatformRoot $PlatformRoot -Composition $composition
