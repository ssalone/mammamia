# ============================================================
# download-original.ps1
# Mirrors the pages and images of the original site
# (pizzeria-mammamia.de) into the "original-site" directory
# next to this script. Only standard PowerShell is used -
# no Node.js, no external tools. Runs on Windows PowerShell 5.1
# and on PowerShell 7+ (pwsh) on Linux/macOS/Windows.
#
# The downloaded files are the INPUT for build-site.ps1.
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File download-original.ps1
#   or: pwsh -NoProfile -File download-original.ps1
#
# Options:
#   -SubPath <dir>   mirror a copy of the site deployed in a
#                    subdirectory (e.g. .../new or .../legacy)
#                    instead of the web root. Default: root.
#                    Example: pwsh -File download-original.ps1 -SubPath legacy
# ============================================================

param(
  [string]$SubPath = ''
)

$ErrorActionPreference = 'Stop'

$Root = $PSScriptRoot
$Out  = Join-Path $Root 'original-site'

# Full path of $Out with a trailing separator. Used to check that
# relative refs resolved from the pages stay inside the mirror
# (works the same way on Windows and Linux).
$OutPrefix = [System.IO.Path]::GetFullPath($Out)
if (-not $OutPrefix.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
  $OutPrefix += [System.IO.Path]::DirectorySeparatorChar
}

# Legacy servers sometimes need TLS 1.2 explicitly on Windows PowerShell.
try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {}

