<#
.SYNOPSIS
Checks the backend: its content is published, its code compiles, its tests pass, and the host serves it.

.DESCRIPTION
Four steps, and the first that fails ends the script:
1. tools/Test-PublishContent.ps1: Publish-Content.ps1 publishes good content, and refuses the rest.
2. `rdc compose` of the site, then of its tests: a syntax error or a name that is not declared is an error.
3. `rdc test` of the tests. A run that finds no test fails.
4. backend/tests/Test-Host.ps1: the host serves the composed site on a local port, its routes answer, and it does not start with a wrong setting.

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

& (Join-Path $PSScriptRoot 'Test-PublishContent.ps1')

foreach ($project in 'site', 'tests')
{
    & $rdc compose (Join-Path $backend $project) --configuration Release
    if ($LASTEXITCODE -ne 0) { throw "backend/$project does not compile." }
}

& $rdc test (Join-Path $backend 'tests') | Tee-Object -Variable report
if ($LASTEXITCODE -ne 0) { throw 'The tests failed.' }
if (-not ($report -match 'Passed: [1-9]')) { throw 'No test ran.' }

& (Join-Path $backend 'tests/Test-Host.ps1') -PlatformRoot $PlatformRoot -Composition $composition
