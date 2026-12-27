# Bulk restore script for mikrotikdocs.fyi mirror
# Web root = mikrotikdocs.fyi/
# - Injects site.css + site.js at correct depth-relative paths (works over HTTP + file://)
# - Removes: model-context-docs.js, PostHog analytics, search-tracking, old broken lightbox,
#            cdn-cgi email-decode script, og:image meta (missing file)

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html
Write-Host "Found $($files.Count) HTML files under $root"

$SC = [System.Text.RegularExpressions.RegexOptions]::Singleline
$IC = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase

# Removal patterns (avoid literal single quotes to sidestep PS escaping;
# .*?</script> lazily ends each inline block at its closing tag)
$pModelContext = '<script src="[^"]*?model-context-docs\.js"[^>]*></script>'
$pPosthog = '<script>!function\(t,e\)\{.*?</script>'
$pTrackSearch = '<script>\(function\(\)\{var debounce,.*?</script>'
$pLightbox = '<script>\(function\(\)\{var overlay,content,closeBtn;.*?</script>'
$pCdnCgi = '<script data-cfasync="false" src="[^"]*?cdn-cgi[^"]*?"></script>'
$pOgImage = '<meta property="og:image" content="[^"]*?"\s*/>'

$removedCounts = @{ model=0; posthog=0; tracksearch=0; lightbox=0; cdn=0; ogimage=0 }

foreach ($f in $files) {
  $content = [System.IO.File]::ReadAllText($f.FullName)
  $orig = $content

  # depth-relative prefix to web root (works over HTTP server and file://)
  $rel = $f.FullName.Substring($root.Length).TrimStart("\/")
  $dir = [System.IO.Path]::GetDirectoryName($rel)
  $depth = if ($dir) { ($dir -split '\\' -ne '').Count } else { 0 }
  $prefix = "../" * $depth

  $cssLink = "<link rel=""stylesheet"" href=""${prefix}styles/site.css"">"
  $jsScript = "<script src=""${prefix}scripts/site.js"" defer></script>"

  # 1. removals
  $before = $content
  $content = [regex]::Replace($content, $pModelContext, '', $SC)
  if ($content -ne $before) { $removedCounts.model++ }
  $before = $content
  $content = [regex]::Replace($content, $pPosthog, '', $SC)
  if ($content -ne $before) { $removedCounts.posthog++ }
  $before = $content
  $content = [regex]::Replace($content, $pTrackSearch, '', $SC)
  if ($content -ne $before) { $removedCounts.tracksearch++ }
  $before = $content
  $content = [regex]::Replace($content, $pLightbox, '', $SC)
  if ($content -ne $before) { $removedCounts.lightbox++ }
  $before = $content
  $content = [regex]::Replace($content, $pCdnCgi, '', $SC)
  if ($content -ne $before) { $removedCounts.cdn++ }
  $before = $content
  $content = [regex]::Replace($content, $pOgImage, '', $SC)
  if ($content -ne $before) { $removedCounts.ogimage++ }

  # 2. injections (only if not already present)
  if ($content -notlike '*styles/site.css*') {
    $content = [regex]::Replace($content, '</head>', $cssLink + "`n</head>", $IC)
  }
  if ($content -notlike '*scripts/site.js*') {
    $content = [regex]::Replace($content, '</body>', $jsScript + "`n</body>", $IC)
  }

  if ($content -ne $orig) {
    [System.IO.File]::WriteAllText($f.FullName, $content)
  }
}

Write-Host "Removals: model-context-docs=$($removedCounts.model) posthog=$($removedCounts.posthog) tracksearch=$($removedCounts.tracksearch) lightbox=$($removedCounts.lightbox) cdn=$($removedCounts.cdn) ogimage=$($removedCounts.ogimage)"
Write-Host "Done."