$BASE = 'https://www.pizzeria-mammamia.de'
if ($SubPath -ne '') {
  $BASE = $BASE.TrimEnd('/') + '/' + $SubPath.Trim('/').Replace('\', '/')
}
Write-Host ('Source: ' + $BASE)

# The legacy pages are encoded in windows-1252. Windows PowerShell
# 5.1 has that code page built in; on Linux/macOS (PowerShell 7)
# the CodePagesEncodingProvider must be registered first, otherwise
# GetEncoding(1252) throws. ISO-8859-1 (28591) is the fallback.
try {
  [void][System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
} catch {}
try {
  $Latin = [System.Text.Encoding]::GetEncoding(1252)
} catch {
  $Latin = [System.Text.Encoding]::GetEncoding(28591)
}

# The pages the builder needs. speisekarte/index.html itself is
# included because it carries the "Speisekarte PDF" download link.
$Pages = @(
  'index.html',
  'speisekarte/index.html',
  'speisekarte/speise-getraenkekarte/index.html',
  'speisekarte/wochenkarte/index.html',
  'allergika-hinweis/index.html',
  'kontakt.html',
  'impressum.html',
  'datenschutzerklaerung.html'
)

$wc = New-Object System.Net.WebClient
$wc.Headers.Add('User-Agent', 'Mozilla/5.0 (compatible; MammaMiaPOC/0.1)')

if (-not (Test-Path $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }

Write-Host ('Downloading pages from ' + $BASE + ' ...')

foreach ($rel in $Pages) {
  $dest = Join-Path $Out $rel
  $dir  = Split-Path -Parent $dest
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  Write-Host ('  ' + $rel)
  $wc.DownloadFile(($BASE + '/' + $rel), $dest)
}

# Collect every images/... reference found on the downloaded pages
# and download the union of them into original-site/images.
$imgRefs = New-Object System.Collections.Hashtable
foreach ($rel in $Pages) {
  $path = Join-Path $Out $rel
  $html = [System.IO.File]::ReadAllText($path, $Latin)
  foreach ($m in [regex]::Matches($html, '(?:src|href)="(\.{0,2}/)?(images/[^"]+)"')) {
    $imgRefs[$m.Groups[2].Value] = $true
  }
}

$imgDir = Join-Path $Out 'images'
if (-not (Test-Path $imgDir)) { New-Item -ItemType Directory -Path $imgDir | Out-Null }

Write-Host ('Downloading ' + $imgRefs.Count + ' images ...')
$ok = 0
foreach ($img in $imgRefs.Keys) {
  $name = Split-Path -Leaf $img
  $dest = Join-Path $imgDir $name
  try {
    $wc.DownloadFile(($BASE + '/' + $img), $dest)
    $ok++
  } catch {
    Write-Host ('  skip: ' + $img)
  }
}

# Collect every relative pdf reference of the pages (e.g. the
# "Speisekarte PDF" download link) and mirror it at the same
# location it has on the server.
$pdfRefs = New-Object System.Collections.Hashtable
foreach ($rel in $Pages) {
  $path = Join-Path $Out $rel
  $pageDir = Split-Path -Parent $path
  $html = [System.IO.File]::ReadAllText($path, $Latin)
  foreach ($m in [regex]::Matches($html, '(?i)href="([^"]+\.pdf)"')) {
    $ref = $m.Groups[1].Value
    if ($ref -match '^(https?:|//|mailto:|tel:|javascript:)') { continue }
    $localFull = [System.IO.Path]::GetFullPath((Join-Path $pageDir $ref))
    if (-not $localFull.StartsWith($OutPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
    $pdfRefs[$localFull.Substring($OutPrefix.Length).Replace('\', '/')] = $true
  }
}

Write-Host ('Downloading ' + $pdfRefs.Count + ' pdf files ...')
foreach ($pdfRel in $pdfRefs.Keys) {
  $dest = Join-Path $Out $pdfRel
  $dir = Split-Path -Parent $dest
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  Write-Host ('  ' + $pdfRel)
  try {
    $wc.DownloadFile(($BASE + '/' + $pdfRel), $dest)
  } catch {
    Write-Host ('  skip: ' + $pdfRel)
  }
}

# Collect every relative css/js reference of the pages and mirror it
# at the same location it has on the server (e.g. assets/sf.css).
$assetRefs = New-Object System.Collections.Hashtable
foreach ($rel in $Pages) {
  $path = Join-Path $Out $rel
  $pageDir = Split-Path -Parent $path
  $html = [System.IO.File]::ReadAllText($path, $Latin)
  foreach ($m in [regex]::Matches($html, '(?:href|src)="([^"]+)"')) {
    $ref = $m.Groups[1].Value
    if ($ref -match '^(https?:|//|#|mailto:|tel:|javascript:)') { continue }
    $ext = [System.IO.Path]::GetExtension($ref).ToLower()
    if ($ext -ne '.css' -and $ext -ne '.js') { continue }
    # Resolve "./assets/x.css", "../assets/x.css" against the page location.
    $localFull = [System.IO.Path]::GetFullPath((Join-Path $pageDir $ref))
    if (-not $localFull.StartsWith($OutPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
    $assetRefs[$localFull.Substring($OutPrefix.Length).Replace('\', '/')] = $true
  }
}

Write-Host ('Downloading ' + $assetRefs.Count + ' css/js assets ...')
$assets = @()
foreach ($assetRel in $assetRefs.Keys) {
  $dest = Join-Path $Out $assetRel
  $dir = Split-Path -Parent $dest
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  Write-Host ('  ' + $assetRel)
  try {
    $wc.DownloadFile(($BASE + '/' + $assetRel), $dest)
    $assets += $dest
  } catch {
    Write-Host ('  skip: ' + $assetRel)
  }
}

# Images referenced from inside the downloaded css files (url(...))
$cssImgs = New-Object System.Collections.Hashtable
foreach ($cssPath in $assets) {
  $cssDir = Split-Path -Parent $cssPath
  $css = [System.IO.File]::ReadAllText($cssPath, $Latin)
  foreach ($m in [regex]::Matches($css, 'url\(([''"]?)([^''")]+)\1\)')) {
    $ref = $m.Groups[2].Value
    if ($ref -match '^(https?:|//|#|data:)') { continue }
    $localFull = [System.IO.Path]::GetFullPath((Join-Path $cssDir $ref))
    if (-not $localFull.StartsWith($OutPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
    $cssImgs[$localFull.Substring($OutPrefix.Length).Replace('\', '/')] = $true
  }
}

if ($cssImgs.Count -gt 0) {
  Write-Host ('Downloading ' + $cssImgs.Count + ' css images ...')
  foreach ($imgRel in $cssImgs.Keys) {
    $dest = Join-Path $Out $imgRel
    if (Test-Path $dest) { continue }
    $dir = Split-Path -Parent $dest
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    try {
      $wc.DownloadFile(($BASE + '/' + $imgRel), $dest)
      Write-Host ('  ' + $imgRel)
    } catch {
      Write-Host ('  skip: ' + $imgRel)
    }
  }
}

Write-Host ('Done. ' + $ok + ' images, ' + $assets.Count + ' css/js assets downloaded, mirror is in ' + $Out)
