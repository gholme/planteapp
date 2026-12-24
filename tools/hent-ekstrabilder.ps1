# Steg 1 for ekstra bilder: finner KANDIDATER (blad, blomst, frukt, bark) på Wikimedia Commons
# for hver plante og laster ned små forhåndsvisninger + et kontaktark per plante.
#   - Kategorier: «Category:<latin> (leaves)» o.l. under plantens Commons-kategori,
#     ellers søk etter filnavn med f.eks. «leaf» i plantens kategori.
#   - Resultat: data/ekstrabilder/kandidater.json  og  <Ut>\<nr>-<slug>.jpg (kontaktark)
# Utvalget gjøres etterpå (agenter/manuelt) i data/ekstrabilder/valg.json, og steg 2
# (tools/last-ekstrabilder.ps1) laster ned de valgte bildene til www/img/ekstra/.
param([string]$Ut = "$env:TEMP\planteapp-kandidater", [string[]]$Bare = @(), [int]$PerType = 6)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Fremdriftsvisningen gjør nedlastinger svært trege i PowerShell 5.1.
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$UA = @{ 'User-Agent' = 'PlanteApp/1.0 (private educational flashcard app)' }
$planter = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data\planter.json') | ConvertFrom-Json
$dataDir = Join-Path $root 'data\ekstrabilder'
New-Item -ItemType Directory -Force $dataDir, $Ut | Out-Null
$outFile = Join-Path $dataDir 'kandidater.json'
$result = [ordered]@{}
if (Test-Path $outFile) { (Get-Content -Raw -Encoding UTF8 $outFile | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $result[$_.Name] = $_.Value } }

$BILDETYPER = [ordered]@{
  blad   = @{ kat = '\b(leaves|leaf|foliage)\b';                tit = 'leaf|leaves|foliage|blatt|bl(ä|a)tter|blad' }
  blomst = @{ kat = '\b(flowers?|inflorescences?|in flower)\b'; tit = 'flower|blossom|bloom|bl(ü|u)te|blomst' }
  frukt  = @{ kat = '\b(fruits?|berries|cones|seeds)\b';        tit = 'fruit|berr(y|ies)|cone|frucht|samara|seeds' }
  bark   = @{ kat = '\b(bark|trunks?|in winter)\b';             tit = 'bark|trunk|rinde|stem|winter' }
}
# Tegninger, herbarieark, skanner o.l. er ikke bilder av levende planter.
$BAD = 'herbar|illustrat|drawing|scan|plate|k(ö|o)hler|thom(é|e)|flora_|flora |stamp|map|diagram|museum|specimen|botanical|engraving|lithograph|painting|\bsem\b|microscop|pollen|seedling|logo|icon'

