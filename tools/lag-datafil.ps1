# Lager www/planter-data.js fra data/planter.json (+ bildeinfo fra data/bilder.json),
# og www/img/filer.json (liste over bilder som lagres for bruk uten nett).
# Kjør på nytt hvis du endrer data:  powershell -File tools\lag-datafil.ps1
$root = Split-Path -Parent $PSScriptRoot
$data = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'data\planter.json') | ConvertFrom-Json
$bilder = @{}
$bf = Join-Path $root 'data\bilder.json'
if (Test-Path $bf) {
  (Get-Content -Raw -Encoding UTF8 $bf | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $bilder[$_.Name] = $_.Value }
}
$infoMap = @{}
$inf = Join-Path $root 'data\planteinfo.json'
if (Test-Path $inf) {
  (Get-Content -Raw -Encoding UTF8 $inf | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $infoMap[$_.Name] = $_.Value }
}
$sjekkMap = @{}
$sf = Join-Path $root 'data\sjekkliste.json'
if (Test-Path $sf) {
  (Get-Content -Raw -Encoding UTF8 $sf | ConvertFrom-Json).PSObject.Properties | Where-Object { $_.Name -notlike '_*' } | ForEach-Object { $sjekkMap[$_.Name] = @($_.Value) }
  foreach ($k in $sjekkMap.Keys) { if (-not ($data | Where-Object { $_.latin -eq $k })) { Write-Warning "sjekkliste.json: fant ikke '$k' i planter.json" } }
}
$ekstraMap = @{}
$ef = Join-Path $root 'data\ekstrabilder\bilder.json'
if (Test-Path $ef) {
  (Get-Content -Raw -Encoding UTF8 $ef | ConvertFrom-Json).PSObject.Properties | ForEach-Object {
    $ekstraMap[$_.Name] = @($_.Value | Where-Object { $_ -and (Test-Path (Join-Path $root ('www\' + $_.fil))) } |
      ForEach-Object { [ordered]@{ type = $_.type; fil = $_.fil; fotograf = $_.fotograf; lisens = $_.lisens; filside = $_.filside } })
  }
}
$i = 0; $files = New-Object System.Collections.Generic.List[string]
$list = foreach ($p in $data) {
  $i++
  $o = [ordered]@{
    id      = ('p{0:D3}' -f $i)
    gruppe  = $p.gruppe
    latin   = $p.latin
    norsk   = $p.norsk
    sorter  = @($p.sorter)
    status  = $p.status
    merknad = $p.merknad
  }
  $b = $bilder[$p.latin]
  if ($b -and (Test-Path (Join-Path $root ('www\' + $b.fil)))) {
    $o.bilde = [ordered]@{ fil = $b.fil; fotograf = $b.fotograf; lisens = $b.lisens; filside = $b.filside }
    if (-not $files.Contains($b.fil)) { $files.Add($b.fil) }
  }
  if ($infoMap.ContainsKey($p.latin)) { $o.info = $infoMap[$p.latin] }
  if ($sjekkMap.ContainsKey($p.latin)) { $o.sjekk = $sjekkMap[$p.latin] }
  if ($ekstraMap.ContainsKey($p.latin) -and $ekstraMap[$p.latin].Count) { $o.ekstra = @($ekstraMap[$p.latin]) }
  $o
}
$utf8 = New-Object System.Text.UTF8Encoding $false
$json = ConvertTo-Json -InputObject @($list) -Depth 10 -Compress
$out = "/* Generert av tools/lag-datafil.ps1 - original planteliste */`nwindow.PLANTER_ORIGINAL = $json;`n"
[System.IO.File]::WriteAllText((Join-Path $root 'www\planter-data.js'), $out, $utf8)
New-Item -ItemType Directory -Force (Join-Path $root 'www\img') | Out-Null
[System.IO.File]::WriteAllText((Join-Path $root 'www\img\filer.json'), (ConvertTo-Json -InputObject @($files) -Compress), $utf8)
"Skrev $i planter ($($files.Count) med bilde, $(@($list | Where-Object { $_.info }).Count) med planteinfo, $(@($list | Where-Object { $_.sjekk }).Count) til sjekk) til www/planter-data.js"
