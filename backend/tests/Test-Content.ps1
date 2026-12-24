<#
.SYNOPSIS
Asks a running host for the pages' texts, the site's message and its switches, and tries to reach another file through the name of a page.

.DESCRIPTION
The host serves the composed backend. Its environment has SITE_RELEASE, the full path of the folder that tools/Publish-Content.ps1 wrote to, outside the
repository, and TZ=UTC on Linux. The requests that attack go through curl, which sends a path as it is written.

.PARAMETER Address
The address the host listens on, such as http://127.0.0.1:5000.

.PARAMETER Release
The folder that the host's SITE_RELEASE names.

.EXAMPLE
./backend/tests/Test-Content.ps1 -Address http://127.0.0.1:5000 -Release ../release
#>
param(
    [Parameter(Mandatory)] [string] $Address,
    [Parameter(Mandatory)] [string] $Release
)

$ErrorActionPreference = 'Stop'
$published = Join-Path (Resolve-Path -LiteralPath $Release).Path 'content'
$names = @(& (Join-Path $PSScriptRoot '../../tools/Get-PageNames.ps1'))

function Assert-Equal([string] $What, $Expected, $Actual)
{
    if ($Expected -cne $Actual) { throw "${What}: expected '$Expected', got '$Actual'." }
}

function Get-Members($Object) { ($Object.PSObject.Properties.Name | Sort-Object) -join ' ' }

foreach ($name in $names)
{
    foreach ($language in 'en', 'fr')
    {
        $answer = Invoke-RestMethod "$Address/api/content/$name/$language" -TimeoutSec 30
        $file = Get-Content -LiteralPath (Join-Path $published "$language/$name.json") -Raw | ConvertFrom-Json
        Assert-Equal "$name/$language, members" 'content' (Get-Members $answer)
        Assert-Equal "$name/$language, content" $file.content $answer.content
    }
}
Write-Host "The $($names.Count) page(s) are served in both languages."

# the text of the answer: PowerShell makes dates of the texts that look like one.
$raw = (Invoke-WebRequest "$Address/api/admin/sitemessage" -TimeoutSec 30).Content
$message = $raw | ConvertFrom-Json
$file = Get-Content -LiteralPath (Join-Path $published 'message.json') -Raw
$sent = $file | ConvertFrom-Json
Assert-Equal 'sitemessage, members' ((Get-Members $sent), 'show' -split ' ' | Sort-Object | Join-String -Separator ' ') (Get-Members $message)
foreach ($name in 'key', 'messageEN', 'messageFR', 'type', 'icon') { Assert-Equal "sitemessage, $name" $sent.$name $message.$name }
foreach ($name in 'activation', 'expiration')
{
    $date = [regex]::Match($file, "`"$name`":`"([^`"]+)`"").Groups[1].Value
    if (-not $raw.Contains("`"$name`":`"${date}Z`"")) { throw "sitemessage, ${name}: expected ${date}Z, got $raw" }
}
Assert-Equal 'sitemessage, show' ($message.activation -le [DateTime]::UtcNow -and [DateTime]::UtcNow -lt $message.expiration) $message.show
Write-Host 'The site message is served.'

$status = Invoke-RestMethod "$Address/api/admin/sitestatus" -TimeoutSec 30
Assert-Equal 'sitestatus, members' 'items' (Get-Members $status)
foreach ($item in $status.items)
{
    Assert-Equal "sitestatus, members of $($item.key)" (
        'key titleEN titleFR userDescriptionEN userDescriptionEnabledEN userDescriptionEnabledFR userDescriptionFR value' -split ' ' | Sort-Object | Join-String -Separator ' '
    ) (Get-Members $item)
}
Assert-Equal 'sitestatus, values' 'downloads=True signups=False github=False' (($status.items | ForEach-Object { "$($_.key)=$($_.value)" }) -join ' ')
Assert-Equal 'sitestatus, an accent' "T$([char] 0xE9)l$([char] 0xE9)chargements" $status.items[0].titleFR
Write-Host 'The switches are served.'

# none of these is a page: each is a 404 that says nothing of the name it was given.
$page = $names[0]
$long = 'a' * 4000
$attacks = @(
    "no-such-page/en", "$page/de", "$page/fr-CA", "$page/french", "en/$page"      # a page or a language there isn't
    "$($page.ToUpperInvariant())/en", "$page/EN"                                  # the names are exact
    "$page.json/en", "$page%20/en", "%20$page/en", "$page./en"
    'message/en', 'message.json/en'
    '../en', "../$page/en", '../../content/message.json', '%2e%2e/en', '..%2Fmessage/en', '..%2F..%2Fcontent%2Fen%2Fmessage/en'
    '..%5Cmessage/en', "$page/..", "$page/%2e%2e", "$page/..%2Fen", "$page/en%2F..%2Ffr", "$page/en/extra", "en%2F$page/en"
    'C:/en', 'C%3A%5CWindows%5Cwin.ini/en', '%2Fetc%2Fpasswd/en', '%5C%5Cserver%5Cshare/en', "$page/C%3A"
    'CON/en', 'NUL/en', 'COM1/en', 'nul.json/en', "$page/NUL"
    "$long/en", "$page/$long"
    '%3Cb%3Emarker/en', "$page%0A/en", '*/en', '%3F/en'
)
foreach ($attack in $attacks)
{
    $shown = $attack.Substring(0, [Math]::Min(60, $attack.Length))
    $lines = @(curl --silent --show-error --path-as-is --max-time 30 --write-out '\n%{http_code}' "$Address/api/content/$attack")
    if ($LASTEXITCODE -ne 0) { throw "${shown}: curl ended with exit code $LASTEXITCODE." }
    Assert-Equal $shown '404' $lines[-1]
    if (($lines -join "`n") -match 'marker|passwd|win\.ini|<h1>') { throw "${shown}: the answer has the name it was given, or a page." }
}
Write-Host "$($attacks.Count) requests for something else are each a 404."