# Rolig tempo: Wikimedia avviser for mange forespørsler («too many requests»).
function Get-Json($url) {
  for ($i = 0; $i -lt 6; $i++) {
    Start-Sleep -Milliseconds 350
    try { return Invoke-RestMethod -Uri $url -Headers $UA -TimeoutSec 30 } catch { Start-Sleep -Seconds (20 * ($i + 1)) }
  }
  Write-Warning "Feilet: $url"; return $null
}
function Api($q) { Get-Json ("https://commons.wikimedia.org/w/api.php?format=json&action=query&" + $q) }
function Enc($s) { [Uri]::EscapeDataString($s) }
function CatExists($name) {
  $j = Api "prop=categoryinfo&titles=$(Enc "Category:$name")"
  if (-not $j) { return $false }
  $p = $j.query.pages.PSObject.Properties.Value | Select-Object -First 1
  return [bool]($p.categoryinfo -and ($p.categoryinfo.size -gt 0))
}
function Subcats($cat) {
  $j = Api "list=categorymembers&cmtype=subcat&cmlimit=300&cmtitle=$(Enc "Category:$cat")"
  if (-not $j) { return @() }
  return @($j.query.categorymembers | ForEach-Object { $_.title -replace '^Category:', '' })
}
function FilesIn($cat, $n = 40) {
  $j = Api "list=categorymembers&cmtype=file&cmlimit=$n&cmtitle=$(Enc "Category:$cat")"
  if (-not $j) { return @() }
  return @($j.query.categorymembers.title)
}
function SearchFiles($cat, $tit) {
  $words = ($tit -replace '\(.*?\)', '' -replace '[|\\]', ' ' -replace '\s+', ' ').Trim().Split(' ') | Where-Object { $_.Length -gt 3 } | Select-Object -First 4
  $q = 'incategory:"' + $cat + '" filemime:image/jpeg (' + (($words | ForEach-Object { "intitle:$_" }) -join ' OR ') + ')'
  $j = Api "list=search&srnamespace=6&srlimit=30&srsearch=$(Enc $q)"
  if (-not $j) { return @() }
  return @($j.query.search.title)
}
function Infos($files) {
  $out = @()
  for ($k = 0; $k -lt $files.Count; $k += 40) {
    $chunk = $files[$k..([Math]::Min($k + 40, $files.Count) - 1)]
    $j = Api "prop=imageinfo&iiprop=url|size|mime&iiurlwidth=330&titles=$(Enc ($chunk -join '|'))"
    if (-not $j) { continue }
    foreach ($p in $j.query.pages.PSObject.Properties.Value) {
      if (-not $p.imageinfo) { continue }
      $ii = $p.imageinfo[0]
      if ($ii.mime -ne 'image/jpeg' -or $ii.width -lt 800 -or $ii.height -lt 600) { continue }
      $out += [pscustomobject]@{ file = $p.title; thumb = $ii.thumburl; w = $ii.width; h = $ii.height }
    }
  }
  return $out
}
# Navn å prøve som Commons-kategori: helt navn, uten sort/parentes, art, slekt.
function CatNames($latin) {
  $a = $latin -replace '\s*\(.*?\)', ''
  $noCult = ($a -replace "'[^']*'", '').Trim() -replace '\s+', ' '
  $w = ($noCult -replace '×\s*', '× ').Split(' ', [StringSplitOptions]::RemoveEmptyEntries)
  $c = @($a.Trim(), $noCult)
  if ($w.Count -ge 3 -and $w[1] -eq '×') { $c += "$($w[0]) × $($w[2])"; $c += "$($w[0]) x $($w[2])" }
  elseif ($w.Count -ge 2) { $c += "$($w[0]) $($w[1])" }
  $c += $w[0]
  return $c | Select-Object -Unique
}

$nr = 0
foreach ($p in $planter) {
  $nr++
  $latin = $p.latin
  if ($Bare.Count -and $Bare -notcontains $latin) { continue }
  if (-not $Bare.Count -and $result.Contains($latin)) { continue }
  $cat = $null
  foreach ($c in (CatNames $latin)) { if (CatExists $c) { $cat = $c; break } }
  if (-not $cat) { Write-Host ("{0,3} INGEN KATEGORI  {1}" -f $nr, $latin); $result[$latin] = [ordered]@{ kategori = $null; typer = @{} }; continue }
  $subs = Subcats $cat
  $typer = [ordered]@{}
  foreach ($t in $BILDETYPER.Keys) {
    if ($t -eq 'bark' -and $p.gruppe -in @('Stauder')) { continue }
    $files = @()
    $hits = @($subs | Where-Object { $_ -match $BILDETYPER[$t].kat -and $_ -notmatch 'illustrat|herbar|drawing' })
    foreach ($s in $hits) {
      $files += FilesIn $s
      if ($files.Count -lt 6) { foreach ($s2 in (Subcats $s | Select-Object -First 5)) { $files += FilesIn $s2 20 } }
      if ($files.Count -ge 40) { break }
    }
    if ($files.Count -lt 3) { $files += SearchFiles $cat $BILDETYPER[$t].tit }
    $files = @($files | Where-Object { $_ -notmatch $BAD } | Select-Object -Unique)
    if (-not $files.Count) { continue }
    # Størst oppløsning først blant de første 40; ta de beste $PerType.
    $inf = Infos ($files | Select-Object -First 40) | Sort-Object { - [Math]::Min($_.w, 3000) } | Select-Object -First $PerType
    if ($inf) { $typer[$t] = @($inf) }
  }
  # Ingen typede treff: ta vanlige fotografier fra kategorien (og sorts-underkategorier) som «annet».
  # Den som velger, sorterer dem etterpå i blad, blomst, frukt og bark.
  if (-not $typer.Count) {
    $files = @(FilesIn $cat 80)
    foreach ($s in ($subs | Where-Object { $_ -notmatch 'illustrat|herbar|drawing|map' } | Select-Object -First 6)) { if ($files.Count -ge 80) { break }; $files += FilesIn $s 20 }
    $files = @($files | Where-Object { $_ -notmatch $BAD } | Select-Object -Unique)
    if ($files.Count) {
      $inf = Infos ($files | Select-Object -First 80) | Sort-Object { - [Math]::Min($_.w, 3000) } | Select-Object -First 12
      if ($inf) { $typer['annet'] = @($inf) }
    }
  }
  $result[$latin] = [ordered]@{ kategori = $cat; typer = $typer }
  Write-Host ("{0,3} {1,-40} {2}  [{3}]" -f $nr, $latin, $cat, ((@($typer.Keys) | ForEach-Object { "$_ $(@($typer[$_]).Count)" }) -join ', '))
  [IO.File]::WriteAllText($outFile, ($result | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding $false))
  Start-Sleep -Milliseconds 300
}
[IO.File]::WriteAllText($outFile, ($result | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding $false))

