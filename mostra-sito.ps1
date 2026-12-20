# ============================================================
# mostra-sito.ps1 - Italian front door to serve-site.ps1
#
# Shows the new site in the browser (as on the real web space).
# Reads the same aggiorna-sito.config.txt as aggiorna-sito.ps1,
# so it always shows the folder that was built last.
#
# The English-speaking server (serve-site.ps1) runs in the
# background of THIS window: as long as the window stays open,
# the site is visible. Closing the window (or pressing Ctrl+C)
# stops it. The server's own console lines are captured and only
# shown when something goes wrong.
#
# Pure ASCII: accented letters are avoided, so this file works
# regardless of encoding.
#
# Run (or double-click the "Mostra sito Mamma Mia" shortcut):
#   powershell -NoProfile -ExecutionPolicy Bypass -File mostra-sito.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$serve = Join-Path $here 'serve-site.ps1'
$configFile = Join-Path $here 'aggiorna-sito.config.txt'

function Pause-Window {
  Write-Host ''
  Write-Host ('Premi un tasto per chiudere ...')
  $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
}

# --- read the same config as aggiorna-sito.ps1 -------------------
# (only "destinazione" matters here: which folder to show)
$out = ''
if (Test-Path $configFile) {
  foreach ($line in (Get-Content $configFile)) {
    $t = ([string]$line).Trim()
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    $i = $t.IndexOf('=')
    if ($i -lt 1) { continue }
    if ($t.Substring(0, $i).Trim().ToLower() -eq 'destinazione') {
      $out = $t.Substring($i + 1).Trim()
    }
  }
}
if (-not $out) { $out = Join-Path $here 'new-site' }
if ($out -notmatch '[\\/]') { $out = Join-Path $here $out }

Write-Host ('=== Mostra il sito sul tuo computer ===')
Write-Host ('Cartella del sito : ' + $out)
Write-Host ''

$output = $null
try {
  if (-not (Test-Path $serve)) {
    throw ('Non trovo serve-site.ps1 nella cartella "' + $here + '".')
  }
  if (-not (Test-Path (Join-Path $out 'index.html'))) {
    throw ('Non trovo il sito in "' + $out + '". Prima crealo con "Aggiorna sito Mamma Mia".')
  }

  Write-Host 'Tra poco il sito si apre nel browser.'
  Write-Host 'Finche questa finestra resta aperta, il sito resta visibile.'
  Write-Host 'Per fermarlo: chiudi questa finestra, oppure premi Ctrl+C.'
  Write-Host ''
  Write-Host '(In attesa ... la finestra resta aperta finche guardi il sito.)'
  Write-Host ''

  # run the server; its console output is captured and only
  # shown on failure, so the user only sees the Italian messages
  $ErrorActionPreference = 'Continue'
  $output = & powershell -NoProfile -ExecutionPolicy Bypass -File $serve -Dir $out 2>&1
  $ErrorActionPreference = 'Stop'

  if ($LASTEXITCODE -ne 0) {
    throw ('Il server non e partito. Forse il sito e gia aperto in un''altra finestra?')
  }
  Write-Host 'Server fermato.'
}
catch {
  Write-Host ''
  Write-Host ('ERRORE: ' + $_.Exception.Message) -ForegroundColor Red
  if ($output) {
    Write-Host 'Dettagli:'
    foreach ($l in $output) { Write-Host ('  ' + $l) }
  }
}
finally {
  Pause-Window
}
