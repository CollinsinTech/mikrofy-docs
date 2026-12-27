/* ==========================================================================
   MikroTik RouterOS Docs — offline site script
   Provides: theme toggle, copy-to-clipboard, fixed lightbox, mobile menu,
   and client-side offline search over search-index.json.
   ========================================================================== */

(function () {
  "use strict";

  // ---------- Theme ----------
  function setTheme(theme) {
    const root = document.documentElement;
    var resolved = theme;
    if (theme === "auto") {
      resolved = window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
    }
    root.setAttribute("data-theme", resolved);
    try { localStorage.setItem("md-theme", theme === "auto" ? "" : theme); localStorage.setItem("starlight-theme", theme); } catch (e) {}
    updateThemeUI(theme);
  }

  function getStoredTheme() {
    try {
      var v = localStorage.getItem("md-theme");
      if (v === null) v = localStorage.getItem("starlight-theme");
      return v || null;
    } catch (e) { return null; }
  }

  function updateThemeUI(theme) {
    document.querySelectorAll("starlight-theme-select select, .md-theme-picker select").forEach(function (sel) {
      if (!sel) return;
      const val = theme === "auto" ? "auto" : theme;
      if (sel.value !== val) sel.value = val;
    });
    document.querySelectorAll(".md-theme-btn").forEach(function (btn) {
      btn.setAttribute("aria-pressed", btn.dataset.theme === theme);
    });
  }

  function initTheme() {
    var stored = getStoredTheme();
    var theme = stored || "auto";
    setTheme(theme);
    var mq = window.matchMedia("(prefers-color-scheme: dark)");
    mq.addEventListener("change", function () {
      if (getStoredTheme() === null || getStoredTheme() === "") setTheme("auto");
    });
    // wire existing Starlight theme select
    document.querySelectorAll("starlight-theme-select").forEach(function (host) {
      var sel = host.querySelector("select");
      if (!sel) return;
      sel.addEventListener("change", function (e) {
        setTheme(e.currentTarget.value);
      });
    });
    // wire any explicit theme buttons
    document.querySelectorAll(".md-theme-btn").forEach(function (btn) {
      btn.addEventListener("click", function () {
        var t = btn.dataset.theme;
        var next = t === "dark" ? "light" : t === "light" ? "auto" : "dark";
        btn.dataset.theme = next;
        setTheme(next);
      });
    });
  }

  // ---------- Copy-to-clipboard ----------
  function initCopyButtons() {
    document.querySelectorAll("main pre, .expressive-code, .frame, .sl-code-block, pre.routeros, pre.bash").forEach(function (block) {
      if (block.querySelector(".copy-btn")) return;
      // get code text
      var codeEl = block.querySelector("code") || block;
      var text = codeEl.innerText || codeEl.textContent || "";
      if (!text.trim()) return;
      var btn = document.createElement("button");
      btn.type = "button";
      btn.className = "copy-btn";
      btn.title = "Copy to clipboard";
      btn.textContent = "Copy";
      block.style.position = block.style.position || "relative";
      block.appendChild(btn);
      btn.addEventListener("click", function () {
        navigator.clipboard.writeText(text).then(function () {
          btn.textContent = "Copied!";
          btn.classList.add("copied");
          setTimeout(function () {
            btn.textContent = "Copy";
            btn.classList.remove("copied");
          }, 1400);
        }, function () { /* clipboard denied */ });
      });
    });
  }

  // ---------- Lightbox (fixed: use the image's own src) ---------- {
  function initLightbox() {
    var overlay = null, content = null;
    function create() {
      if (overlay) return;
      overlay = document.createElement("div");
      overlay.className = "lightbox-overlay";
      overlay.innerHTML =
        '<button class="lightbox-close" aria-label="Close image">&times;</button>' +
        '<div class="lightbox-content"></div>' +
        '<div class="lightbox-hint">Click anywhere or press Esc to close</div>';
      document.body.appendChild(overlay);
      content = overlay.querySelector(".lightbox-content");
      overlay.addEventListener("click", function (e) {
        if (e.target === overlay || e.target === overlay.querySelector(".lightbox-close")) closeBox();
      });
      document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && overlay.classList.contains("active")) closeBox();
      });
    }
    function openBox(src, alt) {
      create();
      content.innerHTML = '<img src="' + (src || "") + '" alt="' + (alt || "") + '">';
      overlay.classList.add("active");
      document.body.style.overflow = "hidden";
    }
    function closeBox() {
      if (!overlay) return;
      overlay.classList.remove("active");
      document.body.style.overflow = "";
      setTimeout(function () { content.innerHTML = ""; }, 300);
    }
    document.querySelectorAll(".sl-markdown-content img, .theme-diagram img, main img, article img").forEach(function (img) {
      if (img.closest(".lightbox-content")) return;
      img.addEventListener("click", function (e) {
        e.preventDefault();
        openBox(img.src, img.alt);
      });
    });
  }
  // } end lightbox

  // ---------- Mobile menu (Starlight's starlight-menu-button already toggles
  //             the sidebar and sets data-mobile-menu-expanded; we only sync
  //             close-on-resize and close-on-nav-link here) ----------
  function initMobileMenu() {
    var btn = document.querySelector("starlight-menu-button button");
    var sidebar = document.querySelector("nav.sidebar");
    if (!btn || !sidebar) return;
    // close sidebar when a nav link is clicked
    document.querySelectorAll("nav.sidebar a").forEach(function (a) {
      a.addEventListener("click", function () {
        btn.setAttribute("aria-expanded", "false");
        document.body.setAttribute("data-mobile-menu-expanded", "false");
      });
    });
    // close sidebar when resizing back to desktop
    window.addEventListener("resize", function () {
      if (window.innerWidth > 640) {
        btn.setAttribute("aria-expanded", "false");
        document.body.setAttribute("data-mobile-menu-expanded", "false");
      }
    });
  }

  // ---------- Offline search ----------
  var searchIndex = [];
  var searchModal = null;

  function loadSearchIndex() {
    return fetch("/search-index.json", { cache: "no-store" })
      .then(function (r) { if (!r.ok) throw new Error("no index"); return r.json(); })
      .then(function (data) { searchIndex = data || []; })
      .catch(function () { searchIndex = []; });
  }

  function buildSearchModal() {
    if (searchModal) return searchModal;
    var overlay = document.createElement("div");
    overlay.className = "search-overlay";
    overlay.innerHTML =
      '<div class="search-panel" role="dialog" aria-modal="true" aria-label="Search docs">' +
      '  <div class="search-header">' +
      '    <svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="currentColor" style="--sl-icon-size:1em;flex-shrink:0"><path d="M21.71 20.29 18 16.61A9 9 0 1 0 16.61 18l3.68 3.68a.999.999 0 0 0 1.42 0 1 1 0 0 0 0-1.39ZM11 18a7 7 0 1 1 0-14 7 7 0 0 1 0 14Z"/></svg>' +
      '    <input type="search" placeholder="Search documentation…" aria-label="Search" autocomplete="off" />' +
      '    <button class="close-search" aria-label="Close search">&times;</button>' +
      '  </div>' +
      '  <div class="search-results" id="md-search-results" aria-live="polite"></div>' +
      '</div>';
    document.body.appendChild(overlay);
    searchModal = overlay;

    var input = overlay.querySelector("input");
    var results = overlay.querySelector("#md-search-results");
    var closeBtn = overlay.querySelector(".close-search");
    var timer = null;

    function render(query) {
      results.innerHTML = "";
      var q = (query || "").toLowerCase().trim();
      if (!q) {
        results.innerHTML = '<div class="search-empty">Type to search pages and headings</div>';
        return;
      }
      var matches = searchIndex.filter(function (item) {
        var haystack = ((item.title || "") + " " + (item.headings || "").join(" ") + " " + (item.url || "")).toLowerCase();
        return haystack.indexOf(q) !== -1;
      }).slice(0, 25);
      if (matches.length === 0) {
        results.innerHTML = '<div class="search-empty">No results found</div>';
        return;
      }
      matches.forEach(function (item) {
        var a = document.createElement("a");
        a.href = item.url;
        a.textContent = item.title;
        a.title = item.headings && item.headings.length ? item.headings.join(" › ") : "";
        results.appendChild(a);
      });
    }

    input.addEventListener("input", function () {
      clearTimeout(timer);
      timer = setTimeout(function () { render(input.value); }, 80);
    });
    overlay.addEventListener("click", function (e) {
      if (e.target === overlay) closeModal();
    });
    closeBtn.addEventListener("click", closeModal);
    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape") closeModal();
    });
    overlay._render = render;
    return overlay;
  }

  function openSearch() {
    var overlay = buildSearchModal();
    overlay.style.display = "flex";
    overlay.classList.add("active");
    document.body.style.overflow = "hidden";
    var input = overlay.querySelector("input");
    setTimeout(function () { input.focus(); if (overlay._render) overlay._render(""); }, 50);
  }
  function closeModal() {
    if (!searchModal) return;
    searchModal.style.display = "none";
    searchModal.classList.remove("active");
    document.body.style.overflow = "";
  }

  function initSearch() {
    // Hide Starlight's built-in (Pagefind) search button; use our offline search instead.
    var starBtn = document.querySelector('button[data-open-modal]');
    if (starBtn) { starBtn.style.display = 'none'; starBtn.disabled = true; }
    var btn = document.querySelector('button[data-md-search]');
    if (!btn) {
      // add a search button into the header right group if none exists
      btn = document.createElement("button");
      btn.type = "button";
      btn.dataset.mdSearch = "1";
      btn.setAttribute("aria-label", "Search");
      btn.title = "Search (Ctrl+K)";
      btn.style.cssText = "display:inline-flex;align-items:center;gap:.4rem;border-radius:4px;border:1px solid rgba(255,255,255,.35);background:#ffffff1f;color:#f4fbfb;min-height:2rem;padding:0 .75rem;cursor:pointer;font-size:.85rem;";
      btn.innerHTML =
        '<svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="currentColor" style="--sl-icon-size:1em"><path d="M21.71 20.29 18 16.61A9 9 0 1 0 16.61 18l3.68 3.68a.999.999 0 0 0 1.42 0 1 1 0 0 0 0-1.39ZM11 18a7 7 0 1 1 0-14 7 7 0 0 1 0 14Z"/></svg>' +
        '<span aria-hidden="true">Search</span>';
      var rg = document.querySelector(".right-group");
      if (rg) { rg.style.display = "flex"; rg.style.alignItems = "center"; rg.style.gap = "1rem"; rg.prepend(btn); }
    }
    btn.addEventListener("click", function (e) { e.preventDefault(); openSearch(); });
    document.addEventListener("keydown", function (e) {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        openSearch();
      }
    });
    loadSearchIndex();
  }

  // ---------- Neutralize Cloudflare email-protection links ----------
  function neutralizeEmailLinks() {
    document.querySelectorAll('a.__cf_email__').forEach(function (a) {
      var text = a.textContent.trim() || "email";
      var href = a.getAttribute("href");
      if (href && href.indexOf("mailto:") !== 0) {
        a.removeAttribute("href");
        a.classList.remove("__cf_email__");
        a.style.cursor = "default";
        a.textContent = text;
      }
    });
  }

  // ---------- Init ----------
  function ready(fn) {
    if (document.readyState !== "loading") fn();
    else document.addEventListener("DOMContentLoaded", fn);
  }

  ready(function () {
    try {
    initTheme();
    initCopyButtons();
    initLightbox();
    initMobileMenu();
    setTimeout(initSearch, 300);
    neutralizeEmailLinks();
    } catch (e) { console.error('init error:', e && e.message, e && e.stack); }
    // refresh copy buttons when Starlight swaps content (Turbo-like)
    new MutationObserver(function () {
      initCopyButtons();
      if (!document.querySelector('button[data-md-search]')) {
        var rg = document.querySelector('.right-group');
        if (rg) {
          rg.style.display = 'flex';
          rg.style.alignItems = 'center';
          rg.style.gap = '1rem';
          var b = document.createElement('button');
          b.type = 'button';
          b.dataset.mdSearch = '1';
          b.setAttribute('aria-label', 'Search');
          b.title = 'Search (Ctrl+K)';
          b.style.cssText = "display:inline-flex;align-items:center;gap:.4rem;border-radius:4px;border:1px solid rgba(255,255,255,.35);background:#ffffff1f;color:#f4fbfb;min-height:2rem;padding:0 .75rem;cursor:pointer;font-size:.85rem;";
          b.innerHTML = '<svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="currentColor" style="--sl-icon-size:1em"><path d="M21.71 20.29 18 16.61A9 9 0 1 0 16.61 18l3.68 3.68a.999.999 0 0 0 1.42 0 1 1 0 0 0 0-1.39ZM11 18a7 7 0 1 1 0-14 7 7 0 0 1 0 14Z"/></svg><span aria-hidden="true">Search</span>';
          rg.prepend(b);
          b.addEventListener('click', function (e) { e.preventDefault(); openSearch(); });
        }
      }
      var sb = document.querySelector('button[data-open-modal]');
      if (sb) { sb.style.display = 'none'; sb.disabled = true; }
    }).observe(document.body, { childList: true, subtree: true });
  });
})();
