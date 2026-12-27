# ============================================================================
# Mikrofy Rebranding & API Rewrite Script
# Transforms mikrotikdocs.fyi mirror into Mikrofy Developer Docs portal
# ============================================================================

$root = "C:\Users\USER\Desktop\mikrotikdocs\mikrotikdocs.fyi"
$files = Get-ChildItem -Recurse -File $root -Filter *.html | Where-Object { $_.FullName -notlike '*feedback*' -and $_.Name -eq 'index.html' }

$stats = @{
    branding = 0
    api_urls = 0
    api_auth = 0
    errors = 0
}

Write-Host "Found $($files.Count) HTML pages to process" -ForegroundColor Cyan

foreach ($f in $files) {
    $path = $f.FullName
    $content = [System.IO.File]::ReadAllText($path)
    $orig = $content
    $changed = $false

    try {
        # --------------------------------------------------------------------
        # PHASE 1: BRANDING - Apply to ALL pages
        # --------------------------------------------------------------------

        # 1a. Title: <title>X | MikroTik RouterOS Docs</title> → <title>X — Mikrofy Developer Docs</title>
        $new = [regex]::Replace($content, '<title>(.*?)\s*\|\s*MikroTik RouterOS Docs</title>', '<title>$1 — Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # Fix any leftover mangled title from partial previous runs
        $new = [regex]::Replace($content, '<title>(.*?)\s*�\?".*\s*— Mikrofy Developer Docs</title>', '<title>$1 — Mikrofy Developer Docs</title>')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1b. Domain: https://mikrotikdocs.fyi → https://www.mikrofy.net (in meta tags, og:url, etc.)
        $new = $content -replace 'https://mikrotikdocs\.fyi', 'https://www.mikrofy.net'
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1c. Domain bare: mikrotikdocs.fyi → mikrofy.net (avoid breaking relative hrefs)
        # Only replace in contexts that are clearly absolute URLs or meta content
        $new = [regex]::Replace($content, '(?<=href="|content="|src=")mikrotikdocs\.fyi(?="/)', 'mikrofy.net')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1d. Site title in header: MikroTik RouterOS Docs → Mikrofy Developer Docs
        # Only in the visible site-title span (translate="no")
        $new = [regex]::Replace($content, '(<span[^>]*translate="no"[^>]*>)\s*MikroTik RouterOS Docs\s*(</span>)', '${1}Mikrofy Developer Docs${2}')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1e. Meta description
        $new = [regex]::Replace($content, '(<meta name="description" content=")Verified, step-by-step network configuration guides for MikroTik RouterOS(")', '${1}Verified, step-by-step network configuration guides for MikroTik RouterOS via the Mikrofy cloud API.${2}')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1f. Meta keywords
        $new = [regex]::Replace($content, '(<meta name="keywords" content=")mikrotik, routeros, networking, router, firewall, vpn, vlan, documentation(")', '${1}mikrofy, mikrotik, routeros, networking, router, firewall, vpn, vlan, cloud-api, developer-docs${2}')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1g. og:site_name
        $new = [regex]::Replace($content, '(<meta property="og:site_name" content=")MikroTik RouterOS Docs(")', '${1}Mikrofy Developer Docs${2}')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1h. Header site title link: href="index.html" → href="https://mikrofy.net" (only for site-title links)
        $new = [regex]::Replace($content, '(<a href=")index\.html(" class="site-title[^>]*>)', '${1}https://mikrofy.net${2}')
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # 1i. Logo alt text
        $new = $content -replace 'alt src=', 'alt="Mikrofy" src='
        if ($new -ne $content) { $content = $new; $changed = $true; $stats.branding++ }

        # --------------------------------------------------------------------
        # PHASE 2: API URL REWRITING - Only for API-related pages
        # --------------------------------------------------------------------
        $relPath = $path.Substring($root.Length).TrimStart('\')
        $isApiPage = $relPath -match '(rest-api|routeros-api|winbox-webfig)' -and $relPath -like '*index.html'

        if ($isApiPage) {
            # 2a. https://192.168.88.1/rest/<menu-path> → https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}/<menu-path>
            # Match the URL in both span content and data-code attributes
            $new = [regex]::Replace($content, 'https://192\.168\.88\.1/rest/', 'https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}/')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_urls++ }

            # 2b. https://<router-ip>/rest/<menu-path> → https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}/<menu-path>
            $new = [regex]::Replace($content, 'https://&#x3C;router-ip&gt;/rest/', 'https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}/')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_urls++ }

            # 2c. http://<router-ip> → https://api.mikrofy.net/api/v1/routers/{ROUTER_ID} (winbox-webfig)
            $new = [regex]::Replace($content, 'http://&#x3C;router-ip&gt;', 'https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_urls++ }

            # 2d. https://<router-ip> → https://api.mikrofy.net/api/v1/routers/{ROUTER_ID} (winbox-webfig)
            $new = [regex]::Replace($content, 'https://&#x3C;router-ip&gt;', 'https://api.mikrofy.net/api/v1/routers/{ROUTER_ID}')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_urls++ }

            # 2e. -u admin:password → -H "Authorization: Bearer mf_live_YOUR_KEY"
            $new = [regex]::Replace($content, '\-u admin:password', '-H "Authorization: Bearer mf_live_YOUR_KEY"')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_auth++ }

            # 2f. Authorization: Basic ... → Authorization: Bearer mf_live_YOUR_KEY
            $new = [regex]::Replace($content, 'Authorization: Basic [^"&\s<]+', 'Authorization: Bearer mf_live_YOUR_KEY')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_auth++ }

            # 2g. Add Accept: application/json header to curl commands that don't have it
            # Only for curl -X GET/POST/PUT/PATCH/DELETE commands
            $new = [regex]::Replace($content, '(-H "[^"]*"\s+)(-X\s+(GET|POST|PUT|PATCH|DELETE))', '$1-H "Accept: application/json" $2')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_auth++ }

            # 2h. Add Content-Type: application/json to POST/PUT/PATCH commands with -d or --data
            $new = [regex]::Replace($content, '(-X\s+(POST|PUT|PATCH))(\s+-H "[^"]*")*(\s+-d\s)', '$1$3 -H "Content-Type: application/json"$4')
            if ($new -ne $content) { $content = $new; $changed = $true; $stats.api_auth++ }
        }

        # --------------------------------------------------------------------
        # Write back if changed
        # --------------------------------------------------------------------
        if ($changed) {
            [System.IO.File]::WriteAllText($path, $content)
            Write-Host "  UPDATED: $relPath" -ForegroundColor Green
        }
    }
    catch {
        $stats.errors++
        $errMsg = $_.Exception.Message
        Write-Host ("  ERROR processing " + $relPath + ": " + $errMsg) -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== SUMMARY ===" -ForegroundColor Cyan
Write-Host "Branding changes: $($stats.branding)"
Write-Host "API URL changes: $($stats.api_urls)"
Write-Host "API auth changes: $($stats.api_auth)"
Write-Host "Errors: $($stats.errors)"
Write-Host "Done."
