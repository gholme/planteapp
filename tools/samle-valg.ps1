# Samler svarene fra bildevalget (data/ekstrabilder/valg-del*.json, merker som «blad 3» eller «annet 7»)
# og gjør dem om til filnavn på Commons via kandidater.json. Skriver data/ekstrabilder/valg.json,
# som tools/last-ekstrabilder.ps1 leser.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dir = Join-Path $root 'data\ekstrabilder'
$kand = Get-Content -Raw -Encoding UTF8 (Join-Path $dir 'kandidater.json') | ConvertFrom-Json
$valg = [ordered]@{}; $antall = 0; $feil = 0
foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter 'valg-del*.json' | Sort-Object Name)) {
  $j = Get-Content -Raw -Encoding UTF8 $f.FullName | ConvertFrom-Json
  foreach ($pl in $j.PSObject.Properties) {
    $latin = $pl.Name; $k = $kand.$latin
    if (-not $k) { Write-Warning "$($f.Name): ukjent plante «$latin»"; $feil++; continue }
    $v = [ordered]@{}
    foreach ($t in 'blad', 'blomst', 'frukt', 'bark') {
      $merke = $pl.Value.$t
      if (-not $merke) { continue }
      if ($merke -notmatch '^\s*(\w+)\s+(\d+)\s*$') { Write-Warning "$latin/${t}: rart merke «$merke»"; $feil++; continue }
      $rad = @($k.typer.($Matches[1])); $i = [int]$Matches[2] - 1
      if ($i -lt 0 -or $i -ge $rad.Count -or -not $rad[$i]) { Write-Warning "$latin/${t}: finner ikke «$merke»"; $feil++; continue }
      $v[$t] = $rad[$i].file; $antall++
    }
    if ($pl.Value.merknad) { $v['merknad'] = $pl.Value.merknad }
    $valg[$latin] = $v
  }
}
[IO.File]::WriteAllText((Join-Path $dir 'valg.json'), ($valg | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false))
"$($valg.Count) planter, $antall bilder valgt, $feil feil -> data\ekstrabilder\valg.json"
