# ============================================================================
# Mikrofy Phase 3b: Fix titles properly - only split before site suffix
# ============================================================================

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Where-Object { $_.FullName -notlike '*feedback*' -and $_.Name -eq 'index.html' }

$fixed = 0
$checked = 0

foreach ($f in $files) {
    $path = $f.FullName
    $content = [System.IO.File]::ReadAllText($path)
    $changed = $false

    $m = [regex]::Match($content, '<title>(.*?)</title>')
    if ($m.Success) {
        $title = $m.Groups[1].Value
        $checked++

        # Check if title needs fixing
        $needsFix = $false
        if ($title -like '*Mikrofy Developer Docs*Mikrofy Developer Docs*') { $needsFix = $true }
        if ($title -like '*MikroTik RouterOS Docs*') { $needsFix = $true }

        if ($needsFix) {
            # Extract page title: everything before the site suffix
            # Suffixes: " - Mikrofy Developer Docs", " — Mikrofy Developer Docs",
            # " | MikroTik RouterOS Docs", "  â€” Mikrofy Developer Docs"
            $pageTitle = $title

            # Try to split on " - Mikrofy Developer Docs"
            if ($pageTitle.Contains(' - Mikrofy Developer Docs')) {
                $idx = $pageTitle.IndexOf(' - Mikrofy Developer Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # Try " — Mikrofy Developer Docs" (em-dash)
            elseif ($pageTitle.Contains(' — Mikrofy Developer Docs')) {
                $idx = $pageTitle.IndexOf(' — Mikrofy Developer Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # Try " | MikroTik RouterOS Docs"
            elseif ($pageTitle.Contains(' | MikroTik RouterOS Docs')) {
                $idx = $pageTitle.IndexOf(' | MikroTik RouterOS Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # Try "  - Mikrofy Developer Docs" (double space)
            elseif ($pageTitle.Contains('  - Mikrofy Developer Docs')) {
                $idx = $pageTitle.IndexOf('  - Mikrofy Developer Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # If still contains "Mikrofy Developer Docs", strip from there
            if ($pageTitle.Contains('Mikrofy Developer Docs')) {
                $idx = $pageTitle.IndexOf('Mikrofy Developer Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # If empty, use default
            if ($pageTitle.Length -eq 0) { $pageTitle = 'Mikrofy Developer Docs' }

            $newTitle = '<title>' + $pageTitle + ' - Mikrofy Developer Docs</title>'
            $newContent = [regex]::Replace($content, '<title>.*?</title>', $newTitle)
            [System.IO.File]::WriteAllText($path, $newContent)
            $fixed++
            Write-Host ("FIXED: " + $f.FullName.Substring($root.Length) + " => " + $pageTitle) -ForegroundColor Green
        }
    }
}

Write-Host ""
Write-Host ("Checked: " + $checked + " pages")
Write-Host ("Fixed: " + $fixed + " pages")
Write-Host "Done."
