<#
.SYNOPSIS
Checks Publish-Content.ps1: it publishes good content, and refuses each kind of problem by its name, with nothing written.

.DESCRIPTION
Each case is a copy of the same invented content with one change, in a temporary folder that the script deletes.

.EXAMPLE
./tools/Test-PublishContent.ps1
#>
$ErrorActionPreference = 'Stop'
$publish = Join-Path $PSScriptRoot 'Publish-Content.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) "rdvba-site-$([Guid]::NewGuid().ToString('N'))"

$head = "---`ntitle: Sample`nversion: 1.0`nupdated: 2026-12-23`n---`n"
$message = '{"key":"k","messageEN":"Hello","messageFR":"All\u00f4","type":"info","icon":"i","activation":"2026-01-01T00:00:00Z","expiration":"2026-02-01T00:00:00Z"}'
$good = @{
    'README.md' = 'Rules.'
    'message.json' = $message
    'en/sample.md' = "$head# One`n`nText with <https://example.com>.`n`n|a|b|`n|:-|-:|`n|1|2|`n`n![Logo](/assets/vector-ducky.svg)`n"
    'fr/sample.md' = "$head# Un`n`nTexte accentu$([char] 0xE9).`n"
}

# what is refused: the file changed, its new text (none deletes it), and a part of the problem's text.
$refused = @(
    , @('fr/sample.md', $null, 'fr/sample.md: it is missing')
    , @('en/other.md', "$head# One`n`nText.", 'en/other.md: it is not a file of a page')
    , @('en/sample.md', "# One`n`nText.", 'does not start with its title')
    , @('en/sample.md', ($head.Replace('Sample', '') + "# One`n`nText."), 'its title is empty')
    , @('en/sample.md', ($head.Replace('1.0', '1.1') + "# One`n`nText."), 'another version')
    , @('en/sample.md', ($head.Replace('12-23', '12-22') + "# One`n`nText."), 'another date')
    , @('en/sample.md', ($head.Replace('12-23', '12-32') + "# One`n`nText."), 'updated is not a date')
    , @('en/sample.md', "$head# One`n`nText.`n`n## Two", 'other headings')
    , @('en/sample.md', "$head## One`n`nText.", 'other headings')
    , @('en/sample.md', "$head`n", 'its text is empty')
    , @('en/sample.md', "$head***", 'its text is empty')
    , @('en/sample.md', ($head.Replace(' 1.0', '') + "# One`n`nText."), 'its version is empty')
    , @('en/sample.md', "$head# One`n`n<table><tr><td style=`"color: red`">Text</td></tr></table>", '<td> has a style')
    , @('en/sample.md', "$head# One`n`n<script>alert(1)</script>", '<script> is not what Markdown makes')
    , @('en/sample.md', "$head# One`n`n<p onclick=`"alert(1)`">Text</p>", '<p> has the attribute onclick')
    , @('en/sample.md', "$head# One`n`n<img src=x onerror=alert(1)>", 'HTML that Markdown does not make')
    , @('en/sample.md', "$head# One`n`n<!-- a note -->`n`nText.", 'HTML that Markdown does not make')
    , @('en/sample.md', "$head# One`n`n[Text](javascript:alert(1))", "the link 'javascript:alert(1)'")
    , @('en/sample.md', "$head# One`n`n[Text](//example.com)", "the link '//example.com'")
    , @('en/sample.md', "$head# One`n`n[Text](http://example.com)", "the link 'http://example.com'")
    , @('en/sample.md', "$head# One`n`n![Text](/assets/none.svg)", "the image '/assets/none.svg'")
    , @('en/sample.md', "$head# One`n`n![Text](https://example.com/a.svg)", "the image 'https://example.com/a.svg'")
    , @('message.json', $null, 'message.json: it is missing')
    , @('message.json', '{', 'it is not JSON')
    , @('message.json', $message.Replace('"All\u00f4"', '""'), 'messageFR has no text')
    , @('message.json', $message.Replace('"key"', '"note":"x","key"'), 'it has no member note')
    , @('message.json', $message.Replace('01-01T00:00:00Z', '01-01T00:00:00'), 'activation is not a date')
    , @('message.json', $message.Replace('01-01T00:00:00Z', '01-01T00:00:00-05:00'), 'activation is not a date')
    , @('message.json', $message.Replace('02-01T', '01-01T'), 'its expiration is not after')
)

function New-Content([string] $File, $Text)
{
    $folder = Join-Path $root ([Guid]::NewGuid().ToString('N'))
    $files = $good.Clone()
    if ($File) { $files[$File] = $Text }
    foreach ($name in $files.Keys)
    {
        if ($null -eq $files[$name]) { continue }
        $path = Join-Path $folder $name
        $null = New-Item -ItemType Directory -Force (Split-Path $path)
        [IO.File]::WriteAllText($path, $files[$name])
    }
    $folder
}

try
{
    $release = Join-Path $root 'release'
    & $publish -Source (New-Content) -Names 'sample' -Destination $release

    $written = @(Get-ChildItem -LiteralPath $release -File -Recurse)
    if ($written.Count -ne 3) { throw "Good content gave $($written.Count) files, not 3." }
    foreach ($file in $written)
    {
        if ([IO.File]::ReadAllBytes($file.FullName).Where({ $_ -gt 127 })) { throw "$($file.Name) is not ASCII." }
    }
    $french = Get-Content -LiteralPath (Join-Path $release 'content/fr/sample.json') -Raw | ConvertFrom-Json
    if ($french.version -cne '1.0') { throw "The version is '$($french.version)'." }
    if ($french.content.Trim() -cne "<h1>Un</h1>`n<p>Texte accentu$([char] 0xE9).</p>") { throw "The page is '$($french.content)'." }
    $raw = Get-Content -LiteralPath (Join-Path $release 'content/message.json') -Raw
    if (-not $raw.Contains('"activation":"2026-01-01T00:00:00"')) { throw "The message is $raw" }

    $number = 0
    foreach ($case in $refused)
    {
        $file, $text, $problem = $case
        $number++
        $release = Join-Path $root "refused-$number"
        $said = $null
        try { & $publish -Source (New-Content $file $text) -Names 'sample' -Destination $release } catch { $said = $_.Exception.Message }
        if (-not $said) { throw "Case ${number}: '$problem' was expected, and the content was published." }
        if (-not $said.Contains($problem)) { throw "Case ${number}: '$problem' was expected, and the script said: $said" }
        if (Test-Path -LiteralPath $release) { throw "Case ${number}: '$problem' was said, and something was written." }
    }

    Write-Host "Good content is published, and $number problems are refused."
}
finally
{
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
