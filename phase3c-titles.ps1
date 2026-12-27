# ============================================================================
# Mikrofy Phase 3c: Restore titles from h1 tags
# ============================================================================

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Where-Object { $_.FullName -notlike '*feedback*' -and $_.Name -eq 'index.html' }

$fixed = 0
$checked = 0

foreach ($f in $files) {
    $path = $f.FullName
    $content = [System.IO.File]::ReadAllText($path)
    $changed = $false

    # Get page title from h1 tag
    $h1m = [regex]::Match($content, '<h1[^>]*>(.*?)</h1>', [System.Text.RegularExpressions.RegexOptions]::Singleline)
    $pageTitle = ''
    if ($h1m.Success) {
        $pageTitle = $h1m.Groups[1].Value
        # Strip HTML tags and entities
        $pageTitle = $pageTitle -replace '<[^>]+>', ''
        $pageTitle = $pageTitle -replace '&amp;', '&'
        $pageTitle = $pageTitle -replace '&lt;', '<'
        $pageTitle = $pageTitle -replace '&gt;', '>'
        $pageTitle = $pageTitle -replace '&quot;', '"'
        $pageTitle = $pageTitle -replace '&#39;', "'"
        $pageTitle = ($pageTitle -replace '\s+', ' ').Trim()
    }

    if ($pageTitle.Length -eq 0) { $pageTitle = 'Mikrofy Developer Docs' }

    # Check current title
    $tm = [regex]::Match($content, '<title>(.*?)</title>')
    $currentTitle = ''
    if ($tm.Success) { $currentTitle = $tm.Groups[1].Value }

    $expectedTitle = $pageTitle + ' - Mikrofy Developer Docs'

    if ($currentTitle -ne $expectedTitle) {
        $newContent = [regex]::Replace($content, '<title>.*?</title>', '<title>' + $expectedTitle + '</title>')
        [System.IO.File]::WriteAllText($path, $newContent)
        $fixed++
        Write-Host ("FIXED: " + $f.FullName.Substring($root.Length) + " => " + $pageTitle) -ForegroundColor Green
    }

    $checked++
}

Write-Host ""
Write-Host ("Checked: " + $checked + " pages")
Write-Host ("Fixed: " + $fixed + " pages")
Write-Host "Done."
