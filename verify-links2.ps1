# Verify internal links resolve to existing files (proper path resolution)
$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Select-Object -ExpandProperty FullName

# set of existing file paths (lowercase, full)
$exist = @{}
foreach ($fp in $files) { $exist[$fp.ToLower()] = $true }

function Resolve-Link($baseDir, $u) {
  # baseDir like "a/b" (no leading slash), u like "../../c/d/index.html" or "x/y.html"
  if ($u.StartsWith('/')) { $parts = $u.Substring(1).Split('/') }
  else { $parts = (($baseDir + '/' + $u) -replace '\\','/').Split('/') }
  $out = @()
  foreach ($p in $parts) {
    if ($p -eq '' -or $p -eq '.') { continue }
    if ($p -eq '..') { if ($out.Count) { $out = $out[0..($out.Count-2)] } }
    else { $out += $p }
  }
  return ($out -join '/')
}

$broken = @()
$total = 0
$skipped = 0
foreach ($fp in $files) {
  # skip wget artifact source files (they are not real navigational pages)
  if ([System.IO.Path]::GetFileName($fp) -like '*@*') { continue }
  $rel = $fp.Substring($root.Length).TrimStart("\/")
  $baseDir = [System.IO.Path]::GetDirectoryName($rel)
  $content = [System.IO.File]::ReadAllText($fp)
  foreach ($m in [regex]::Matches($content, '(?:href|src)="([^"]*)"')) {
    $u = $m.Groups[1].Value
    # skip non-navigational
    if ($u -match '^https?://|^//|^mailto:|^tel:|^javascript:|^data:|^#') { $skipped++; continue }
    # strip fragment/query for the file check
    $ufile = $u -split '[?#]' | Select-Object -First 1
    # ignore pure-fragment same-page (already caught by ^#) and empty
    if ($ufile -eq '') { continue }
    $target = Resolve-Link $baseDir $ufile
    $full = $root + '/' + $target
    $total++
    if (-not (Test-Path $full)) {
      $broken += ($rel + ' -> ' + $u + ' (resolves to ' + $target + ')')
    }
  }
}

Write-Host "Total navigational href/src checked: $total"
Write-Host "Skipped (absolute/mailto/fragment): $skipped"
Write-Host "Genuinely broken: $($broken.Count)"
$broken | Select-Object -First 50 | ForEach-Object { Write-Host "  BROKEN: $_" }
