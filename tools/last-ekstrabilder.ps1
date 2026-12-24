# Steg 2 for ekstra bilder: laster ned de VALGTE bildene i data/ekstrabilder/valg.json
#   { "Acer platanoides": { "blad": "File:….jpg", "blomst": "File:….jpg", "frukt": null, "bark": "File:….jpg" } }
# til www/img/ekstra/ (500 px), med fotograf og lisens fra Commons.
# Resultat: data/ekstrabilder/bilder.json. Kjør tools\lag-datafil.ps1 etterpå.
# Bare noen planter:  -Bare "Acer platanoides"   (fra en PowerShell-økt: & .\tools\last-ekstrabilder.ps1 -Bare @('A','B'))
param([string[]]$Bare = @())
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Fremdriftsvisningen gjør nedlastinger svært trege i PowerShell 5.1.
$root = Split-Path -Parent $PSScriptRoot
$UA = @{ 'User-Agent' = 'PlanteApp/1.0 (private educational flashcard app)' }
$dir = Join-Path $root 'www\img\ekstra'
New-Item -ItemType Directory -Force $dir | Out-Null
$valg = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data\ekstrabilder\valg.json') | ConvertFrom-Json
$outFile = Join-Path $root 'data\ekstrabilder\bilder.json'
$result = [ordered]@{}
if (Test-Path $outFile) { (Get-Content -Raw -Encoding UTF8 $outFile | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $result[$_.Name] = @($_.Value) } }
$ORDER = 'blad', 'blomst', 'frukt', 'bark'

function Get-Json($url) {
  for ($i = 0; $i -lt 6; $i++) {
    Start-Sleep -Milliseconds 900
    try { return Invoke-RestMethod -Uri $url -Headers $UA -TimeoutSec 30 } catch { Start-Sleep -Seconds (20 * ($i + 1)) }
  }
  Write-Warning "Feilet: $url"; return $null
}
function Get-FileInfo([string]$file) {
  $j = Get-Json ("https://commons.wikimedia.org/w/api.php?action=query&format=json&prop=imageinfo&iiprop=url|extmetadata|mime&iiurlwidth=500&titles=" + [Uri]::EscapeDataString($file))
  if (-not $j) { return $null }
  $p = $j.query.pages.PSObject.Properties.Value | Select-Object -First 1
  if (-not $p.imageinfo) { return $null }
  $ii = $p.imageinfo[0]; $m = $ii.extmetadata
  $artist = if ($m.Artist) { ($m.Artist.value -replace '<[^>]+>', '').Trim() } else { 'Wikimedia Commons' }
  $na = [regex]::Match($artist, '^No machine-readable author provided\.\s*(.+?)\s+assumed')
  if ($na.Success) { $artist = $na.Groups[1].Value } elseif ($artist -match '^No machine-readable') { $artist = 'Wikimedia Commons' }
  if ($artist.Length -gt 80) { $artist = $artist.Substring(0, 77) + '…' }
  return @{ thumb = $ii.thumburl; filePage = $ii.descriptionurl; artist = $artist
    license = if ($m.LicenseShortName) { $m.LicenseShortName.value } else { '' } }
}

foreach ($prop in $valg.PSObject.Properties) {
  $latin = $prop.Name
  if ($latin -like '_*') { continue }
  if ($Bare.Count -and $Bare -notcontains $latin) { continue }
  $slug = ($latin.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
  $list = @()
  foreach ($t in $ORDER) {
    $file = $prop.Value.$t
    if (-not $file) { continue }
    $old = @($result[$latin]) | Where-Object { $_ -and $_.type -eq $t -and $_.kildefil -eq $file } | Select-Object -First 1
    if ($old -and (Test-Path (Join-Path $root ('www\' + $old.fil)))) { $list += $old; continue }
    $info = Get-FileInfo $file
    if (-not $info -or -not $info.thumb) { Write-Warning "$latin ${t}: fant ikke $file"; continue }
    $name = "$slug-$t.jpg"
    $ok = $false
    for ($i = 0; $i -lt 4 -and -not $ok; $i++) {
      Start-Sleep -Milliseconds 500
      try { Invoke-WebRequest -Uri $info.thumb -Headers $UA -OutFile (Join-Path $dir $name) -TimeoutSec 60 -UseBasicParsing; $ok = $true } catch { Start-Sleep -Seconds (15 * ($i + 1)) }
    }
    if (-not $ok) { Write-Warning "$latin ${t}: nedlasting feilet"; continue }
    $list += [ordered]@{ type = $t; fil = "img/ekstra/$name"; kildefil = $file; filside = $info.filePage; fotograf = $info.artist; lisens = $info.license }
  }
  $result[$latin] = $list
  Write-Host ("{0,-40} {1}" -f $latin, (($list | ForEach-Object { $_.type }) -join ', '))
  [IO.File]::WriteAllText($outFile, ($result | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
}
[IO.File]::WriteAllText($outFile, ($result | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
$s = Get-ChildItem $dir -File | Measure-Object Length -Sum
"Lagret $($result.Count) planter i data/ekstrabilder/bilder.json ($($s.Count) bilder, $([math]::Round($s.Sum / 1MB, 1)) MB)"
