<#
.SYNOPSIS
Checks the texts of the site's pages and its message, and writes the files the backend reads.

.DESCRIPTION
content/README.md says what a page and the message are, and what the script refuses. It checks everything first: when there is a problem, it names each one
and writes nothing.

It writes <Destination>/content/<language>/<page>.json (version, and content as HTML) and <Destination>/content/message.json, all in ASCII, with a \u escape
for any other character.

.PARAMETER Destination
The folder of the release, which the host's SITE_RELEASE setting names. Without it, the script checks only.

.PARAMETER Source
The folder of the texts: content, at the repository's root, unless given.

.PARAMETER Names
The names of the pages: the ones backend/site/Pages.bas declares, unless given.

.EXAMPLE
./tools/Publish-Content.ps1 -Destination ../release
#>
param(
    [string] $Destination,
    [string] $Source = (Join-Path $PSScriptRoot '../content'),
    [string[]] $Names = (& (Join-Path $PSScriptRoot 'Get-PageNames.ps1'))
)

$ErrorActionPreference = 'Stop'
$repository = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$folder = (Resolve-Path -LiteralPath $Source).Path
$languages = 'en', 'fr'
$problems = [System.Collections.Generic.List[string]]::new()

# what Markdown makes. An attribute that is not named here is refused, and so is any other tag.
$attributesOf = @{
    h1 = @(); h2 = @(); h3 = @(); h4 = @(); h5 = @(); h6 = @(); p = @(); br = @(); hr = @(); em = @(); strong = @(); del = @(); pre = @()
    blockquote = @(); ul = @(); li = @(); table = @(); thead = @(); tbody = @(); tr = @()
    ol = @('start'); code = @('class'); th = @('style'); td = @('style'); a = @('href', 'title'); img = @('src', 'alt', 'title')
}
$tagPattern = '<(/?)([a-zA-Z][a-zA-Z0-9]*)((?:\s+[a-zA-Z-]+="[^"]*")*)\s*/?>'

function Test-Html([string] $Page, [string] $Html)
{
    foreach ($tag in [regex]::Matches($Html, $tagPattern))
    {
        $name = $tag.Groups[2].Value
        if (-not $attributesOf.ContainsKey($name)) { $problems.Add("${Page}: <$name> is not what Markdown makes."); continue }

        foreach ($attribute in [regex]::Matches($tag.Groups[3].Value, '([a-zA-Z-]+)="([^"]*)"'))
        {
            $key = $attribute.Groups[1].Value
            $value = [System.Net.WebUtility]::HtmlDecode($attribute.Groups[2].Value)
            if ($attributesOf[$name] -notcontains $key) { $problems.Add("${Page}: <$name> has the attribute $key.") }
            elseif ($key -eq 'style' -and $value -cnotmatch '^text-align: (left|center|right);\z') { $problems.Add("${Page}: <$name> has a style.") }
            elseif ($key -eq 'href' -and $value -cnotmatch '^(https://[^\s/\\]\S*|mailto:\S+|/(?![/\\])\S*|#\S+)\z')
            {
                $problems.Add("${Page}: the link '$value' is not https, mailto, an address of the site or a heading.")
            }
            elseif ($key -eq 'src' -and -not ($value -cmatch '^/assets/[A-Za-z0-9_-][A-Za-z0-9._-]*\z' -and (Test-Path -LiteralPath (Join-Path $repository $value) -PathType Leaf)))
            {
                $problems.Add("${Page}: the image '$value' is not in the repository's assets folder.")
            }
        }
    }

    # the text itself has &lt; for <, so one that is left opens something else: a comment, or a tag written another way.
    if (($Html -replace $tagPattern, '').Contains('<')) { $problems.Add("${Page}: it has HTML that Markdown does not make.") }
}

# a page's file: its first lines, then its text as HTML. Nothing when the first lines are not as they should be.
function Read-Page([string] $Page, [string] $File)
{
    $text = (Get-Content -LiteralPath $File -Raw -Encoding utf8) -replace "`r`n", "`n"
    if ($text -cnotmatch '(?s)\A---\ntitle:([^\n]*)\nversion:([^\n]*)\nupdated:([^\n]*)\n---\n(.*)\z')
    {
        $problems.Add("${Page}: it does not start with its title, version and updated lines.")
        return
    }

    $title, $version, $updated, $body = $Matches[1].Trim(), $Matches[2].Trim(), $Matches[3].Trim(), $Matches[4]
    if (-not $title) { $problems.Add("${Page}: its title is empty.") }
    if (-not $version) { $problems.Add("${Page}: its version is empty.") }
    $date = [DateTime]::MinValue
    if (-not [DateTime]::TryParseExact($updated, 'yyyy-MM-dd', [cultureinfo]::InvariantCulture, 'None', [ref] $date))
    {
        $problems.Add("${Page}: updated is not a date such as 2026-12-23.")
    }

    if ([string]::IsNullOrWhiteSpace($body)) { $problems.Add("${Page}: its text is empty."); return }

    # the renderer gives each heading an id, which the site's pages do not have.
    $html = (ConvertFrom-Markdown -InputObject $body).Html -replace '<(h[1-6]) id="[^"]*">', '<$1>'
    Test-Html $Page $html
    if ([string]::IsNullOrWhiteSpace(($html -replace $tagPattern, ''))) { $problems.Add("${Page}: its text is empty.") }

    [pscustomobject] @{
        Version = $version
        Updated = $updated
        Headings = [regex]::Matches($html, '<h([1-6])>').ForEach({ $_.Groups[1].Value }) -join ' '
        Html = $html
    }
}

