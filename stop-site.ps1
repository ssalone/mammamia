# ============================================================
# stop-site.ps1 - stop a locally served test site
#
# serve-site.ps1 writes a PID file (serve-site-<port>.pid) next to
# this script when it starts. This script stops the server by that
# PID - reliable even when the command line of the process is not
# visible (VS Code terminals) or the server got stalled. Older
# serve-site versions without a PID file are found by scanning the
# process command lines; the http://localhost:<port> probe at the
# end tells whether the port is really free again.
#
# Note: while a server runs, the socket shows as owned by "PID 4
# (System)" - HttpListener works through http.sys. So only the HTTP
# probe (not the socket owner) says whether the server is gone.
#
# Works on Windows PowerShell 5.1 and PowerShell 7 (pwsh).
# Harmless when nothing is running.
#
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File stop-site.ps1
#   or: pwsh -NoProfile -File stop-site.ps1 -Port 8080
# ============================================================

param(
  [int]$Port = 8080
)

$ErrorActionPreference = 'Stop'

$stopped = 0

# --- 1. PID file written by serve-site.ps1 -----------------------
$pidFile = Join-Path $PSScriptRoot ('serve-site-' + $Port + '.pid')
if (Test-Path $pidFile) {
  $txt = (Get-Content $pidFile -ErrorAction SilentlyContinue)
  $procId = 0
  if ($txt -and [int]::TryParse(([string]$txt).Trim(), [ref]$procId)) {
    $proc = $null
    try { $proc = Get-Process -Id $procId -ErrorAction Stop } catch { }
    if ($proc) {
      Write-Host ('Stopping serve-site (PID ' + $procId + ') ...')
      # force: a stalled server ignores a polite close request
      Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
      $stopped++
    }
  }
  Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
  # give http.sys a moment to release the port registration
  if ($stopped) { Start-Sleep -Milliseconds 800 }
}

# --- 2. fallback: serve-site.ps1 found by command line -----------
# (older instance without PID file, or a stalled one whose PID file
# was already deleted)
$procs = @(Get-CimInstance Win32_Process -Filter "Name like 'powershell%.exe'" |
  Where-Object { $_.CommandLine -match 'serve-site\.ps1' })
foreach ($p in $procs) {
  Write-Host ('Stopping serve-site found by command line (PID ' + $p.ProcessId + ') ...')
  Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
  $stopped++
}
if ($procs.Count -gt 0) { Start-Sleep -Milliseconds 800 }

# --- 3. check the port with an HTTP probe ------------------------
if ($stopped -eq 0) {
  Write-Host 'No serve-site process found.'
}
try {
  $resp = Invoke-WebRequest -Uri ('http://localhost:' + $Port + '/') -UseBasicParsing -TimeoutSec 3
  Write-Host ('WARNING: something still answers on port ' + $Port + ' (HTTP ' + $resp.StatusCode + ').')
  Write-Host '         Close that program yourself or check its terminal.'
} catch {
  Write-Host ('Port ' + $Port + ' is free.')
}
