# Generate search-index.json for MikroTik RouterOS Docs offline search
# Scans every HTML file under mikrotikdocs.fyi/, extracts <title> + h1..h6 headings,
# and writes a JSON index used by scripts/site.js.

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$out  = "$root\search-index.json"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Sort-Object FullName

$index = @()

foreach ($f in $files) {
  $rel = $f.FullName.Substring($root.Length).TrimStart("\/")
  # build URL relative to web root; index.html -> directory path
  $dir = [System.IO.Path]::GetDirectoryName($rel)
  $fileName = [System.IO.Path]::GetFileName($rel)
  $dirPart = if ($dir) { ($dir -replace '\\','/') + '/' } else { '' }
  if ($fileName -eq 'index.html') {
    $url = '/' + $dirPart
  } else {
    $url = '/' + $dirPart + $fileName
  }

  $content = [System.IO.File]::ReadAllText($f.FullName)

  # extract title
  $title = ''
  $m = [regex]::Match($content, '<title>(.*?)</title>', [System.Text.RegularExpressions.RegexOptions]::Singleline)
  if ($m.Success) { $title = $m.Groups[1].Value.Trim() }

  # extract headings text (strip tags, unescape common entities)
  $headings = @()
  foreach ($h in @('h1','h2','h3','h4','h5','h6')) {
    $matches = [regex]::Matches($content, "<$h[^>]*>(.*?)</$h>", [System.Text.RegularExpressions.RegexOptions]::Singleline)
    foreach ($mm in $matches) {
      $txt = $mm.Groups[1].Value
      $txt = $txt -replace '<[^>]+>',' '            # drop inner tags (anchor links, badges)
      $txt = $txt -replace '&nbsp;',' ' -replace '&#160;',' '
      $txt = $txt -replace '&amp;','&' -replace '&lt;','<' -replace '&gt;','>'
      $txt = $txt -replace '&quot;','"' -replace '&#39;',"'"
      $txt = ($txt -replace '\s+',' ').Trim()
      if ($txt) { $headings += $txt }
    }
  }

  $index += [pscustomobject]@{ url = $url; title = $title; headings = $headings }
}

# convert to JSON
$json = $index | ConvertTo-Json -Depth 3
[System.IO.File]::WriteAllText($out, $json)
Write-Host "Wrote $out with $($index.Count) pages"