# the message, its dates written as Dates.FromText reads them: a Z, an offset or a fraction of a second there would be RD-VBA's error 13.
function Read-Message([string] $File)
{
    $members = 'key', 'messageEN', 'messageFR', 'type', 'icon', 'activation', 'expiration'
    $read = $null
    try { $read = Get-Content -LiteralPath $File -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable }
    catch { $problems.Add("message.json: it is not JSON.") }
    if ($read -isnot [System.Collections.IDictionary]) { $problems.Add('message.json: it is not an object.'); return }

    foreach ($name in $read.Keys) { if ($members -cnotcontains $name) { $problems.Add("message.json: it has no member $name.") } }

    $message = [ordered] @{}
    foreach ($name in $members)
    {
        $value = $read[$name]
        if ($name -cin 'activation', 'expiration')
        {
            # ConvertFrom-Json makes a UTC date of a text with a Z, and a date of another kind of one with an offset or with neither.
            if ($value -isnot [DateTime] -or $value.Kind -ne 'Utc' -or $value.Ticks % [TimeSpan]::TicksPerSecond)
            {
                $problems.Add("message.json: $name is not a date such as 2026-12-23T00:00:00Z.")
                continue
            }
            $value = $value.ToString('yyyy-MM-ddTHH:mm:ss', [cultureinfo]::InvariantCulture)
        }
        elseif ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value)) { $problems.Add("message.json: $name has no text."); continue }
        $message[$name] = $value
    }

    if ($message.Contains('activation') -and $message.Contains('expiration') -and
        [string]::CompareOrdinal($message.activation, $message.expiration) -ge 0)
    {
        $problems.Add('message.json: its expiration is not after its activation.')
    }

    $message
}

# the files there are, their names in the exact case Linux serves them by.
$expected = @('README.md', 'message.json') + @(foreach ($language in $languages) { foreach ($name in $Names) { "$language/$name.md" } })
$found = @(Get-ChildItem -LiteralPath $folder -File -Recurse -Force | ForEach-Object { [IO.Path]::GetRelativePath($folder, $_.FullName).Replace('\', '/') })
foreach ($file in $found) { if ($expected -cnotcontains $file) { $problems.Add("${file}: it is not a file of a page the site has.") } }

$output = [ordered] @{}
foreach ($name in $Names)
{
    $halves = @(foreach ($language in $languages)
    {
        $file = "$language/$name.md"
        if ($found -cnotcontains $file) { $problems.Add("${file}: it is missing."); continue }
        $page = Read-Page $file (Join-Path $folder $file)
        if ($page)
        {
            $output["$language/$name.json"] = [ordered] @{ version = $page.Version; content = $page.Html }
            $page
        }
    })

    if ($halves.Count -eq 2)
    {
        if ($halves[0].Version -cne $halves[1].Version) { $problems.Add("${name}: its two languages have another version.") }
        if ($halves[0].Updated -cne $halves[1].Updated) { $problems.Add("${name}: its two languages have another date.") }
        if ($halves[0].Headings -cne $halves[1].Headings) { $problems.Add("${name}: its two languages have other headings.") }
    }
}

if ($found -cnotcontains 'message.json') { $problems.Add('message.json: it is missing.') }
else { $output['message.json'] = Read-Message (Join-Path $folder 'message.json') }

if ($problems.Count) { throw "The content has $($problems.Count) problem(s):`n$($problems -join "`n")" }
if (-not $Destination) { Write-Host 'The content is right.'; return }

$target = (New-Item -ItemType Directory -Force (Join-Path $Destination 'content')).FullName
if ([IO.Path]::GetRelativePath($folder, $target) -eq '.') { throw 'The destination is the folder of the texts.' }
foreach ($file in $output.Keys)
{
    $path = Join-Path $target $file
    $null = New-Item -ItemType Directory -Force (Split-Path $path)
    [IO.File]::WriteAllText($path, ($output[$file] | ConvertTo-Json -Compress -EscapeHandling EscapeNonAscii), [Text.Encoding]::ASCII)
}

Write-Host "The content is in $target."
