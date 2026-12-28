$ErrorActionPreference = "Stop"

$expectedSha = "b7c223bad4470fceaf6df01742d23cd7068c3716b5d99a0c37e0dab62c01c6da"
$baseUrl = "https://github.com/jz-ctrl/emily-workspace-downloads/releases/download/v2026.12.16.22"
$zipUrl = "$baseUrl/EMILY-Workspace-Update-2026.12.16.22.zip"
$manifestUrl = "$baseUrl/manifest.json"
$htmlPath = Join-Path $PSScriptRoot "..\shopify\emily-workspace-download.html"

if (-not (Test-Path $htmlPath)) {
    throw "Missing Shopify HTML file at $htmlPath"
}

$html = Get-Content $htmlPath -Raw

if ($html -notmatch "2026\.12\.16\.22") {
    throw "HTML missing version 2026.12.16.22"
}
if ($html -notmatch [regex]::Escape($expectedSha)) {
    throw "HTML missing expected SHA-256"
}

$forbiddenPatterns = @(
    @{ Name = "Install-EMILY-Workspace.exe"; Pattern = "Install-EMILY-Workspace\.exe" },
    @{ Name = "releases/latest exe link"; Pattern = "releases/latest/download/Install-EMILY-Workspace\.exe" },
    @{ Name = "GitHub Actions artifact link"; Pattern = "actions/runs/\d+/artifacts|/suites/|/artifacts/\d+|Install-EMILY-Workspace-2026" },
    @{ Name = "November zip or 2026.11"; Pattern = "(?i)november|2026\.11\." },
    @{ Name = "stale version 2026.12.12.1"; Pattern = "2026\.12\.12\.1" },
    @{ Name = "Install EMILY.cmd"; Pattern = "Install EMILY\.cmd" }
)
foreach ($fp in $forbiddenPatterns) {
    if ($html -match $fp.Pattern) {
        throw "HTML contains forbidden reference: $($fp.Name)"
    }
}

# Collect every href, whether it uses double quotes, single quotes, or no quotes.
$hrefMatches = [regex]::Matches($html, '(?i)\bhref\s*=\s*(?:"([^"]*)"|''([^'']*)''|([^\s"''=<>`]+))')
$hrefs = @($hrefMatches | ForEach-Object {
    $m = $_
    foreach ($g in 1..3) {
        if ($m.Groups[$g].Success) { return [System.Net.WebUtility]::HtmlDecode($m.Groups[$g].Value) }
    }
})
if ($hrefs.Count -eq 0) {
    throw "No href links found in $htmlPath"
}
if ($hrefs[0] -ne $zipUrl) {
    throw "First download link must be exactly '$zipUrl', got '$($hrefs[0])'"
}

function Get-StatusCode([string]$url, [string]$method) {
    try {
        $resp = Invoke-WebRequest -Uri $url -Method $method -MaximumRedirection 10 -UseBasicParsing
        return [int]$resp.StatusCode
    } catch {
        if ($_.Exception.Response) {
            return [int]$_.Exception.Response.StatusCode
        }
        return $null
    }
}

function Assert-Url200([string]$url) {
    if ($url -notmatch '^https?://') {
        throw "Link is not an absolute http(s) address, so it cannot be checked: $url"
    }
    $status = Get-StatusCode $url "Head"
    if ($status -ne 200) {
        $status = Get-StatusCode $url "Get"
    }
    if ($status -ne 200) {
        throw "URL check failed for $url (expected HTTP 200 after redirects, got $status)"
    }
    Write-Host "OK 200: $url"
}

foreach ($href in $hrefs) {
    Assert-Url200 $href
}

# GitHub serves release files as binary data, so save the manifest and read it as text.
$manifestPath = Join-Path $env:RUNNER_TEMP "release\manifest.json"
$manifestDir = Split-Path -Parent $manifestPath
if (-not (Test-Path $manifestDir)) {
    New-Item -ItemType Directory -Force -Path $manifestDir | Out-Null
}
Invoke-WebRequest -Uri $manifestUrl -OutFile $manifestPath -UseBasicParsing
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
if ($manifest.version -ne "2026.12.16.22") {
    throw "manifest.json version mismatch: $($manifest.version)"
}
if ($manifest.zip_name -ne "EMILY-Workspace-Update-2026.12.16.22.zip") {
    throw "manifest.json zip_name mismatch: $($manifest.zip_name)"
}
if ($manifest.sha256.ToLowerInvariant() -ne $expectedSha) {
    throw "manifest.json sha256 mismatch: $($manifest.sha256)"
}

Write-Host "PASS: Verified $($hrefs.Count) HTML href links (all 200), primary zip link, forbidden-pattern exclusions, and manifest.json for v2026.12.16.22."
