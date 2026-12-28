# Verified facts: WordPress 7.0 to 7.2 (performance scope)

Checked 2026-12-27 against the released 7.0, 7.1, and 7.2 packages, the Make/Core dev notes, and WordPress.org. Labels: **Code** (read in core), **Note** (official dev note, not re-checked in code), **Live** (WordPress.org or php.net today).

1. **Releases (Live).** 7.0 on 2026-05-20; 7.1 in August 2026; 7.2 “Vince” on 2026-12-08, current. 6.6 shipped 2024-07-16. 6.9 shipped 2025-12-02.
2. **PHP (Code, Live).** The minimum is still 7.4 in 7.1 and 7.2. WordPress.org recommends PHP 8.3 or greater, and MariaDB 10.11 or MySQL 8.4 or greater (Site Health uses the same database versions). PHP 8.2 security support ends 2026-12-31. 8.3 receives security fixes only.
3. **Admin script and style concatenation removed in 7.2 (Code).** `load-scripts.php` and `load-styles.php` return 410 Gone. `CONCATENATE_SCRIPTS`, `COMPRESS_SCRIPTS`, `COMPRESS_CSS`, and `ENFORCE_GZIP` have no effect. Compression belongs to the web server or CDN. `script_concat_settings()` is deprecated.
4. **Admin asset prefetch in 7.2 (Code).** `wp_prefetch_admin_assets()` prefetches the next screen's render-blocking assets from the login screen, Dashboard, and post lists. Filter: `wp_prefetch_admin_assets`. A prefetch is reused only while the HTTP cache considers it fresh; core sends no caching headers for static files, so the server's `Cache-Control` for `wp-includes` and `wp-admin` assets decides the benefit.
5. **Client-side media processing (Note; Code for hooks).** 7.1: block editor uploads resize and convert images in the browser (WebAssembly) where supported, on by default. 7.2: extended to the Media Library grid, Add New Media File, and the media modal. Chromium 137+ only, more than 2 GB device memory; Firefox and Safari fall back to the server. Sub-sizes upload as separate REST requests. A CSP without `worker-src 'self' blob:` causes the fallback. Filter: `wp_client_side_media_processing_enabled`. Server-side image capacity is still needed for the fallback, WP-CLI, imports, and other upload paths.
6. **Speculative loading (Code).** Default is still prefetch/conservative. 7.1 added the constants and environment variables `WP_SPECULATIVE_LOADING_DEFAULT_MODE` and `WP_SPECULATIVE_LOADING_DEFAULT_EAGERNESS`, so a host can change what `auto` resolves to. Explicit filter values win. `immediate` is refused. So the effective default can no longer be assumed from the core version: check the rendered rules.
7. **Post editor always iframed from 7.1 (Note).** In 7.0 it depended on the block API versions in the post.
8. **`WP_DEBUG` defaults to true for the `local` environment type in 7.2 (Code).** It already did for `development`.
9. **Real-time collaboration (Code, Note).** Not in 7.1 or 7.2.
10. **`/random/` redirect in 7.2 (Code).** New front-end route that redirects to a random published post. Disable with `wp_enable_random_content_redirect`.
11. **Cron (Code).** `wp_cron()` still spawns on `shutdown` (since 6.9). `WP_CRON_LOCK_TIMEOUT` still defaults to 60 seconds. No behaviour change in 7.1 or 7.2.
12. **Object cache and transients (Code).** `cache.php` and `cache-compat.php` are unchanged since 7.0. Core now treats malformed cached posts, terms, comments, sites, networks, and metadata as misses (7.2). Transient behaviour is unchanged.
13. **Autoload (Code).** Vocabulary, the 150,000-byte `wp_max_autoloaded_option_size` heuristic, and the 800,000-byte Site Health limit are unchanged.
14. **SQL mode (Note).** 7.2 disables `NO_BACKSLASH_ESCAPES` for the WordPress session.
15. **Inline style budget (Code).** `styles_inline_size_limit` is still 40,000 bytes.
16. **Performance Lab 4.2.0 (Live, 2026-12-08).** Requires WordPress 6.9. Featured: Embed Optimizer, Enhanced Responsive Images, Image Placeholders, Image Prioritizer, Instant Back/Forward, Modern Image Formats, Optimization Detective, Performant Translations, Speculative Loading, View Transitions (experimental). Same list as in June.
17. **Maintenance and database-error drop-ins (Code).** 7.2 sends 503 (maintenance) or error status and no-cache headers before loading a custom `maintenance.php` or `db-error.php`.
18. **Automatic updates (Note).** 7.2 also skips sites deployed as a Git worktree or submodule.

Local source for checks: `/private/tmp/claude-501/s/113854476593/scratchpad/perf72/core/{7.0,7.1,7.2}/wordpress/`. Dev notes: `/private/tmp/claude-501/s/113854476593/scratchpad/perf72/notes/`.

Added after the reviewers started: 7.1 “Mary Lou” shipped 2026-08-19 (Live). A `/random/` request samples up to 50 post IDs rather than using `ORDER BY RAND()` across the table; when that finds nothing it reads every eligible post to build a pool cached for 10 minutes (Code, docblocks and helpers in `query.php`).
