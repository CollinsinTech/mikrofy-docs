# ============================================================================
# Mikrofy Phase 2: Fix Python requests examples + clean up titles
# ============================================================================

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Where-Object { $_.FullName -notlike '*feedback*' -and $_.Name -eq 'index.html' }

$stats = @{
    title_fix = 0
    python_url = 0
    python_auth = 0
    errors = 0
}

Write-Host "Processing $($files.Count) pages..." -ForegroundColor Cyan

foreach ($f in $files) {
    $path = $f.FullName
    $content = [System.IO.File]::ReadAllText($path)
    $changed = $false

    try {
        # --------------------------------------------------------------------
        # FIX TITLES - Remove any mojibake and duplicate suffixes
        # --------------------------------------------------------------------
        # Match titles with duplicate suffix: PageTitle ... Mikrofy Developer Docs ... Mikrofy Developer Docs
        $new = [regex]::Replace($content, '<title>(.*?)\s*[|—-]\s*Mikrofy Developer Docs\s*[|—-]\s*Mikrofy Developer Docs</title>', '<title>$1 - Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.title_fix++ }

        # Match titles with old separator: PageTitle | MikroTik RouterOS Docs
        $new = [regex]::Replace($content, '<title>(.*?)\s*\|\s*MikroTik RouterOS Docs</title>', '<title>$1 - Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.title_fix++ }

        # Match titles with just mojibake suffix: PageTitle  [garbage] Mikrofy Developer Docs
        $new = [regex]::Replace($content, '<title>(.*?)\s*\p{So}{2,}\s*Mikrofy Developer Docs</title>', '<title>$1 - Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.title_fix++ }

        # Generic: any title ending in "Mikrofy Developer Docs - Mikrofy Developer Docs" or similar duplicate
        $new = [regex]::Replace($content, '<title>(.*?)\s*[-—]\s*Mikrofy Developer Docs\s*[-—]\s*Mikrofy Developer Docs</title>', '<title>$1 - Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.title_fix++ }

        # --------------------------------------------------------------------
        # FIX PYTHON REQUESTS EXAMPLES on API pages
        # --------------------------------------------------------------------
        $relPath = $path.Substring($root.Length).TrimStart('\')
        $isApiPage = $relPath -match '(rest-api|routeros-api)' -and $relPath -like '*index.html'

        if ($isApiPage) {
            # Python: ROUTER = "https://192.168.88.1" -> ROUTER = "https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}"
            $new = [regex]::Replace($content, 'ROUTER\s*=\s*"https://192\.168\.88\.1"', 'ROUTER = "https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}"')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.python_url++ }

            # Python: make_session("192.168.88.1", ...) -> make_session("{ROUTER_ID}", ...)
            $new = [regex]::Replace($content, 'make_session\(\s*"192\.168\.88\.1"\s*,', 'make_session("{ROUTER_ID}",')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.python_url++ }

            # Python: AUTH = ("api-user", "password") -> API_KEY = "mf_live_YOUR_KEY"
            $new = [regex]::Replace($content, 'AUTH\s*=\s*\(\s*"[^"]*"\s*,\s*"[^"]*"\s*\)', 'API_KEY = "mf_live_YOUR_KEY"')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.python_auth++ }

            # Python: requests.get(ROUTER + "/rest/...") - keep as is since ROUTER already updated
            # Python: headers with Basic auth -> Bearer token
            $new = [regex]::Replace($content, '"Authorization":\s*"Basic[^"]*"', '"Authorization": "Bearer mf_live_YOUR_KEY"')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.python_auth++ }

            # Python: auth=AUTH -> headers with Bearer
            $new = [regex]::Replace($content, 'auth=AUTH', 'headers={"Authorization": "Bearer " + API_KEY, "Accept": "application/json", "Content-Type": "application/json"}')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.python_auth++ }
        }

        if ($changed) {
            [System.IO.File]::WriteAllText($path, $content)
        }
    }
    catch {
        $stats.errors++
        $errMsg = $_.Exception.Message
        Write-Host ("  ERROR processing " + $relPath + ": " + $errMsg) -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== PHASE 2 SUMMARY ===" -ForegroundColor Cyan
Write-Host ("Title fixes: " + $stats.title_fix)
Write-Host ("Python URL fixes: " + $stats.python_url)
Write-Host ("Python auth fixes: " + $stats.python_auth)
Write-Host ("Errors: " + $stats.errors)
Write-Host "Done."
