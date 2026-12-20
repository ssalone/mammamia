# ============================================================
# make-shortcuts.ps1 - one-time setup of the desktop shortcuts
#
# Run this ONCE on the pizzeria's computer (by whoever sets the
# program up). It:
#   1. asks for the folder with the old site's pages (Enter = the
#      default "original-site" next to this script) and for the
#      output folder (Enter = the default "new-site"),
#   2. writes aggiorna-sito.config.txt next to this script,
#   3. creates TWO desktop shortcuts:
#      - "Aggiorna sito Mamma Mia"  -> aggiorna-sito.ps1
#        (double-click: the new site is rebuilt)
#      - "Mostra sito Mamma Mia"    -> mostra-sito.ps1
#        (double-click: the site opens in the browser - as long as
#        that window stays open. Closing the window (or Ctrl+C)
#        stops the server. Italian messages; serve-site.ps1 is the
#        English-speaking engine behind it.)
#
# After that:
#   - updating the site = double-click "Aggiorna sito ...",
#     wait for "FATTO!", upload the output folder;
#   - viewing the result = double-click "Mostra sito ...",
#     close the window when done.
#
# Run:
#   powershell -NoProfile -ExecutionPolicy Bypass -File make-shortcuts.ps1
# ============================================================

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$configFile = Join-Path $here 'aggiorna-sito.config.txt'

function New-DesktopShortcut {
  param([string]$Name, [string]$Script, [string]$Description, [string]$ExtraArgs)
  $desktop = [Environment]::GetFolderPath('Desktop')
  $shortcutPath = Join-Path $desktop ($Name + '.lnk')
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($shortcutPath)
  $shortcut.TargetPath = Join-Path $PSHOME 'powershell.exe'
  $shortcut.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $here $Script) + '"' + $ExtraArgs
  $shortcut.WorkingDirectory = $here
  $shortcut.Description = $Description
  $shortcut.WindowStyle = 1   # normal window
  try { $shortcut.Save() } catch {
    Write-Host ('ATTENZIONE: collegamento non creato: ' + $_.Exception.Message)
    return $false
  }
  Write-Host ('Creato il collegamento: ' + $shortcutPath)
  return $true
}

# --- 1. ask for the paths ----------------------------------------
Write-Host '=== Preparazione dei collegamenti sul desktop ==='
Write-Host ('Cartella del programma: ' + $here)
Write-Host ''
Write-Host 'Dove si trovano le pagine del VECCHIO sito?'
Write-Host '(Invio = cartella standard "original-site" dentro il programma)'
$src = Read-Host 'Vecchio sito'
Write-Host ''
Write-Host 'Dove deve essere creato il NUOVO sito?'
Write-Host '(Invio = cartella standard "new-site" dentro il programma;'
Write-Host ' puoi anche scrivere un percorso completo, per esempio'
Write-Host ' C:\Users\Maria\Desktop\sito-nuovo)'
$out = Read-Host 'Nuovo sito'
Write-Host ''

if (-not $src) { $src = 'original-site' }
if (-not $out) { $out = 'new-site' }

# --- 2. write the configuration ----------------------------------
# values are only written when they differ from the defaults, so
# a standard installation ends up with an almost empty file
$lines = @('# Configurazione di aggiorna-sito.ps1')
$lines += '# sorgente = cartella con le pagine del vecchio sito'
$lines += '# destinazione = cartella dove viene creato il nuovo sito'
$lines += ('# Vuoto = valore standard. Si puo modificare con il Blocco note.')
if ($src -ne 'original-site') { $lines += ('sorgente=' + $src) }
if ($out -ne 'new-site') { $lines += ('destinazione=' + $out) }
Set-Content -Path $configFile -Value $lines -Encoding UTF8
Write-Host ('Scritto: ' + $configFile)

# --- 3. create the desktop shortcuts ------------------------------
$ok1 = New-DesktopShortcut -Name 'Aggiorna sito Mamma Mia' -Script 'aggiorna-sito.ps1' `
  -Description 'Aggiorna il sito della pizzeria (crea la cartella del nuovo sito)'

# the serve shortcut passes no -Dir: serve-site.ps1 reads the very
# same aggiorna-sito.config.txt, so both shortcuts always show /
# build the same folder even if the config is edited later by hand
$ok2 = New-DesktopShortcut -Name 'Mostra sito Mamma Mia' -Script 'mostra-sito.ps1' `
  -Description 'Mostra il nuovo sito nel browser. Chiudere la finestra per fermare il server.' `
  -ExtraArgs ''

# --- done ---------------------------------------------------------
Write-Host ''
if ($ok1 -and $ok2) {
  Write-Host 'FATTO! Sul desktop adesso ci sono due collegamenti:'
  Write-Host '  "Aggiorna sito Mamma Mia" = crea il nuovo sito (un doppio clic).'
  Write-Host '  "Mostra sito Mamma Mia"   = apre il sito nel browser.'
  Write-Host '  La finestra di "Mostra" deve restare aperta: chiudendola'
  Write-Host '  il server si ferma da solo.'
}
else {
  Write-Host 'Alcuni collegamenti non sono stati creati - vedi sopra.'
}
Write-Host ''
$null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
