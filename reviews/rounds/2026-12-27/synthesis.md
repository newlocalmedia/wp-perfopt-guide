# Performance Guides: WordPress 7.2 review, findings for decision

**Date:** 2026-12-27. **Status:** Dan approved all 39 on 2026-12-27. See “Disposition” at the end.

**Method:** the `ai-assisted-docs` process. Five independent Sonnet reviewers read one guide each. The cross-document audit, verification, and this synthesis were done on Opus. Facts are in `facts-7.0-to-7.2.md`.

**Guides:** D = Developer Reference, G = general checklist, E = enterprise checklist, T = transients reference, R = incident runbook. Numbers after a letter are line numbers.

**Evidence labels:** **Run** (tested locally), **Code** (read in WordPress 7.2 or the tool’s source), **Docs** (official documentation or plugin page), **Reviewer** (the reviewer’s evidence, not re-checked by me).

## A. Fix first: instructions that fail or mislead

**1. The “due now” cron check lists everything.** D957, G603, E603, R197, R478, R504, R511.
- Now: `wp cron event list --due-now`
- Problem: `list` has no such flag and silently ignores it. With 13 due events and one set for two days later, it listed 14. In the runbook, the list can never clear.
- Change to: `wp cron event list --next_run_relative=now`
- Evidence: Run. (`wp cron event run --due-now` is correct and stays.)

**2. `wp doctor check` stops with an error.** D530, D1425, G95, R270, R284.
- Change to: `wp doctor check --all`
- Evidence: Code.

**3. The enterprise cache-lock sample regenerates on nearly every request.** E564–575.
- Problem: it takes the lock before checking the cache, so an uncontended request always rebuilds the value.
- Change to:
  ```php
  $data = wp_cache_get( 'my_cache_key', 'my_group' );

  if ( false === $data ) {
      if ( wp_cache_add( 'my_cache_lock', true, 'locks', 30 ) ) {
          $data = regenerate_expensive_cache_value();
          wp_cache_set( 'my_cache_key', $data, 'my_group', HOUR_IN_SECONDS );
          wp_cache_delete( 'my_cache_lock', 'locks' );
      } else {
          $data = get_safe_fallback_value();
      }
  }
  ```
- Evidence: Code.

**4. The fallback lock isn’t a lock.** D849, E558, T264.
- Now: “Use a database-backed mutex or a short-lived transient/option lock, accepting the database-write cost and failure modes.”
- Problem: transients and `add_option()` check first and write second, so two requests can both get the lock.
- Change to: “Use a database-backed mutex built on an atomic insert, such as the `INSERT IGNORE` in core’s `WP_Upgrader::create_lock()`, accepting the database-write cost and failure modes. `set_transient()` and `add_option()` check and then write, so two requests can both acquire the lock.”
- Evidence: Code. The race itself was not reproduced.

**5. The runbook’s Redis rollback flushes the cache it says not to flush.** R427–433.
- Problem: in the Redis Object Cache plugin, `redis enable` and `redis disable` both flush Redis. `redis status` only reads.
- Change: move `redis status` to Commands, and put this above the other two: `# WARNING: enable and disable both flush the Redis cache. Treat either as a global flush; incident lead approval required.`
- Evidence: Code.

**6. The runbook’s option rollback can corrupt plugin settings.** R567–568.
- Problem: `option get` prints arrays as PHP text. Pasting that into `option update` stores a string. The “before” value is also captured after the change.
- Change: in Commands, before any change: `# wp "${WP_CLI_SITE_ARGS[@]}" option get "[CUSTOMIZE: option_name]" --format=json > "$EVIDENCE_DIR/option-before.json"`. In Rollback: `# wp "${WP_CLI_SITE_ARGS[@]}" option update "[CUSTOMIZE: option_name]" --format=json < "$EVIDENCE_DIR/option-before.json"`. Add: “The saved file can contain API keys. Store it with the incident’s restricted evidence.”
- Evidence: Docs (`wp help`).

**7. The Action Scheduler commands don’t exist as written.** R482–483.
- Change to: `action-scheduler action list --status=pending --per_page=20`, and the same for `failed`.
- Evidence: Code.

**8. `wp profile` can’t profile the admin screens the procedure covers.** R262–263, R282.
- Problem: an admin URL errors without `--context=admin`, and even then only bootstrap is profiled. There is also no “shutdown” stage.
- Change: add `# /wp-admin/ URLs need --context=admin and profile bootstrap only; use APM or Query Monitor for the screen or AJAX handler. Add --user=<id> for logged-in paths.` At R282, “bootstrap, main query, or template.”
- Evidence: Code.

