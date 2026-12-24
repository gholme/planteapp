# Lager data/ekstrabilder/oversikt.html: én rad per plante med hovedbildet og de valgte ekstra bildene,
# så en voksen raskt kan se over at bildene viser riktig plante. Åpnes lokalt i nettleseren.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$t = [IO.File]::ReadAllText((Join-Path $root 'www\planter-data.js'), [Text.Encoding]::UTF8)
$json = $t.Substring($t.IndexOf('[')); $json = $json.Substring(0, $json.LastIndexOf(']') + 1)
$planter = $json | ConvertFrom-Json
$valgDir = Join-Path $root 'data\ekstrabilder'
$merk = @{}
Get-ChildItem -LiteralPath $valgDir -Filter 'valg-del*.json' | ForEach-Object {
  (Get-Content -Raw -Encoding UTF8 $_.FullName | ConvertFrom-Json).PSObject.Properties | ForEach-Object { if ($_.Value.merknad) { $merk[$_.Name] = $_.Value.merknad } }
}
function ConvertTo-Html5($s) { [Net.WebUtility]::HtmlEncode([string]$s) }
$TYPER = [ordered]@{ blad = 'Blad'; blomst = 'Blomst'; frukt = 'Frukt'; bark = 'Bark' }
$rows = New-Object Text.StringBuilder
$nMed = 0; $nBilder = 0
foreach ($p in $planter) {
  $ex = @($p.ekstra | Where-Object { $_ })
  if ($ex.Count) { $nMed++; $nBilder += $ex.Count }
  $cells = '<td class="main">' + $(if ($p.bilde) { "<img src=""../../www/$($p.bilde.fil)"" loading=""lazy"">" } else { '' }) + '<span>Hovedbilde</span></td>'
  foreach ($k in $TYPER.Keys) {
    $e = $ex | Where-Object { $_.type -eq $k } | Select-Object -First 1
    if ($e) { $cells += "<td><a href=""$(ConvertTo-Html5 $e.filside)"" target=""_blank""><img src=""../../www/$($e.fil)"" loading=""lazy""></a><span>$($TYPER[$k])</span></td>" }
    else { $cells += "<td class=""tom""><span>$($TYPER[$k])</span>–</td>" }
  }
  $m = if ($merk[$p.latin]) { "<div class=""merk"">$(ConvertTo-Html5 $merk[$p.latin])</div>" } else { '' }
  [void]$rows.Append("<tr$(if (-not $ex.Count) { ' class="ingen"' })><th><b>$(ConvertTo-Html5 $p.norsk)</b><i>$(ConvertTo-Html5 $p.latin)</i><small>$(ConvertTo-Html5 $p.gruppe)</small>$m</th>$cells</tr>`n")
}
$html = @"
<!DOCTYPE html><html lang="nb"><head><meta charset="utf-8"><title>Ekstra bilder – oversikt</title>
<style>
body{font-family:Segoe UI,Arial,sans-serif;margin:16px;color:#222}
h1{font-size:20px;margin:0 0 4px} p{margin:0 0 12px;color:#555}
table{border-collapse:collapse} tr{border-top:1px solid #ddd} tr.ingen{background:#fff4f4}
th{text-align:left;vertical-align:top;padding:8px 10px 8px 0;width:200px;font-weight:normal}
th b{display:block;font-size:16px} th i{display:block;color:#555} th small{color:#888}
.merk{margin-top:6px;font-size:12px;color:#8a5a00;background:#fff6dc;padding:4px 6px;border-radius:4px}
td{padding:6px;vertical-align:top;text-align:center;font-size:12px;color:#666}
td img{width:150px;height:112px;object-fit:cover;display:block;border-radius:4px;margin-bottom:2px}
td.main img{outline:3px solid #2e7d32} td.tom{width:150px;color:#bbb}
td span{display:block}
</style></head><body>
<h1>Ekstra bilder – oversikt</h1>
<p>$nBilder ekstra bilder for $nMed av $($planter.Count) planter. Grønn ramme = hovedbildet appen har fra før. Trykk på et bilde for å se det på Wikimedia Commons. Rosa rad = ingen ekstra bilder.</p>
<table>
$($rows.ToString())</table></body></html>
"@
$out = Join-Path $valgDir 'oversikt.html'
[IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding $false))
"Skrev $out ($nBilder bilder, $nMed planter)"
