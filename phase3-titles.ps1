# ============================================================================
# Mikrofy Phase 3: Final title cleanup - simple approach, no special chars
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

        # Check if title needs fixing (contains "Mikrofy Developer Docs" more than once, or has mojibake)
        $needsFix = $false
        if ($title -like '*Mikrofy Developer Docs*Mikrofy Developer Docs*') { $needsFix = $true }
        if ($title -like '*MikroTik RouterOS Docs*') { $needsFix = $true }

        if ($needsFix) {
            # Extract page title: everything before the first separator
            # Separators can be: ' - ', ' — ', ' | ', '  â€" ', '  - '
            $pageTitle = $title
            # Try splitting on common separators
            foreach ($sep in ' - ', ' — ', ' | ', '  - ', '   -') {
                if ($pageTitle.Contains($sep)) {
                    $parts = $pageTitle.Split($sep, 2)
                    $pageTitle = $parts[0].Trim()
                    break
                }
            }
            # If still contains "Mikrofy Developer Docs", strip it
            if ($pageTitle.Contains('Mikrofy Developer Docs')) {
                $idx = $pageTitle.IndexOf('Mikrofy Developer Docs')
                $pageTitle = $pageTitle.Substring(0, $idx).Trim()
            }
            # If empty, use a default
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
