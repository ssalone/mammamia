# ============================================================
# aggiorna-sito.ps1 - one-double-click site updater (end user)
#
# This is the friendly front door to build-site.ps1: it reads the
# (optional) configuration file aggiorna-sito.config.txt, runs the
# builder with the right paths and shows the result in a window
# that stays open until a key is pressed - never flashes away.
# It is meant to be started by double-clicking the desktop
# shortcut created once with make-shortcut.ps1.
#
# Configuration file (aggiorna-sito.config.txt, editable in
# Notepad, created by make-shortcut.ps1 or by hand):
#     sorgente=C:\percorso\del\vecchio-sito      (where the old
#                                                 site's pages are)
#     destinazione=C:\percorso\del\nuovo-sito     (output folder,
#                                                 must be inside the
#                                                 program folder;
#                                                 default: new-site
#                                                 next to the script)
# Empty or missing values fall back to the defaults: the old site
# is expected in "original-site" next to this script, the new site
# is written to "new-site" next to this script.
#
# The script also writes a log file, aggiorna-sito-log.txt, next
# to itself, so a failed run can be shown to whoever helps.
#
# Pure ASCII: accented letters are built from character codes, so
# this file works regardless of encoding.
#
# Run (or double-click the desktop shortcut):
#   powershell -NoProfile -ExecutionPolicy Bypass -File aggiorna-sito.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$builder = Join-Path $here 'build-site.ps1'
$configFile = Join-Path $here 'aggiorna-sito.config.txt'
$logFile = Join-Path $here 'aggiorna-sito-log.txt'

# (all messages below are plain ASCII - no accented letters needed)

function Pause-Window {
  Write-Host ''
  Write-Host ('Premi un tasto per chiudere ...')
  $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
}

# --- read the configuration --------------------------------------
$src = ''
$out = ''
if (Test-Path $configFile) {
  foreach ($line in (Get-Content $configFile)) {
    $t = ([string]$line).Trim()
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    $i = $t.IndexOf('=')
    if ($i -lt 1) { continue }
    $key = $t.Substring(0, $i).Trim().ToLower()
    $val = $t.Substring($i + 1).Trim()
    if ($key -eq 'sorgente') { $src = $val }
    if ($key -eq 'destinazione') { $out = $val }
  }
}

# defaults: folders next to this script
if (-not $src) { $src = Join-Path $here 'original-site' }
if (-not $out) { $out = Join-Path $here 'new-site' }

# a bare folder name in "destinazione" means "inside the program
# folder"; a full path can point anywhere on the computer
if ($out -notmatch '[\\/]') { $out = Join-Path $here $out }

# --- run the builder ---------------------------------------------
Write-Host ('=== Aggiornamento del sito ===')
Write-Host ('Vecchio sito : ' + $src)
Write-Host ('Nuovo sito   : ' + $out)
Write-Host ''
$start = Get-Date

try {
  if (-not (Test-Path $builder)) {
    throw ('Non trovo build-site.ps1 nella cartella "' + $here + '".')
  }

  # run the builder; its console output is captured into the log
  # and also echoed line by line so the user sees it live.
  # NOTE 1: -OutDirName accepts a bare name (inside the program
  #         folder) or a full path (anywhere on the computer).
  # NOTE 2: with $ErrorActionPreference='Stop' the builder's stderr
  #         lines arriving through 2>&1 would throw right here and
  #         skip the log write below, so the invocation runs with
  #         'Continue' for a moment.
  $ErrorActionPreference = 'Continue'
  $output = & powershell -NoProfile -ExecutionPolicy Bypass -File $builder -SourceDir $src -OutDirName $out 2>&1
  $ErrorActionPreference = 'Stop'
  foreach ($l in $output) { Write-Host ('  ' + $l) }
  Set-Content -Path $logFile -Value $output -Encoding UTF8

  # the builder is expected to print the output folder at the end;
  # a missing "Output:" line or an error line means a failure
  $flat = ($output | Out-String)
  if ($LASTEXITCODE -ne 0 -or -not $flat.Contains('Output:')) {
    throw ('build-site.ps1 non ha completato il lavoro. Guarda ' + (Split-Path -Leaf $logFile) + '.')
  }

  $secs = [int]((Get-Date) - $start).TotalSeconds
  Write-Host ''
  Write-Host ('FATTO! Il nuovo sito e pronto nella cartella:') -ForegroundColor Green
  Write-Host ('      ' + $out) -ForegroundColor Green
  Write-Host ('Tempo impiegato: ' + $secs + ' secondi.')
  Write-Host ''
  Write-Host 'Ora la cartella sopra puo essere caricata sullo spazio web.'
}
catch {
  Write-Host ''
  Write-Host ('ERRORE: ' + $_.Exception.Message) -ForegroundColor Red
  if (Test-Path $logFile) {
    Write-Host ('I dettagli sono salvati in ' + $logFile) -ForegroundColor Red
  }
}
finally {
  Pause-Window
}
