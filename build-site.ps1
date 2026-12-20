# ============================================================
# build-site.ps1 - standalone site builder (no Node.js needed)
#
# Reads the files of the original site from a directory on disk
# (default: "original-site" next to this script, created by
# download-original.ps1 or simply copied there from any existing
# backup), extracts all content and produces a complete,
# self-contained static site in "new-site":
#
#   new-site/
#     index.html, styles.css, app.js   (copied from site-template)
#     data.json                        (extracted content)
#     images/                          (copied from the source files)
#
# Requires: standard PowerShell only - nothing else. Works on
# Windows PowerShell 5.1 (preinstalled on every Windows machine)
# and on PowerShell 7+ (pwsh) on Linux/macOS. The script file is
# pure ASCII; all non-ASCII characters are assembled from char
# codes below.
#
# Run:
#   powershell -NoProfile -ExecutionPolicy Bypass -File build-site.ps1
#   powershell ... -File build-site.ps1 -SourceDir "D:\backup\old-website"
#   pwsh -NoProfile -File build-site.ps1 -SourceDir /home/user/old-website
#
# Parameters:
#   -SourceDir  path to the old site's files on disk
#               (default: original-site next to this script)
#   -OutDirName where to write the new site: a bare folder name
#               (created next to this script) or a full path
#               anywhere on disk
#               (default: new-site next to this script)
# ============================================================

param(
  [string]$SourceDir = '',
  [string]$OutDirName = 'new-site'
)

$ErrorActionPreference = 'Stop'

