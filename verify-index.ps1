$j = Get-Content -Raw 'C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi\search-index.json' | ConvertFrom-Json
Write-Host "entries: $($j.Count)"
$j | Where-Object { $_.url -in @('/','/about/','/getting-started/cloud-hosted-router-chr/installing-on-aws/') } | ForEach-Object {
  Write-Host ("url=" + $_.url + " title=" + $_.title + " h=" + $_.headings.Count)
}
$bad = $j | Where-Object { $_.url -notlike '/*' }
Write-Host ("urls without leading slash: " + $bad.Count)
