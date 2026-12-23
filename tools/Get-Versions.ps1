<#
.SYNOPSIS
Gives the versions the site declares, one property for each constant of backend/site/Versions.bas.
#>
$ErrorActionPreference = 'Stop'

$versions = [ordered]@{}
foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot '../backend/site/Versions.bas'))
{
    if ($line -match '^Public Const (\w+) As String = "([^"]+)"\s*$') { $versions[$Matches[1]] = $Matches[2] }
}

foreach ($name in 'SiteVersion', 'PlatformVersion', 'WebVersion', 'UnitTestingVersion')
{
    if (-not $versions.Contains($name)) { throw "backend/site/Versions.bas declares no $name." }
}

[pscustomobject] $versions
