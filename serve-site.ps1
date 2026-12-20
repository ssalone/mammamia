# ============================================================
# serve-site.ps1 - tiny local web server for the built site
#
# Serves the "new-site" directory (or -Dir of your choice) at
# http://localhost:8080 so the site can be tested in the browser
# exactly as it will behave on the real web space. Opening
# index.html directly from the file manager is NOT enough:
# browsers block loading data.json from local files (file://).
#
# Works on Windows PowerShell 5.1 and PowerShell 7 (pwsh) -
# no Node.js, no other tools needed. Stop with Ctrl+C.
#
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File serve-site.ps1
#   or: pwsh -NoProfile -File serve-site.ps1 -Dir new-site -Port 8080
# ============================================================

param(
  [string]$Dir = '',
  [int]$Port = 8080
)

$ErrorActionPreference = 'Stop'

if (-not $Dir) { $Dir = Join-Path $PSScriptRoot 'new-site' }
if (-not [System.IO.Path]::IsPathRooted($Dir)) { $Dir = Join-Path $PSScriptRoot $Dir }
$Dir = [System.IO.Path]::GetFullPath($Dir)

if (-not (Test-Path (Join-Path $Dir 'index.html'))) {
  Write-Host ('ERROR: no index.html found in "' + $Dir + '".')
  Write-Host 'Run build-site.ps1 first (or pass -Dir pointing to the site folder).'
  exit 1
}

$types = @{
  '.html' = 'text/html; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8'
  '.js'   = 'application/javascript; charset=utf-8'
  '.json' = 'application/json; charset=utf-8'
  '.jpg'  = 'image/jpeg'
  '.jpeg' = 'image/jpeg'
  '.png'  = 'image/png'
  '.gif'  = 'image/gif'
  '.svg'  = 'image/svg+xml'
  '.ico'  = 'image/x-icon'
  '.pdf'  = 'application/pdf'
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add(('http://localhost:' + $Port + '/'))
$listener.Start()

# Write our PID so stop-site.ps1 can find (and stop) us even when the
# command line is not visible to other processes (VS Code terminals).
$pidFile = Join-Path $PSScriptRoot ('serve-site-' + $Port + '.pid')
try { Set-Content -Path $pidFile -Value $PID -Encoding ASCII } catch { }

Write-Host ('Serving ' + $Dir + '  ->  http://localhost:' + $Port + '/')
Write-Host 'Press Ctrl+C to stop - or simply close this window.'
Start-Process (('http://localhost:' + $Port + '/'))

# Serve one request at a time. Instead of the blocking GetContext()
# call (which would swallow Ctrl+C because the pipeline never gets a
# chance to process the stop signal), we wait asynchronously and poll
# the SAME handle every 300 ms: the loop returns control to PowerShell
# regularly, so Ctrl+C terminates the script and the finally block
# stops the listener. (A new BeginGetContext may only be issued after
# the previous handle was completed - abandoning a pending handle and
# starting another one would hang the server.)
try {
  while ($listener.IsListening) {
    $async = $listener.BeginGetContext($null, $null)
    while ($listener.IsListening -and -not $async.AsyncWaitHandle.WaitOne(300)) { }
    if (-not $listener.IsListening) { break }
    $ctx = $listener.EndGetContext($async)
    $rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
    if ($rel -eq '') { $rel = 'index.html' }
    $file = Join-Path $Dir ($rel.Replace('/', '\'))

    # never serve anything outside the site folder
    $full = [System.IO.Path]::GetFullPath($file)
    $prefix = [System.IO.Path]::GetFullPath($Dir)
    if (-not $prefix.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
      $prefix += [System.IO.Path]::DirectorySeparatorChar
    }
    if (-not $full.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path $full -PathType Leaf)) {
      $ctx.Response.StatusCode = 404
      $bytes = [System.Text.Encoding]::UTF8.GetBytes('Not found')
      $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
      $ctx.Response.Close()
      continue
    }

    $ext = [System.IO.Path]::GetExtension($full).ToLower()
    if ($types.ContainsKey($ext)) { $ctx.Response.ContentType = $types[$ext] }
    $bytes = [System.IO.File]::ReadAllBytes($full)
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.Close()
  }
} finally {
  $listener.Stop()
  if ($pidFile -and (Test-Path $pidFile)) { Remove-Item $pidFile -Force -ErrorAction SilentlyContinue }
}
