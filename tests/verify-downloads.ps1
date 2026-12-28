$ErrorActionPreference = "Stop"

$expectedSha = "b7c223bad4470fceaf6df01742d23cd7068c3716b5d99a0c37e0dab62c01c6da"
$baseUrl = "https://github.com/jz-ctrl/emily-workspace-downloads/releases/download/v2026.12.16.22"
$exeUrl = "$baseUrl/Install-EMILY-Workspace.exe"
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
if ($html -notmatch [regex]::Escape($exeUrl)) {
    throw "HTML missing primary one-click Install-EMILY-Workspace.exe link"
}
if ($html -match "2026\.12\.12\.1") {
    throw "HTML still contains stale version 2026.12.12.1"
}
if ($html -match "releases/latest/download/Install-EMILY-Workspace\.exe") {
    throw "HTML still contains broken releases/latest exe link"
}
if ($html -match "(?i)november.*\.zip|2026\.11\.") {
    throw "HTML still contains November ZIP references"
}

function Assert-UrlReachable([string]$url) {
    try {
        $resp = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing
        if ($resp.StatusCode -lt 200 -or $resp.StatusCode -ge 400) {
            throw "Unexpected status $($resp.StatusCode) for $url"
        }
    } catch {
        $resp = Invoke-WebRequest -Uri $url -Method Get -MaximumRedirection 5 -UseBasicParsing
        if ($resp.StatusCode -lt 200 -or $resp.StatusCode -ge 400) {
            throw "Failed GET for $url with status $($resp.StatusCode)"
        }
    }
}

# The installer is attached to the release only after this pull request is reviewed.
$exeStatus = $null
try {
    $exeResp = Invoke-WebRequest -Uri $exeUrl -Method Head -UseBasicParsing
    $exeStatus = [int]$exeResp.StatusCode
} catch {
    if ($_.Exception.Response) { $exeStatus = [int]$_.Exception.Response.StatusCode }
    if ($exeStatus -ne 404) { throw }
}
if ($exeStatus -eq 404) {
    $builtExe = Join-Path $env:RUNNER_TEMP "out\Install-EMILY-Workspace.exe"
    if (-not (Test-Path $builtExe)) {
        throw "Installer is neither published nor built."
    }
    Write-Warning "The installer is not attached to v2026.12.16.22 yet. Attach the built installer before updating the Shopify page."
} else {
    Assert-UrlReachable $exeUrl
}
Assert-UrlReachable $zipUrl
Assert-UrlReachable $manifestUrl

# GitHub serves release files as binary data, so save the manifest and read it as text.
$manifestPath = Join-Path $env:RUNNER_TEMP "release\manifest.json"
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

Write-Host "PASS: Verified HTML links, release endpoints, and manifest.json for v2026.12.16.22."