**9. The Heartbeat sample does nothing.** D1012–1021.
- Problem: it sets the interval to 60 seconds, which is already the default, and only outside the admin, where the paragraph says the load isn’t. Core’s post lists and classic editor then ask for 10 seconds. `minimalInterval` is the setting that holds.
- Change to:
  ```php
  // Hold Heartbeat to once a minute outside the post editor.
  add_filter( 'heartbeat_settings', function( $settings ) {
      if ( ! in_array( $GLOBALS['pagenow'], array( 'post.php', 'post-new.php' ), true ) ) {
          $settings['minimalInterval'] = 60;
      }
      return $settings;
  } );
  ```
- Trade-off: post lists show who is editing a post up to a minute late.
- Evidence: Code. The new sample must be tested before it goes in.

**10. The XML-RPC sample doesn’t disable XML-RPC.** D1026–1030.
- Problem: the filter turns off only methods that need a login. Pingbacks and the endpoint stay on.
- Change: add above the code, “This filter disables only the methods that require authentication. To turn off the endpoint and pingbacks, block `xmlrpc.php` at the web server or CDN.”
- Evidence: Code.

## B. WordPress 7.1 and 7.2 updates

**11. Add a 7.1 and 7.2 section.** D, section 22, after the 7.0 section.

> ### WordPress 7.1 and 7.2 performance deltas
>
> WordPress 7.1 was released on August 19, 2026, and 7.2 on December 8, 2026. The changes most relevant to this guide are:
>
> - **Admin scripts and styles are no longer concatenated (7.2).** `load-scripts.php` and `load-styles.php` return 410 Gone, and `CONCATENATE_SCRIPTS`, `COMPRESS_SCRIPTS`, `COMPRESS_CSS`, and `ENFORCE_GZIP` have no effect. Serve admin assets over HTTP/2 or HTTP/3, with compression set at the web server or CDN.
> - **Core prefetches the next admin screen’s assets (7.2).** The login screen, Dashboard, and post lists prefetch the scripts and styles the next screen needs. The browser reuses them only while its cached copy is fresh, so set `Cache-Control` for static files in `wp-admin` and `wp-includes`. The `wp_prefetch_admin_assets` filter changes or disables the list.
> - **Image processing moves to the browser (7.1 and 7.2).** Supported Chromium browsers resize and convert uploads before sending them, in the block editor from 7.1, and in the Media Library grid, Add New Media File screen, and media modal from 7.2. Each image size arrives as its own REST request. Keep server image capacity for other browsers, WP-CLI, and imports. A Content-Security-Policy without `worker-src 'self' blob:` sends processing back to the server.
> - **Hosts can change the speculative loading default (7.1).** See “Speculation Rules / Speculative Loading” above.
> - **The post editor is always iframed (7.1).** Re-test custom blocks and editor extensions.
> - **`/random/` redirects to a random post (7.2).** The response must not be cached at the edge. Return `false` from `wp_enable_random_content_redirect`, then flush rewrite rules, to turn it off.
>
> Autoloading, transients, and WP-Cron timing did not change in 7.1 or 7.2.

- Evidence: Code, except browser support, the CSP fallback, and the iframed editor (dev notes).

**12. Admin performance after 7.2.**
- G188, add: “Enable gzip or Brotli at the web server or CDN. WordPress 7.2 ignores its old script-compression constants.”
- G272, append: “, including `wp-admin` and `wp-includes` files, which 7.2 prefetches for the next admin screen.”
- G480: “after WordPress 7.x upgrades,” and end with “, the always-iframed post editor (7.1+), or unconcatenated admin assets (7.2+).”
- E668: “after WordPress 7.x upgrades,” and end with “the always-iframed post editor (7.1+), browser-side image processing (7.1+), and unconcatenated admin assets (7.2+).”
- R282, add to Expected Output: “On 7.2+, admin assets load as separate files and `CONCATENATE_SCRIPTS` has no effect. For a slow admin screen, also check HTTP/2 or HTTP/3, compression, and `Cache-Control` for `wp-admin` and `wp-includes` files.”
- Evidence: Code.

**13. Browser-side image uploads.**
- G442, add an item: “On 7.1+, test uploads in Chromium and in Firefox or Safari. Chromium resizes images in the browser; the others use the server.”
- R83, add after it: “On 7.1+, one image upload can send many REST requests to `/wp-json/wp/v2/media/<id>/sideload`. Allow for this before rate-limiting REST paths.”
- Evidence: Docs (dev notes).

