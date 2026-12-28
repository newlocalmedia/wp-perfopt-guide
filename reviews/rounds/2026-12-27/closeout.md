# Closeout: WordPress 7.2 review

- **Scope:** all five Performance guides, checked against WordPress 7.1 and 7.2.
- **Approved by:** Dan Knauss, 2026-12-27.
- **Findings:** 39 of 39 applied, two of them reworded. See “Disposition” in [`synthesis.md`](synthesis.md).

| Finding | Status |
|---|---|
| 1–36, 38 | Applied |
| 37 | Applied, except that TRACE is explained and credited instead of removed |
| 39 | Applied, reworded to keep the courses’ command as they give it |

## Added during implementation

- Acknowledgements in the three guides that had none.
- TRACE as Remkus de Vries defines it, beside this guide’s variation.
- PDF fixes: code, tables, and long paths no longer run off the page.
- Table of contents links now work in all formats.

## Validation

- The build and its artifact checks passed in GitHub Actions on 2026-12-28.
- No text extends past the page edge in any of the five PDFs. The 1.0.0 PDFs had 24 such lines.
- All 315 table of contents links resolve in each format. The first merged EPUBs still had 38 broken links, fixed for 1.1.0.
- Not run: the Redis, Action Scheduler, `wp profile`, and `wp doctor` commands. Checked in source only.
- Not checked by eye: the Word and EPUB page layout.

## Codex review, 2026-12-28

Codex reviewed the merged change before the 1.1.0 release and reported 19 separate findings. Dan approved the 17 that held up against source.

| Finding | Status |
|---|---|
| `wp cron event run --network` can remove other sites’ events without running them | Fixed |
| Cron check did not prove that a due event ran | Fixed |
| Cache locks deleted after they may have changed owner | Fixed |
| `WP_Upgrader::create_lock()` recommended despite its expired-lock race | Fixed |
| JSON option rollback turns PHP objects into arrays | Fixed |
| Option backup readable by other users | Fixed |
| Redis rollback commands flush the cache | Removed |
| Status check could match a proxy’s response | Fixed |
| Autoload rollback replaces automatic values with fixed ones | Documented |
| `wp doctor check --all` can write update data | Now needs approval |
| Two enterprise samples share a function name | Fixed |
| 38 broken links in the EPUBs | Fixed |
| Transient types change only on a database read | Fixed |
| “Substantial INP” savings from delayed scripts | Corrected |
| Order of browser-side image uploads | Fixed |
| Upload test did not name the screens and browsers | Fixed |
| WP-CLI command credited to WordPress 6.4 | Fixed |
| Emoji snippet leaves styles on | Rejected: it removes them on 7.2 |
| Autoload note omits legacy values | Rejected: the note covers them |

A second Codex review, of these fixes, found eight loose ends. All are fixed: the evidence directory is always new and private, the JSON rollback also excludes decimals, `wp doctor check --all` needs approval in every guide, the cron check identifies the external runner, the Multisite cron fallbacks cover each site, the status check can require a logged-in marker, the browser upload test looks for `/sideload` requests, and the EPUB check covers links to files. That last check also found that links between guides did not work in the PDF, Word, and EPUB files. They now open the guide on GitHub.
