<#
.SYNOPSIS
Gives the names of the pages the site serves, from the Names constant of backend/site/Pages.bas.
#>
$ErrorActionPreference = 'Stop'

foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot '../backend/site/Pages.bas'))
{
    if ($line -cmatch '^Public Const Names As String = "([a-z0-9-]+(?: [a-z0-9-]+)*)"\s*$') { return $Matches[1] -split ' ' }
}

throw 'backend/site/Pages.bas declares no Names.'
