# Verify internal links resolve to existing files
$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Select-Object -ExpandProperty FullName
$fileSet = @{}
foreach ($fp in $files) { $fileSet[$fp.ToLower()] = $true }

# Build set of existing URLs (relative paths from root)
$urlSet = @{}
foreach ($fp in $files) {
  $rel = $fp.Substring($root.Length).TrimStart("\/")
  $url = "/" + ($rel -replace '\\','/')
  $urlSet[$url.ToLower()] = $true
  # also index.html -> directory
  if ([System.IO.Path]::GetFileName($rel) -eq 'index.html') {
    $dir = [System.IO.Path]::GetDirectoryName($rel)
    $durl = if ($dir) { "/" + ($dir -replace '\\','/') + "/" } else { "/" }
    $urlSet[$durl.ToLower()] = $true
  }
}

$broken = @{}
$checked = 0
$patterns = @(
  'href="([^"]*)"',
  'src="([^"]*)"'
)

foreach ($fp in $files) {
  $content = [System.IO.File]::ReadAllText($fp)
  $baseDir = [System.IO.Path]::GetDirectoryName($fp.Substring($root.Length).TrimStart("\/"))
  foreach ($pat in $patterns) {
    foreach ($m in [regex]::Matches($content, $pat)) {
      $u = $m.Groups[1].Value
      # skip absolute http(s), protocol-relative, mailto, tel, javascript, data, fragment-only
      if ($u -match '^https?://|^//|^mailto:|^tel:|^javascript:|^data:|^#') { continue }
      # skip the og-image / canonical style absolute-root that are metadata only - still check
      # resolve relative to baseDir
      $cand = if ($u.StartsWith('/')) { $u.Substring(1) } else { (($baseDir + '/' + $u) -replace '\\','/') }
      # strip query/fragment
      $cand = $cand -split '[?#]' | Select-Object -First 1
      # normalize: if it's a directory-style url without file, append index.html
      $check = $cand
      if (-not [System.IO.Path]::HasExtension($cand)) { $check = $cand.TrimEnd('/') + '/index.html' }
      $check = $check.ToLower()
      if (-not $urlSet.ContainsKey($check)) {
        $key = ($fp.Substring($root.Length) + ' -> ' + $u)
        $broken[$key] = $true
      }
    }
    $checked++
  }
}

Write-Host "Checked $checked files"
Write-Host "Broken internal links: $($broken.Count)"
$broken.Keys | Select-Object -First 40 | ForEach-Object { Write-Host "  BROKEN: $_" }