**14. Speculative loading defaults.** D453, D1281, G276, E667.
- Add to each: “Since 7.1, a host can change the default with `WP_SPECULATIVE_LOADING_DEFAULT_MODE` and `WP_SPECULATIVE_LOADING_DEFAULT_EAGERNESS`, so check the rendered rules.”
- D1283: the plugin already defaults to prerender. Change to: “adds an admin screen and defaults to `prerender` with `moderate` eagerness. With prerender active, audit analytics SDKs …”
- D1281: “filters such as” becomes “hooks such as,” because `wp_load_speculation_rules` is an action.
- Evidence: Code, Docs.

**15. PHP and database versions.** D491, G187, E82.
- Change to: “WordPress 7.2 requires PHP 7.4 or higher. WordPress.org recommends PHP 8.3 or greater, and MariaDB 10.11 or MySQL 8.4 or greater.” D491 keeps the rest of its paragraph.
- Evidence: Docs.

**16. Version statements.** D14, D16, D1256–1266, D1303, G8, G562, E8, T8, R7, R313.
- Change “7.0” to “7.2” and the date to the day the edits land. At D1303, “was the current active branch verified on 2026-06-14” becomes “has since been followed by 7.1 and 7.2.” At R313, “WordPress 7.x.”
- D16 also gains “and WordPress 7.1 and 7.2 admin and media changes.”
- The Performance Lab list is still correct; only its date changes.

**17. Edge-cache bypass list.** E156–163: add “random-post redirects (`/random/`, 7.2+).” Evidence: Code.

## C. Other factual errors

**18. Which cached values look like a miss.** D750, D756, T50.
- Problem: under `false ===`, only `false` is ambiguous, not `0`, an empty string, or `null`. After a trip through the database, `0` returns as `"0"`, and the other three as an empty string.
- D750: “If the cached value itself can legitimately be `false`, you cannot distinguish a hit from a miss using the return value alone. Without a persistent object cache, types also change: `0` returns as `"0"`, and `false` and `null` return as an empty string.” D756 comment: `// could legitimately be false`.
- T50: “If the cached value itself may be `false`, code must distinguish a cache miss from a valid value.”
- Evidence: Run.

**19. The API sample caches error pages.** T170.
- Change to: `if ( is_wp_error( $response ) || 200 !== wp_remote_retrieve_response_code( $response ) ) {`
- Evidence: Code.

**20. The transient totals miss site transients.** D796–807, T309–324, T67.
- Change both queries to `WHERE option_name LIKE '\_transient\_%' OR option_name LIKE '\_site\_transient\_%'`.
- T67: “For network-wide transients on Multisite, analogous `_site_transient_*` keys are stored in `wp_sitemeta`.”
- Evidence: Code.

**21. The `post_title` example can’t use an index.** D627, E453.
- Change the first clause to: “A prefix search can use an index only on an indexed column, and core has no index on `post_title`.” Keep the rest of each sentence.
- Evidence: Code.

**22. The enterprise query examples don’t show what they claim.** E362–387.
- The date example isn’t unbounded, because WordPress applies the site’s posts-per-page setting. Add `'posts_per_page' => -1,`.
- The “Safer pattern” affects only main queries. Change its label to: “Safer pattern for main category queries (custom `WP_Query` calls like those above need their own explicit limit):”
- Evidence: Code.

**23. Cron on Multisite and WordPress VIP.** D951, G597, E597.
- Add below each command: “On Multisite, add `--network` to run events for every site.”
- E592, add: “On WordPress VIP, Cron Control runs events and `/wp-cron.php` is disabled. Do not add a runner.”
- Evidence: Docs.

**24. Restoring an autoload value.** R354–362.
- Problem: the command accepts only `on`, `off`, `yes`, and `no`, but the saved value may be `auto`, `auto-on`, or `auto-off`.
- Add: “Use `on` for a previous `auto` or `auto-on`, and `off` for `auto-off`. The stored label will differ.” Move the “Read before changing” query to Commands.
- Evidence: Run.

**25. The “always safe” inventory commands.** R275–277, R548.
- Problem: by default they also refresh update data from WordPress.org, and they leave out network-active plugins and parent themes.
- Change to: `plugin list --status=active --status=active-network --skip-update-check` and `theme list --status=active --status=parent --skip-update-check`. At R548, drop `update` from the fields.
- Evidence: Docs for the flags; Reviewer for the refresh.

**26. `exit 1` closes the responder’s terminal.** R300. Delete the line; the error message stays. Evidence: Code.

**27. OPcache.** D466–467.
- “old entries get evicted and re-compiled on each request” becomes “new scripts are compiled on every request until OPcache restarts.” Evidence: Docs, in part; php.net describes the restart but not the effect on new scripts.
- “~3,000 PHP files” becomes “about 1,400 PHP files, without themes and plugins.” Evidence: Run (1,426).