# The old pages are encoded in windows-1252. Windows PowerShell 5.1
# has that code page built in; on Linux/macOS (PowerShell 7) the
# CodePagesEncodingProvider must be registered first, otherwise
# GetEncoding(1252) throws. ISO-8859-1 (28591) is the fallback.
try {
  [void][System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
} catch {}
try {
  $Latin = [System.Text.Encoding]::GetEncoding(1252)
} catch {
  $Latin = [System.Text.Encoding]::GetEncoding(28591)
}

# ------------------------------------------------------ character table
# Case-sensitive hashtable (PowerShell @{} would collide on keys
# like auml/Auml).
$CH = New-Object System.Collections.Hashtable
$CH['auml']   = [string][char]228;  $CH['Auml'] = [string][char]196
$CH['ouml']   = [string][char]246;  $CH['Ouml'] = [string][char]214
$CH['uuml']   = [string][char]252;  $CH['Uuml'] = [string][char]220
$CH['sz']     = [string][char]223
$CH['eacute'] = [string][char]233;  $CH['egrave'] = [string][char]232
$CH['ecirc']  = [string][char]234;  $CH['agrave'] = [string][char]224
$CH['ugrave'] = [string][char]249;  $CH['ograve'] = [string][char]242
$CH['igrave'] = [string][char]236;  $CH['ccedil'] = [string][char]231
$CH['ntilde'] = [string][char]241
$CH['euro']   = [string][char]8364
$CH['bdquo']  = [string][char]8222; $CH['ldquo'] = [string][char]8220
$CH['rdquo']  = [string][char]8221; $CH['lsquo'] = [string][char]8216
$CH['rsquo']  = [string][char]8217
$CH['ndash']  = [string][char]8211; $CH['mdash'] = [string][char]8212
$CH['hellip'] = [string][char]8230
$CH['copy']   = [string][char]169;  $CH['reg']   = [string][char]174
$CH['trade']  = [string][char]8482
$CH['deg']    = [string][char]176;  $CH['plusmn'] = [string][char]177
$CH['middot'] = [string][char]183
$CH['laquo']  = [string][char]171;  $CH['raquo'] = [string][char]187
$CH['nbsp']   = [string][char]160
$CH['acirc']  = [string][char]226;  $CH['ocirc'] = [string][char]244
$CH['ucirc']  = [string][char]251;  $CH['icirc'] = [string][char]238
$CH['acute']  = [string][char]180

# HTML entity table (case-sensitive lookup, like the JS original)
$ENTITIES = New-Object System.Collections.Hashtable
$ENTITIES['auml']   = $CH['auml'];   $ENTITIES['Auml'] = $CH['Auml']
$ENTITIES['ouml']   = $CH['ouml'];   $ENTITIES['Ouml'] = $CH['Ouml']
$ENTITIES['uuml']   = $CH['uuml'];   $ENTITIES['Uuml'] = $CH['Uuml']
$ENTITIES['szlig']  = $CH['sz']
$ENTITIES['eacute'] = $CH['eacute']; $ENTITIES['egrave'] = $CH['egrave']
$ENTITIES['ecirc']  = $CH['ecirc'];  $ENTITIES['agrave'] = $CH['agrave']
$ENTITIES['ugrave'] = $CH['ugrave']; $ENTITIES['ograve'] = $CH['ograve']
$ENTITIES['igrave'] = $CH['igrave']; $ENTITIES['ccedil'] = $CH['ccedil']
$ENTITIES['ntilde'] = $CH['ntilde']
$ENTITIES['euro']   = $CH['euro'];   $ENTITIES['bdquo'] = $CH['bdquo']
$ENTITIES['ldquo']  = $CH['ldquo'];  $ENTITIES['rdquo'] = $CH['rdquo']
$ENTITIES['lsquo']  = $CH['lsquo'];  $ENTITIES['rsquo'] = $CH['rsquo']
$ENTITIES['ndash']  = $CH['ndash'];  $ENTITIES['mdash'] = $CH['mdash']
$ENTITIES['hellip'] = $CH['hellip']
$ENTITIES['copy']   = $CH['copy'];   $ENTITIES['reg'] = $CH['reg']
$ENTITIES['trade']  = $CH['trade']
$ENTITIES['deg']    = $CH['deg'];    $ENTITIES['plusmn'] = $CH['plusmn']
$ENTITIES['middot'] = $CH['middot']
$ENTITIES['laquo']  = $CH['laquo'];  $ENTITIES['raquo'] = $CH['raquo']
$ENTITIES['nbsp']   = $CH['nbsp'];  $ENTITIES['acirc'] = $CH['acirc']
$ENTITIES['ocirc']  = $CH['ocirc']; $ENTITIES['ucirc'] = $CH['ucirc']
$ENTITIES['icirc']  = $CH['icirc']; $ENTITIES['acute'] = $CH['acute']

# ------------------------------------------------------- regex fragments
$RX_PRICE      = '(?:' + $CH['euro'] + '\s*)?(\d{1,3},\d{2})'
$RX_PRICE_FIND = '(?:' + $CH['euro'] + '\s*)?\d{1,3},\d{2}'
$RX_NOTE       = '(?i)^(montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag|24\.|25\.|26\.|31\.|silvester|neujahr|ge' + $CH['ouml'] + 'ffnet|geschlossen|reservierung)'
$RX_CODEGROUP  = '^(?:(?:\d{1,2})?[a-n]{1,8}|\d{1,2})$'
$RX_UMLOPEN    = '(?i)([a-z' + $CH['auml'] + $CH['ouml'] + $CH['uuml'] + $CH['sz'] + '])\('
$RX_TRAILDASH  = '[\s' + $CH['ndash'] + $CH['mdash'] + '-]+$'
$RX_H2         = '(?i)<h2[^>]*>(?:<a[^>]*>\s*</a>)?([^<]*)</h2>'

# ------------------------------------------------------- generic helpers

# Applies $Pattern to $Text and lets $Evaluator (a scriptblock that
# receives the regex Match) compute the replacement string. The
# evaluator returns $null to keep the original match untouched.
function Replace-Eval([string]$Text, [string]$Pattern, [scriptblock]$Evaluator) {
  if ($null -eq $Text) { $Text = '' }
  $sb = New-Object System.Text.StringBuilder
  $last = 0
  foreach ($m in [regex]::Matches($Text, $Pattern)) {
    [void]$sb.Append($Text.Substring($last, $m.Index - $last))
    $rep = & $Evaluator $m
    if ($null -eq $rep) { $rep = $m.Value }
    [void]$sb.Append([string]$rep)
    $last = $m.Index + $m.Length
  }
  [void]$sb.Append($Text.Substring($last))
  return $sb.ToString()
}

function Decode-Entities([string]$s) {
  $s = Replace-Eval $s '(?i)&#x([0-9a-f]+);' {
    param($m)
    return [string][char][Convert]::ToInt32($m.Groups[1].Value, 16)
  }
  $s = Replace-Eval $s '&#(\d+);' {
    param($m)
    return [string][char][Convert]::ToInt32($m.Groups[1].Value, 10)
  }
  $s = Replace-Eval $s '&([a-zA-Z][a-zA-Z0-9]*);' {
    param($m)
    $name = $m.Groups[1].Value
    if ($ENTITIES.ContainsKey($name)) { return $ENTITIES[$name] }
    return $null
  }
  return $s
}

function Strip-Scripts([string]$html) {
  $html = [regex]::Replace($html, '(?i)<script[\s\S]*?</script>', '')
  return [regex]::Replace($html, '(?i)<style[\s\S]*?</style>', '')
}

function Get-ContentDiv([string]$html) {
  $m = [regex]::Match((Strip-Scripts $html), '(?i)<div id="content">([\s\S]*?)<div id="sideblock">')
  if ($m.Success) { return $m.Groups[1].Value }
  return ''
}

# Decode entities, strip tags, collapse whitespace -> single clean line.
function Clean([string]$s) {
  $s = Decode-Entities $s
  $s = [regex]::Replace($s, '<[^>]+>', ' ')
  $s = [regex]::Replace($s, '\s+', ' ')
  return $s.Trim()
}

# Split a content segment into its <p> elements, each as clean lines.
function Get-ParaLines([string]$segment) {
  $out = New-Object System.Collections.ArrayList
  foreach ($m in [regex]::Matches($segment, '<p[^>]*>([\s\S]*?)</p>')) {
    $lines = New-Object System.Collections.ArrayList
    foreach ($part in [regex]::Split($m.Groups[1].Value, '(?i)<br\s*/?>')) {
      $c = Clean $part
      if ($c) { [void]$lines.Add($c) }
    }
    if ($lines.Count -gt 0) { [void]$out.Add($lines) }
  }
  return ,$out
}

function Get-FlatParagraphs([string]$html) {
  $paras = Get-ParaLines (Get-ContentDiv $html)
  $lines = New-Object System.Collections.ArrayList
  foreach ($p in $paras) { foreach ($l in $p) { [void]$lines.Add($l) } }
  return ,$lines
}

# --------------------------------------------------------- menu parsing

function Test-HasPrice([string]$line) {
  if ($line.IndexOf($CH['euro'], [System.StringComparison]::Ordinal) -ge 0) { return $true }
  return [regex]::IsMatch($line, '\d,\d{2}\s*$')
}

function Get-Prices([string]$line) {
  $r = New-Object System.Collections.ArrayList
  foreach ($m in [regex]::Matches($line, $RX_PRICE)) { [void]$r.Add($m.Groups[1].Value) }
  return ,$r
}

# A valid allergen/additive code group: letters a-n and/or additive
# digits. Matches "g", "in", "igacf", "2bci", "10" - but not words
# like "piccanti" or "scharf".
function Test-CodeGroup([string]$g) {
  return [regex]::IsMatch($g, $RX_CODEGROUP, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
}

# Extract allergen/additive codes from a text: closed "(2bci)" as
# well as unclosed "(g" groups. Non-code paren groups like
# "(piccanti)" are kept. Returns cleaned text + deduplicated codes.
function Take-Codes([string]$text) {
  $found = New-Object System.Collections.ArrayList
  # 1) mixed group: leading codes followed by a capitalized word,
  #    e.g. "Tortellini(igacf Pistazien)" -> codes "igacf", text "(Pistazien)"
  $text = Replace-Eval $text ('(?i)\(([a-n0-9]{1,10})\s+(?=[A-Z' + $CH['Auml'] + $CH['Ouml'] + $CH['Uuml'] + '])([^)]*)\)') {
    param($m)
    $g = $m.Groups[1].Value
    if (Test-CodeGroup $g) {
      foreach ($c in $g.ToCharArray()) { [void]$found.Add([string]$c) }
      return '(' + $m.Groups[2].Value + ')'
    }
    return $null
  }
  # 2) closed, pure code groups: "(2bci)", "(10)"
  $text = Replace-Eval $text '(?i)\(([^()]{1,10})\)' {
    param($m)
    $g = $m.Groups[1].Value
    if (Test-CodeGroup $g) {
      foreach ($c in $g.ToCharArray()) { [void]$found.Add([string]$c) }
      return ''
    }
    return $null
  }
  # 3) unclosed code groups: "(g", "(igacf" at end of a line
  $text = Replace-Eval $text '(?i)\(([a-n0-9]{1,10})(?=[\s.,;:!)]|$)' {
    param($m)
    $g = $m.Groups[1].Value
    if (Test-CodeGroup $g) {
      foreach ($c in $g.ToCharArray()) { [void]$found.Add([string]$c) }
      return ''
    }
    return $null
  }
  $text = [regex]::Replace($text, $RX_UMLOPEN, '$1 (')
  $text = [regex]::Replace($text, '\s{2,}', ' ')
  $text = [regex]::Replace($text, '\s+([.,;:])', '$1')
  $text = $text.Trim()
  $codes = @($found | Select-Object -Unique)
  return @{ cleaned = $text; codes = $codes }
}

# Create a dish, cleaning the name and extracting trailing codes.
function New-Dish([string]$rawName) {
  $n = [regex]::Replace($rawName, $RX_UMLOPEN, '$1 (')
  $n = [regex]::Replace($n, $RX_TRAILDASH, '')
  $n = $n.Trim()
  $codes = $null
  $m = [regex]::Match($n, '^(.*?)\s*\(([^()]{1,10})\)\s*$')       # closed "(jcde)"
  if ($m.Success -and (Test-CodeGroup $m.Groups[2].Value)) {
    $n = $m.Groups[1].Value.Trim()
    $codes = $m.Groups[2].Value
  } else {
    $m = [regex]::Match($n, '(?i)^(.*?)\s*\(([a-z0-9]{1,8})$')     # unclosed "(g"
    if ($m.Success -and (Test-CodeGroup $m.Groups[2].Value)) {
      $n = $m.Groups[1].Value.Trim()
      $codes = $m.Groups[2].Value
    }
  }
  $dish = [ordered]@{ name = $n; desc = ''; prices = (New-Object System.Collections.ArrayList) }
  if ($codes) { $dish['codes'] = $codes }
  return $dish
}

# Parse one menu paragraph. Walks the <b><i>...</i></b> blocks
# ("bold"), where each bold line is either a dish name, a price line
# for the pending dish, or both; the text following a bold block is
# the description of the most recently named dish.
function Parse-Dishes([string]$html) {
  $dishes = New-Object System.Collections.ArrayList
  $note = New-Object System.Collections.ArrayList
  $state = @{ cur = $null; sizePending = $false }

  $takeLine = {
    param($line)
    if (-not $line) { return }
    if ([regex]::IsMatch($line, ('(?i)^klein\s+gro' + $CH['sz'] + '$'))) { return }   # table header fragment
    if ([regex]::IsMatch($line, ('(?i)^(klein|gro' + $CH['sz'] + ')$'))) { $state['sizePending'] = $true; return }
    if (Test-HasPrice $line) {
      $prices = Get-Prices $line
      $first = [regex]::Match($line, $RX_PRICE_FIND).Index
      if ($first -lt 0) { $first = $line.Length - 1 }
      $pre = Clean ($line.Substring(0, $first))
      $pre = [regex]::Replace($pre, $RX_TRAILDASH, '')
      $pre = $pre.Trim()
      if ($pre) {
        $state['cur'] = New-Dish $pre
        foreach ($p in $prices) { [void]$state['cur']['prices'].Add($p) }
        [void]$dishes.Add($state['cur'])
      } elseif ($state['cur']) {
        foreach ($p in $prices) { [void]$state['cur']['prices'].Add($p) }
      }
      $state['sizePending'] = $false
      return
    }
    if ([regex]::IsMatch($line, $RX_NOTE)) { [void]$note.Add($line); return }
    $state['cur'] = New-Dish $line
    [void]$dishes.Add($state['cur'])
  }

  $pairs = [regex]::Matches($html, '(?i)<b><i>([\s\S]*?)</i>\s*</b>([\s\S]*?)(?=<b><i>|$)')
  if ($pairs.Count -gt 0) {
    foreach ($m in $pairs) {
      $bold = $m.Groups[1].Value
      foreach ($raw in [regex]::Split($bold, '(?i)<br\s*/?>')) { & $takeLine (Clean $raw) }
      $a = Clean $m.Groups[2].Value
      $a = [regex]::Replace($a, $RX_UMLOPEN, '$1 (')
      $a = [regex]::Replace($a, '(?i)\(([a-z0-9]{1,4})$', '($1)')
      if ($a -and $state['cur']) {
        if ($state['cur']['desc']) { $state['cur']['desc'] = $state['cur']['desc'] + ' ' + $a }
        else { $state['cur']['desc'] = $a }
      }
    }
  } else {
    # Paragraphs without bold markup (e.g. "Extra/Sonderwuensche")
    foreach ($raw in [regex]::Split($html, '(?i)<br\s*/?>')) { & $takeLine (Clean $raw) }
  }
  # Codes are mostly written inside the descriptions - pull them
  # out and merge them into the dish's code list.
  foreach ($d in $dishes) {
    if (-not $d['desc']) { continue }
    $tc = Take-Codes $d['desc']
    $d['desc'] = $tc.cleaned
    if ($tc.codes.Count -gt 0) {
      $all = @()
      foreach ($c in ([string]$d['codes']).ToCharArray()) { $all += [string]$c }
      foreach ($c in $tc.codes) { $all += [string]$c }
      $d['codes'] = -join ($all | Select-Object -Unique)
    }
  }
  return @{ dishes = $dishes; note = $note }
}

# Split a menu page into h2 categories, each with its dish paragraphs.
function Parse-MenuPage([string]$html) {
  $content = Get-ContentDiv $html
  $anchors = New-Object System.Collections.ArrayList
  foreach ($m in [regex]::Matches($content, $RX_H2)) {
    $t = (Decode-Entities $m.Groups[1].Value).Trim()
    $t = [regex]::Replace($t, '^Buon Appetito(?=[A-Z(])', 'Buon Appetito ' + $CH['ndash'] + ' ')
    $tc = Take-Codes $t
    $anchor = [ordered]@{ title = $tc.cleaned }
    if ($tc.codes.Count -gt 0) { $anchor['codes'] = -join $tc.codes }
    $anchor['end'] = $m.Index + $m.Length
    [void]$anchors.Add($anchor)
  }
  $categories = New-Object System.Collections.ArrayList
  for ($i = 0; $i -lt $anchors.Count; $i++) {
    $end = $anchors[$i]['end']
    $lit = $content.IndexOf('<h2', $end, [System.StringComparison]::Ordinal)
    if ($lit -eq -1) {
      $seg = $content.Substring($end)
    } else {
      $rel = ([regex]::Match($content.Substring($end), '(?i)<h2[^>]*>')).Index
      $seg = $content.Substring($end, $rel)
    }
    $result = @{ dishes = (New-Object System.Collections.ArrayList); note = (New-Object System.Collections.ArrayList) }
    foreach ($m in [regex]::Matches($seg, '<div class="paragraph">([\s\S]*?)</div>')) {
      $parsed = Parse-Dishes $m.Groups[1].Value
      foreach ($x in $parsed.dishes) { [void]$result.dishes.Add($x) }
      foreach ($x in $parsed.note) { [void]$result.note.Add($x) }
    }
    if ($result.dishes.Count -gt 0 -or $result.note.Count -gt 0) {
      $cat = [ordered]@{ title = $anchors[$i]['title'] }
      if ($anchors[$i].Contains('codes')) { $cat['codes'] = $anchors[$i]['codes'] }
      $cat['dishes'] = $result.dishes
      $cat['note'] = $result.note
      [void]$categories.Add($cat)
    }
  }

  # Accident-proofing: consecutive blocks with IDENTICAL titles (e.g.
  # "Pizze" followed by "Pizze", a split the owner made so the long
  # list starts on a fresh printed page) are merged into one category.
  $merged = New-Object System.Collections.ArrayList
  foreach ($cat in $categories) {
    if ($merged.Count -gt 0 -and $merged[$merged.Count - 1]['title'] -eq $cat['title']) {
      $prev = $merged[$merged.Count - 1]
      foreach ($d in $cat['dishes']) { [void]$prev['dishes'].Add($d) }
      foreach ($n in $cat['note']) { [void]$prev['note'].Add($n) }
      if ($cat.Contains('codes')) {
        $all = @()
        if ($prev.Contains('codes')) { foreach ($c in ([string]$prev['codes']).ToCharArray()) { $all += [string]$c } }
        foreach ($c in ([string]$cat['codes']).ToCharArray()) { $all += [string]$c }
        $prev['codes'] = -join ($all | Select-Object -Unique)
      }
    } else {
      [void]$merged.Add($cat)
    }
  }
  return ,$merged
}

# ----------------------------------------------------------- other pages

function Parse-HomePage([string]$html) {
  $content = Get-ContentDiv $html
  $h2s = New-Object System.Collections.ArrayList
  foreach ($m in [regex]::Matches($content, $RX_H2)) {
    [void]$h2s.Add(@{ title = (Decode-Entities $m.Groups[1].Value).Trim(); start = $m.Index; end = $m.Index + $m.Length })
  }
  # Generic, structure-agnostic model of the root page: every h2 section
  # with all its paragraphs, in document order. The start page of the
  # new site can then mirror the old root page paragraph by paragraph and
  # adapt automatically when the owner rewords or restructures it.
  # Paragraphs before the first h2 become a section with a null title.
  $sections = New-Object System.Collections.ArrayList
  $preEnd = $content.Length
  if ($h2s.Count -gt 0) { $preEnd = $h2s[0]['start'] }
  $preParas = Get-ParaLines $content.Substring(0, $preEnd)
  if ($preParas.Count -gt 0) { [void]$sections.Add([ordered]@{ title = $null; paras = $preParas }) }
  $hours = New-Object System.Collections.ArrayList
  for ($i = 0; $i -lt $h2s.Count; $i++) {
    $segEnd = $content.Length
    if ($i + 1 -lt $h2s.Count) { $segEnd = $h2s[$i + 1]['start'] }
    $seg = $content.Substring($h2s[$i]['end'], $segEnd - $h2s[$i]['end'])
    $paras = Get-ParaLines $seg
    if ([regex]::IsMatch($h2s[$i]['title'], ('(?i)gesch' + $CH['auml'] + 'ftszeiten')) -and $paras.Count -gt 0) {
      $hours = $paras[0]
    }
    [void]$sections.Add([ordered]@{ title = $h2s[$i]['title']; paras = $paras })
  }
  $homeData = [ordered]@{ hours = $hours; sections = $sections; aboutTitle = $null; about = (New-Object System.Collections.ArrayList) }

  # The old sidebar ("Sie finden uns auch auf", Facebook link and the
  # Venetien welcome text) is shown on the start page of the new site.
  # The cookie-consent script paragraph contains no <p>, so it is
  # skipped automatically by Get-ParaLines.
  $side = [regex]::Match((Strip-Scripts $html), '(?i)<div id="sidebar">([\s\S]*?)<div class="clearer">')
  if (-not $side.Success) {
    $side = [regex]::Match((Strip-Scripts $html), '(?i)<div id="sidebar">([\s\S]*)')
  }
  if ($side.Success) {
    $seg = $side.Groups[1].Value
    $t = [regex]::Match($seg, $RX_H2)
    if ($t.Success) { $homeData['aboutTitle'] = (Decode-Entities $t.Groups[1].Value).Trim() }
    foreach ($p in (Get-ParaLines $seg)) { foreach ($l in $p) { [void]$homeData['about'].Add($l) } }
  }
  return $homeData
}

function Parse-Allergy([string]$html) {
  $lines = Get-FlatParagraphs $html
  $allergens = New-Object System.Collections.ArrayList
  $additives = New-Object System.Collections.ArrayList
  $target = $allergens
  foreach ($line in $lines) {
    if ([regex]::IsMatch($line, '(?i)zusatzstoffe')) { $target = $additives; continue }
    if ([regex]::IsMatch($line, '(?i)deklarationspflichtige')) { continue }
    $m = [regex]::Match($line, '(?i)^([a-z])\.{2,}\s*(.+)$')
    if ($m.Success) {
      [void]$target.Add([ordered]@{ key = $m.Groups[1].Value.ToLower(); label = $m.Groups[2].Value })
      continue
    }
    $m = [regex]::Match($line, '^(\d+)\.{2,}\s*(.+)$')
    if ($m.Success) {
      [void]$target.Add([ordered]@{ key = $m.Groups[1].Value; label = $m.Groups[2].Value })
      continue
    }
  }
  return [ordered]@{ allergens = $allergens; additives = $additives }
}

function Parse-Restaurant([string]$html) {
  $lines = Get-FlatParagraphs $html
  $email = $null
  $em = [regex]::Match($html, '(?i)href="mailto:([^"]+)"')
  if ($em.Success) { $email = $em.Groups[1].Value }
  $get = {
    param($pattern)
    foreach ($l in $lines) {
      $m = [regex]::Match($l, $pattern)
      if ($m.Success) { return $m.Groups[1].Value.Trim() }
    }
    return $null
  }
  $rawTel = & $get 'Tel:\s*(.+)$'
  $digits = $null
  if ($rawTel) {
    $digits = [regex]::Replace($rawTel, '\(0\)', '')
    $digits = [regex]::Replace($digits, '[^\d+]', '')
  }
  $street = $null
  foreach ($l in $lines) { if ([regex]::IsMatch($l, '(?i)landstr')) { $street = $l; break } }
  $city = $null
  foreach ($l in $lines) { if ([regex]::IsMatch($l, '^\d{5}\s')) { $city = $l; break } }
  $parts = @()
  if ($street) { $parts += $street }
  if ($city) { $parts += $city }
  $address = $parts -join ', '
  $phoneHref = $null
  if ($digits) { $phoneHref = 'tel:' + $digits }
  $mapsUrl = $null
  if ($address) {
    $mapsUrl = 'https://www.google.com/maps/search/?api=1&query=' + [Uri]::EscapeDataString('Pizzeria Mamma Mia, ' + $address)
  }
  return [ordered]@{
    name = 'Pizzeria Mamma Mia'
    street = $street
    city = $city
    address = $address
    owner = (& $get '(?i)Inh\.\s*(.+)$')
    phone = $rawTel
    phoneHref = $phoneHref
    fax = (& $get 'Fax:\s*(.+)$')
    email = $email
    mapsUrl = $mapsUrl
  }
}

# ------------------------------------------------------------ main flow

$Root = $PSScriptRoot
if ($SourceDir) {
  $OrigDir = $SourceDir
} else {
  $OrigDir = Join-Path $Root 'original-site'
}
if (-not [System.IO.Path]::IsPathRooted($OrigDir)) {
  $OrigDir = Join-Path $Root $OrigDir
}
$TemplateDir = Join-Path $Root 'site-template'
# a bare folder name lands next to the script; a full path (e.g. the
# "destinazione" configured in aggiorna-sito.config.txt) is used as-is
if ([System.IO.Path]::IsPathRooted($OutDirName)) {
  $OutDir = [System.IO.Path]::GetFullPath($OutDirName)
} else {
  $OutDir = Join-Path $Root $OutDirName
}

if (-not (Test-Path (Join-Path $OrigDir 'index.html'))) {
  Write-Host ('ERROR: old site files not found in "' + $OrigDir + '".')
  Write-Host 'Either run download-original.ps1 first, or pass -SourceDir pointing to the old site files.'
  exit 1
}
if (-not (Test-Path (Join-Path $TemplateDir 'index.html'))) {
  Write-Host 'ERROR: site-template not found (expected index.html, styles.css, app.js).'
  exit 1
}

function Read-MirrorPage([string]$rel) {
  # Forward slashes work in Join-Path on Windows and Linux alike;
  # replacing them with backslashes would break on Linux, where
  # "\" is a legal filename character.
  $p = Join-Path $OrigDir $rel
  return [System.IO.File]::ReadAllText($p, $Latin)
}

Write-Host 'Reading pages from original-site ...'
$homeHtml      = Read-MirrorPage 'index.html'
$menuHtml      = Read-MirrorPage 'speisekarte/speise-getraenkekarte/index.html'
$weeklyHtml    = Read-MirrorPage 'speisekarte/wochenkarte/index.html'
$allergyHtml   = Read-MirrorPage 'allergika-hinweis/index.html'
$contactHtml   = Read-MirrorPage 'kontakt.html'
$impressumHtml = Read-MirrorPage 'impressum.html'
# Datenschutzerklaerung (privacy statement): may be absent in older
# mirrors - then the section is simply left empty in the new site.
$privacyHtml = $null
if (Test-Path (Join-Path $OrigDir 'datenschutzerklaerung.html')) {
  $privacyHtml = Read-MirrorPage 'datenschutzerklaerung.html'
}

# Speisekarte PDF download: the link ("Speisekarte PDF") lives on
# the speisekarte overview page. Older mirrors may not have that
# page or the file - then the button is simply not shown.
$menuPdfRel = $null
$menuNavPath = Join-Path $OrigDir 'speisekarte/index.html'
if (Test-Path $menuNavPath) {
  $origPrefix = [System.IO.Path]::GetFullPath($OrigDir)
  if (-not $origPrefix.EndsWith([System.IO.Path]::DirectorySeparatorChar)) {
    $origPrefix += [System.IO.Path]::DirectorySeparatorChar
  }
  $navHtml = [System.IO.File]::ReadAllText($menuNavPath, $Latin)
  $m = [regex]::Match($navHtml, '(?i)href="([^"]+\.pdf)"')
  if ($m.Success) {
    $navDir = Split-Path -Parent $menuNavPath
    $pdfLocal = [System.IO.Path]::GetFullPath((Join-Path $navDir $m.Groups[1].Value))
    if ($pdfLocal.StartsWith($origPrefix, [System.StringComparison]::OrdinalIgnoreCase) -and (Test-Path $pdfLocal)) {
      $menuPdfRel = $pdfLocal.Substring($origPrefix.Length).Replace('\', '/')
    }
  }
}

Write-Host 'Parsing content ...'
$data = [ordered]@{
  scrapedAt = ([DateTime]::UtcNow.ToString('yyyy-MM-dd\THH:mm:ss.fff\Z'))
  source = 'https://www.pizzeria-mammamia.de'
  restaurant = Parse-Restaurant $contactHtml
  home = Parse-HomePage $homeHtml
  menus = [ordered]@{
    main = [ordered]@{ title = 'Speise- & Getr' + $CH['auml'] + 'nkekarte'; categories = Parse-MenuPage $menuHtml }
    weekly = [ordered]@{ title = 'Wochenkarte'; categories = Parse-MenuPage $weeklyHtml }
  }
  allergy = Parse-Allergy $allergyHtml
  contact = Get-FlatParagraphs $contactHtml
  impressum = Get-FlatParagraphs $impressumHtml
  privacy = $(if ($null -ne $privacyHtml) { Get-FlatParagraphs $privacyHtml } else { @() })
}

# Facebook link from the home page (http -> https)
$fb = [regex]::Match((Strip-Scripts $homeHtml), '(?i)href="(http[^"]*facebook[^"]*)"')
$data['restaurant']['facebook'] = if ($fb.Success) { [regex]::Replace($fb.Groups[1].Value, '^http:', 'https:') } else { $null }

Write-Host 'Assembling new-site ...'
if (Test-Path $OutDir) {
  # safety: -OutDirName may now point anywhere on disk, so an
  # existing folder is only deleted when it is empty or
  # recognizable as output of a previous run (data.json + our
  # front-end files); anything else is left alone
  $isEmpty = -not (Get-ChildItem -LiteralPath $OutDir -Force)
  $isOldOutput = (Test-Path (Join-Path $OutDir 'data.json')) -and
    ((Test-Path (Join-Path $OutDir 'app.js')) -or (Test-Path (Join-Path $OutDir 'index.html')))
  if ($isEmpty -or $isOldOutput) {
    Remove-Item $OutDir -Recurse -Force
  } else {
    throw ('ERROR: "' + $OutDir + '" already exists and is not empty. Move its content away or choose another -OutDirName.')
  }
}
New-Item -ItemType Directory -Path $OutDir | Out-Null

# Images referenced by the home page: copy them from the mirror
$imgOutDir = Join-Path $OutDir 'images'
New-Item -ItemType Directory -Path $imgOutDir | Out-Null
$imgDirOrig = Join-Path $OrigDir 'images'
$downloaded = @{}
$imgCount = 0
foreach ($m in [regex]::Matches($homeHtml, '(?:src|href)="(\.{0,2}/)?(images/[^"]+)"')) {
  $img = $m.Groups[2].Value
  if ($downloaded.ContainsKey($img)) { continue }
  $name = Split-Path -Leaf $img
  $srcPath = Join-Path $imgDirOrig $name
  if (Test-Path $srcPath) {
    Copy-Item $srcPath (Join-Path $imgOutDir $name) -Force
    $downloaded[$img] = 'images/' + $name
    $imgCount++
  }
}

# Speisekarte PDF: copy into the new site (new-site/downloads/...)
# and expose the path in data.json; null when absent.
if ($null -ne $menuPdfRel) {
  $pdfOutPath = Join-Path $OutDir $menuPdfRel
  $pdfOutDir = Split-Path -Parent $pdfOutPath
  if (-not (Test-Path $pdfOutDir)) { New-Item -ItemType Directory -Path $pdfOutDir -Force | Out-Null }
  Copy-Item (Join-Path $OrigDir $menuPdfRel) $pdfOutPath -Force
}
$data['menus']['menuPdf'] = $menuPdfRel

# Rotation banner, logo, photo next to the opening hours
$banner = New-Object System.Collections.ArrayList
foreach ($m in [regex]::Matches($homeHtml, 'rotationbanner_img\d+_para2"[\s\S]*?images/(ban[^"]+)')) {
  $n = 'images/' + $m.Groups[1].Value
  if ($downloaded.ContainsKey($n)) { [void]$banner.Add($downloaded[$n]) }
}
$data['home']['banner'] = $banner
if ($downloaded.ContainsKey('images/s2dlogo.jpg')) { $data['home']['logo'] = $downloaded['images/s2dlogo.jpg'] } else { $data['home']['logo'] = $null }
if ($downloaded.ContainsKey('images/p1000811_160.jpg')) { $data['home']['photo'] = $downloaded['images/p1000811_160.jpg'] }
elseif ($downloaded.ContainsKey('images/p1000811.jpg')) { $data['home']['photo'] = $downloaded['images/p1000811.jpg'] }
else { $data['home']['photo'] = $null }
# The old site links the small photo to its full-size original.
if ($downloaded.ContainsKey('images/p1000811.jpg')) { $data['home']['photoFull'] = $downloaded['images/p1000811.jpg'] } else { $data['home']['photoFull'] = $null }

# Template files + data.json
Copy-Item (Join-Path $TemplateDir '*') $OutDir -Force
$json = ConvertTo-Json -InputObject $data -Depth 12
[System.IO.File]::WriteAllText((Join-Path $OutDir 'data.json'), $json, (New-Object System.Text.UTF8Encoding($false)))

# Cache-busting: the web server sends no Cache-Control headers, so after a
# re-upload browsers may keep showing stale copies of the previous upload.
# A per-build version string makes every rebuild look like brand-new files.
$stamp = Get-Date -Format 'yyyyMMddHHmm'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$idxPath = Join-Path $OutDir 'index.html'
$html = [System.IO.File]::ReadAllText($idxPath)
$html = $html -replace '(styles\.css|app\.js)(?=")', ('${1}?v=' + $stamp)
[System.IO.File]::WriteAllText($idxPath, $html, $utf8)
$jsPath = Join-Path $OutDir 'app.js'
$js = [System.IO.File]::ReadAllText($jsPath)
$js = $js -replace "fetch\('data\.json'\)", ("fetch('data.json?v=" + $stamp + "')")
[System.IO.File]::WriteAllText($jsPath, $js, $utf8)
Write-Host ('Version stamp: ' + $stamp)

# Summary
$dishCount = 0
foreach ($c in $data['menus']['main']['categories']) { $dishCount += $c['dishes'].Count }
foreach ($c in $data['menus']['weekly']['categories']) { $dishCount += $c['dishes'].Count }
Write-Host ('Done. ' + $data['menus']['main']['categories'].Count + ' main / ' + $data['menus']['weekly']['categories'].Count + ' weekly categories, ' + $dishCount + ' dishes, ' + $data['home']['banner'].Count + ' banner images, ' + $imgCount + ' image files copied.')
Write-Host ('Output: ' + $OutDir)