# Kontaktark per plante: én rad per type, kandidatene nummerert (blad 1, blad 2 …).
$font = New-Object System.Drawing.Font 'Segoe UI', 11, ([System.Drawing.FontStyle]::Bold)
$small = New-Object System.Drawing.Font 'Segoe UI', 10
$cell = 240; $lab = 22
# Les resultatet på nytt fra fil, så alle oppføringer har samme form (PSCustomObject).
$fra = Get-Content -Raw -Encoding UTF8 $outFile | ConvertFrom-Json
$result = @{}; $fra.PSObject.Properties | ForEach-Object { $result[$_.Name] = $_.Value }
$nr = 0
foreach ($p in $planter) {
  $nr++
  if ($Bare.Count -and $Bare -notcontains $p.latin) { continue }
  $r = $result[$p.latin]; if (-not $r -or -not $r.typer) { continue }
  $types = @($r.typer.PSObject.Properties | Where-Object { $_.MemberType -eq 'NoteProperty' })
  if (-not $types.Count) { continue }
  $slug = ($p.latin.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
  $sheet = Join-Path $Ut ('{0:D3}-{1}.jpg' -f $nr, $slug)
  if (Test-Path $sheet) { continue }
  $bmp = New-Object System.Drawing.Bitmap ($PerType * $cell + 90), (30 + $types.Count * ($cell + $lab))
  $g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::White)
  $g.DrawString("$nr. $($p.latin) – $($p.norsk)   (Commons: $($r.kategori))", $font, [System.Drawing.Brushes]::Black, 6, 4)
  $row = 0
  foreach ($t in $types) {
    $y = 30 + $row * ($cell + $lab)
    $g.DrawString($t.Name, $font, [System.Drawing.Brushes]::DarkGreen, 4, $y + $cell / 2)
    $k = 0
    foreach ($c in @($t.Value)) {
      $k++; $x = 90 + ($k - 1) * $cell
      try {
        $tmp = Join-Path $env:TEMP "pa-kand.jpg"
        $ok = $false
        for ($i = 0; $i -lt 3 -and -not $ok -and $c.thumb; $i++) {
          Start-Sleep -Milliseconds 150
          try { Invoke-WebRequest -Uri $c.thumb -Headers $UA -OutFile $tmp -TimeoutSec 60 -UseBasicParsing; $ok = $true } catch { Start-Sleep -Seconds (5 * ($i + 1)) }
        }
        if (-not $ok) { throw 'nedlasting feilet' }
        $im = [System.Drawing.Image]::FromFile($tmp)
        $sc = [Math]::Min(($cell - 6) / $im.Width, ($cell - 6) / $im.Height)
        $g.DrawImage($im, [int]($x + 3), [int]($y + 3), [int]($im.Width * $sc), [int]($im.Height * $sc)); $im.Dispose()
      } catch { $g.FillRectangle([System.Drawing.Brushes]::MistyRose, $x + 3, $y + 3, $cell - 6, $cell - 6) }
      $g.DrawString("$($t.Name) $k", $small, [System.Drawing.Brushes]::Black, $x + 3, $y + $cell)
    }
    $row++
  }
  $g.Dispose(); $bmp.Save($sheet, [System.Drawing.Imaging.ImageFormat]::Jpeg); $bmp.Dispose()
}
"Kandidater: $outFile  Kontaktark: $Ut"