**28. Preconnect.** D426: “credentialed or CORS resources” becomes “resources fetched with CORS and without credentials.” Evidence: Reviewer.

**29. Performance Lab plugin descriptions.** D1273–1274.
- Modern Image Formats: “generates WebP or AVIF sizes for new uploads; original-format fallbacks are optional.”
- Optimization Detective: “collects real-user measurements to optimize your own pages; dependency for some other featured plugins.”
- Evidence: Docs.

**30. Flushing a cache group.** D1080, D1113. Add: “with `wp_cache_flush_group()`, where `wp_cache_supports( 'flush_group' )` returns true.” Evidence: Reviewer.

**31. The WP VIP cron URL note.** E867. A bare `curl` sends no credentials, cookies, or token. Change to: “That sends the request in cleartext, and on a site that redirects HTTP to HTTPS, `curl` without `-L` stops at the redirect and no events run.” Evidence: Code.

**32. Embeds.** D1034: “Emojis add a script and styles; embed discovery adds `<link>` tags.” Evidence: Reviewer.

## D. Small corrections

**33.** WordPress 6.6 was released in July 2024, not June: D662, G346, and `docs/source-corrections.md` 126. The two June 2024 dev-note citations are right.

**34.** G446: “the detected LCP image” becomes “the image it guesses is the LCP element.” Core uses position and size.

**35.** T369: “runtime object cache” becomes “a non-persistent object cache group.” D829: “atomic operations” becomes “more atomic operations,” since Memcached has them too.

**36.** D377: OCSP stapling becomes “OCSP stapling where your certificate authority still supports it.” Let’s Encrypt ended it in 2025.

**37.** Developer Reference tidy-ups: D339 “§4” becomes “§3”; D679 “filters a” becomes “uses a”; D983 empty “Review” heading removed; D1312 heading becomes “`fetchpriority` and the LCP image”; D1478 “These are TRACE in checklist form (see §3)” becomes “This is §3 in checklist form,” because TRACE is never explained (also in the list at D67); D155–159 “n/a” for LCP, INP, and CLS on the `/wp-json/` row.

**38.** References: add the [7.1](https://make.wordpress.org/core/2026/08/05/wordpress-7-1-field-guide/) and [7.2](https://make.wordpress.org/core/2026/11/20/wordpress-7-2-field-guide/) Field Guides to D, G, and E. Update three redirected links: D1661, D1662, T459. All 37 links work.

**39.** `docs/source-corrections.md` 30 and 98 repeat findings 1 and 2. Fix them there too.

## Not recommended

- A reviewer’s alternative Heartbeat fix, which would also have had no effect.
- Swapping the runbook’s “PLUGIN-DEPENDENT” comments for the skill’s cache-plugin wording. Two of the three aren’t about caches.

## Open question

- D1203 says delaying third-party scripts until the first interaction gives “substantial INP … savings.” It could slow that first interaction instead. No source was checked. Suggested: leave it for now.

## After approval

Edit the five guides, test the new code samples and commands, update versions, `CHANGELOG.md`, and `docs/current-metrics.md`, regenerate the PDF, Word, and EPUB files locally, then re-check every change against this list.

## Disposition (2026-12-27)

All 39 are applied, with two changes:

- **37, TRACE only: credited instead of removed.** Checking its origin showed that TRACE is Remkus de Vries’ term, from his *Make WordPress Fast* course. The May 2026 draft explained and credited it, and that passage was later dropped. Dan chose to credit it: the two original TRACE lines stay, and section 3 now explains the term and credits him. Remkus confirmed to Dan what the letters stand for: Trace the signal, Recognize the pattern, Analyze the system, Confirm the bottleneck, Eliminate the issue. The May 2026 draft was wrong to say it is not an acronym. Section 3 gives his version beside a variation of ours.
- **39, reworded.** `docs/source-corrections.md` describes what the courses teach, so their `wp doctor check` is quoted as they give it, with a note that it needs `--all`.

Findings 25, 28, 30, and 32 were checked against source before editing and hold up. The new Heartbeat filter, cron, inventory, and option backup commands, and the wider transient query, ran correctly on a local WordPress site. The Redis, Action Scheduler, `wp profile`, and `wp doctor` commands were checked in source only.

At Dan’s request, the general checklist, enterprise checklist, and incident runbook now also carry acknowledgements. They credited no sources before. Which course each checklist began from is recorded in `reviews/rounds/2026-05-18/combined-model-input.md`.
