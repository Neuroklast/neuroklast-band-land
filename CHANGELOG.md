# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

---

## [Unreleased]

- Require MFA immediately after password login for every admin page, including editorial review. Reuse verified AAL2 sessions while preserving separate explicit MCP approvals, authorization and financial safeguards.

- Prepare activation of Cloudflare Turnstile for the NEUROKLAST contact form with purpose-specific privacy disclosure in all eight legal languages, and preserve server-side Siteverify enforcement.

- Add a dedicated MFA-only Security Center for website contact risk events: short-lived pseudonymous request identifiers, high-level browser/network signals, optional disabled-by-default VPN/proxy/Tor intelligence, audited review decisions, 30/90-day retention and four protected MCP tools. Contact submissions still use Resend without automatic VPN-based blocking. Update privacy disclosures and add regression tests.

- Add independent exact sender and domain blocks to Contact Inbox, with removal in Contact Spam Filter and server-side enforcement before storage or delivery.

- Fix admin background-video optimization by permitting WebAssembly only inside the protected FFmpeg worker. The public website policy is unchanged.

- Restore the saved site background image on the homepage, including compact screens and unavailable video.
- Add former member profiles, independent of website visibility and preserved across legacy imports.
- Bump vulnerable npm dependencies without disabling the audit gate.

- Reject contact-form submissions containing only the same standalone URL in subject and body, including automated colon-wrapped echoes. Do not persist them or send them through Resend; preserve ordinary enquiries with links. Add regression tests and document the seven-message inbox review.

- Enforce living architecture documentation through a new pull-request CI gate, quality baseline and evidence journal.

- Correct the legacy Activity Log contract: browser-only history is labeled as personal, optional and not a verified administrative/security audit trail. No persisted audit assurances are inferred from localStorage.

- Classify plugin admin API errors by cause (unauthorized, MFA/forbidden, validation, conflict, rate limit, payload too large, unavailable backend and internal failure) instead of returning HTTP 400 for every failure. Product overview and artifact deletion no longer ignore partial Supabase query errors.


- Split 54 server-side admin command descriptors from local executable actions, remove their misleading no-op success handlers and delete the forged Supabase action context. Server actions now call a typed, pure validation contract and remain responsible for actual mutations. The legacy dispatcher refuses to pretend a server command was executed.

- Repair admin data-read contracts: Look & Feel, Sections, Bio and Analytics no longer display editable empty defaults or zeroed analytics after backend failures. Show a non-editable error state with retry; preserve actual empty results.
- Consolidate public release SELECT into the shared repository backed by the verified live schema, remove duplicate error-message-based schema guessing, and render an explicit unavailable state for discography load failures.
- Remove expired branch-only NEUROKORE preview diagnostic code and enforce a CI route-coverage contract for strict MFA-protected admin pages.


- Remove obsolete Supabase Storage-to-R2 migration, legacy dashboard scan, and automatic R2 reconcile at production server start. Keep R2 media operations intact and make reconciliation explicitly admin-triggered; GET preview can no longer write database rows.

- Establish a mandatory no-quick-fixes engineering policy for all agents and reviewers, with documented root-cause, regression, persistence and observability checks. Add the 2026-11-15 architecture debt audit and correct outdated README claims about production schema application. This commit documents findings; it does not implement the listed remediation work.

- Centralize MFA navigation in the authenticated admin proxy, with a shared route policy and assurance check. Contact Inbox, Contact Spam Filter, Plugin Orders, Privacy, Withdrawals, Beta Diagnostics and Soundpack editing all open the existing MFA challenge instead of a generic server error when AAL2 is missing. Preserve search parameters and refreshed auth cookies without redirecting API/form requests; retain server-side authorization and MFA enforcement.

- Add an admin-managed contact spam word/phrase blacklist. The contact server action rejects matches before persistence or email delivery, with an explicit localized error and a legal-notice contact alternative. Existing honeypot and rate limits remain in place. The blacklist configuration is protected from anonymous reads by a dedicated Supabase RLS policy adjustment.

- News sharing now serves the article's own R2 cover as a first-party, crawler-friendly 1200×630 JPEG for Open Graph and Twitter/large-card previews. Cache-busted by cover filename; missing covers fall back to the site's default image. Cover edits and visibility changes invalidate the preview route.

- Add drag-and-drop news ordering in `/admin/news`, with mouse/touch and keyboard handles, auto-save, failure rollback and atomic conflict-safe ordering. The homepage now honors the saved order rather than publication date. New posts appear first, and numeric order inputs have been removed from news forms.

- After MFA-backed approval, newly created NEUROKLAST releases are publicly visible immediately, including older queued create proposals, and protected as manually edited. Other editorial creations remain unpublished drafts. Fix AI Content Review to advance instantly after Accept/Reject while writes are pending, with a saving counter, non-blocking next item, and restored proposals on failure.

- Keep the AI review workflow inside the admin viewport: compact title and progress, a concise change preview, fixed-position review actions, and independently scrollable full-details and history dialogs. Remove the need to page-scroll just to reach Accept/Reject/Back/Skip.

- Replace the AI content review JSON wall with a one-proposal-at-a-time slider, readable field-level before/after comparisons, explicit Accept/Reject, Back/Skip navigation, guarded deletion confirmation and collapsible raw details. Group Content Review and Integrations under a dedicated AI admin navigation section.

- Separate EP, Single, and Song categories throughout public discography browsing, admin editing, and MCP editorial validation. Previously EPs and singles shared one label and filter.

- New MCP content removal proposal with separate administrator confirmation, guarded by version checks and an audit record. Commerce tables are excluded.

- Fix ChatGPT OAuth token discovery 403: Supabase issues independent OAuth AAL1 sessions even if the administrator's browser session passed MFA at AAL2. Require a private, expiring MFA attestation for the OAuth client and validate its actual Supabase OAuth session and active consent on every MCP request; add a recovery button for existing integrations.

- Repair ChatGPT post-OAuth MCP action discovery: implement the 2026-07-28 `server/discover` exchange with required metadata, protocol-specific `resultType`/version headers and preserved 2025-06-18 legacy behavior. Log only sanitized authorization-denial categories for diagnostics.

- Fix Supabase OAuth consent 404: redirect the configured `/oauth/consent` path to the protected `/admin/oauth/consent` page, preserving opaque authorization IDs, and accept those IDs during approval/denial without relaxing admin/MFA checks.

- Add an OAuth-protected editorial MCP API for AI-assisted news, gigs, discography and site copy with administrator review, per-field allowlists, atomic PostgreSQL approval transactions and a server-side approval history.

- Add fail-closed tax regime verification before checkout and enable paid Stripe post-payment invoices with the appropriate §19 note or active Stripe Tax registration requirement.

- Await automatic production database schema application during server startup to avoid abandoned migration locks on serverless instances.

- Reconcile Stripe refunds, chargebacks and failed/expired checkout sessions with durable event IDs, atomic licence holds and admin visibility.
- Claim purchase confirmations atomically under Stripe webhook retries; do not send contracts for revoked/refunded orders.

- Fix production-build boundaries: legacy import validation and API-key field definitions no longer import Node crypto into admin browser bundles, and the login redirect helper lives outside the route-handler export surface.

- Add an authenticated NEUROKORE release import that copies and verifies all four official GitHub assets into immutable R2 keys, registers a version in Products, publishes only complete versions and refreshes public/admin views. Retries preserve existing files and withdrawn releases.

- NEUROKORE downloads automatically discover published Windows GitHub releases, retain R2 downloads for other platforms and distinguish installer/ZIP targets.

- Background video uploads and URL imports now transcode automatically to scroll-scrubbable H.264 MP4 in the admin browser before activation.

### Added

- Admin plugin versions: after withdraw, replace the download file or change the version number, then mark as ready and publish again.
- NEUROKORE product/account pages, free alpha-key admin, Stripe Checkout and verified fulfillment, device-bound Ed25519 activation API and private Supabase tables. Sales remain disabled until deployment and end-to-end launch checks in `docs/NEUROKORE_COMMERCE.md` are complete.
- Admin **Products** CMS (`/admin/products`): toggle the public Products section, then create/edit/hide items with R2 images, copy, optional price label, and a site path or http(s) link. Section defaults to hidden. Plugin activation (`POST /api/license/v1/activate`) stays up for NeuroCore even while the section is off. Products and NEUROKORE license tables live in the single idempotent `supabase/schema.sql`.


### Fixed

- Fix YouTube embedded player error 153 in Music Highlights and other embeds by forwarding the site origin through `strict-origin-when-cross-origin` without changing the two-click consent flow.
- Spotify LISTEN player uses a static `open.spotify.com/embed` iframe after two-click consent. The official iframe-api script eval()s and was blocked by production CSP (`unsafe-eval` is development-only).
- Keep browser-side media URL normalization free of Node DNS/Undici imports by sharing the pure host policy with the server SSRF guard. Server DNS pinning and redirect rejection remain intact.


- Refresh vulnerable lockfile entries within existing dependency ranges. The dependency audit reports zero vulnerabilities after the update.
- Pin Vite to 8.3.3+ (dev) so `npm audit --audit-level=moderate` is clean.
- Admin license issue/reveal returns the real configuration error (missing encryption secret, origin, or schema) instead of a generic 400.
- Explicit Data API `GRANT`s in `schema.sql` for CMS tables (including `products`). New public tables after 2026-10-30 are no longer auto-granted. License tables stay service_role-only.
- Trim quotes/whitespace on `NEUROKORE_KEY_ENCRYPTION_SECRET` and report the actual length when it is not 64 hex. Accept PKCS8 private keys without PEM headers.


- **External media in `CdnImage`** — the component bypassed the Google Drive/lh3
  canonicalization that `ProgressiveImage` applied, so Drive-hosted gallery, news or
  merch images reached the CDN as unfetchable share links. Both components now share
  `lib/image-url.ts` (`canonicalImageUrl`), which also drops legacy Supabase Storage URLs.
- **SVG logos are no longer proxied** — `resolveCdnImageUrl`/`buildImageSrcSet` return
  vector sources untouched instead of rasterizing them to WebP.
- **`ProgressiveImage` re-render loop** — an inline `widths` array in the effect
  dependency list could reset the loading state on every render; the width list is now
  memoized on its joined value.
- **Sitemap `lastmod`** — gig detail URLs no longer claim the *event date* as their
  modification date; they use the `site_config` content stamp like the other routes.
- **Canonical scope** — the `'/'` default moved from the root layout to the homepage, so
  404/terminal routes no longer declare the homepage as their canonical URL.
- **News breadcrumb** — dropped the `/#news` fragment entry (fragments are not valid
  breadcrumb targets for crawlers).
- **Gig share link** — the detail page now shares its canonical page URL instead of the
  OG image endpoint (the overlay keeps sharing the flyer).

### Added

- **Structured data** — `lib/structured-data.ts` (pure builders) plus the `JsonLd`
  server component. Homepage emits `WebSite` + `MusicGroup` (with `sameAs` from
  `social_links`), sub-pages emit `BreadcrumbList`, gig detail pages emit `MusicEvent`.
- **Gig detail pages** — `/gigs/[slug]` (ISR, `generateStaticParams`) with
  `MusicEvent` + breadcrumb JSON-LD, ticket CTA, calendar download (`lib/gig-ics`),
  share action and Open Graph image. Slugs come from `lib/gig-slug.ts` (deterministic,
  collision-safe). Linked from the homepage gig section, the `/gigs` browse cards and
  the sitemap.
- **Image CDN switch** — `lib/image-cdn.ts` resolves every remote image through
  `site_config.imageCdn.mode`: `wsrv` (default), `vercel` or `direct`. New admin tab
  **Images** (`ImageCdnEditor`) with a warning that Vercel mode needs
  `NEXT_PUBLIC_IMAGE_OPTIMIZATION=on` plus image quota. `CdnImage` renders responsive
  `srcset`/`sizes`; `ProgressiveImage` honours the same mode.
- **`security-headers.mjs`** — single source of truth for CSP/HSTS/etc. imported by
  `next.config.mjs`; `vercel.json` no longer duplicates the CSP.
- **Sitemap** — `lastmod` for static routes and all gig detail URLs.
- **Tests** — `structured-data`, `image-cdn`, `gig-slug`; `csp-parity` rewritten to
  guard the single-source CSP contract.

### Changed

- **Homepage is statically cached again** — removed the `searchParams` read that forced
  request-dynamic rendering (`Cache-Control: private, no-cache, no-store`). Admin live
  preview (`?adminPreview=1`) is now detected client-side in `AdminDraftListener`; all
  sections render server-side and invisible ones stay `display:none` via
  `DraftSectionShell`.
- **`vercel.json`** — serverless functions pinned to `fra1` (European visitors no longer
  hit `iad1`).
- **CSP** — `unsafe-eval` is development-only now.
- **Canonical URLs** on every public page; `www.neuroklast.net` 308-redirects to the apex
  domain.
- **Homepage hero** — the wordmark image now sits inside an `h1` (previously the page had
  no H1 at all).
- **Image call sites** — gallery, media, releases, news, social and merch grids render
  through `CdnImage` with width descriptors instead of fixed-size wsrv URLs.

### Fixed

- Overlay frame glow animates opacity on a `::after` layer (no `box-shadow` keyframes / extra panel blur).
- Overlay close plays reverse boot then clip exit; frame glow pulses; panel is translucent.
- Spotify/YouTube consent is one HUD click (no latch); Spotify embed uses pixel height so the player fills LISTEN.
- Hatch handoff: grid stack (no clipped content), closed doors at 0, embed gate→player crossfade, grant-timeout cleanup.
- Cookie banner and setup copy cite **§ 25 TDDDG** / **§ 5 DDG** (removed leftover TTDSG and TMG).
- `/sitemap.xml` is the dynamic API sitemap again (`public/sitemap.xml` no longer shadows the rewrite).
- HTTP requests with `x-forwarded-proto: http` 308 to HTTPS (`proxy.ts`).
- Gig and news overlay images use content `alt` text.

### Added

- Hatch motion kit (`LatchRail`, `PhaseCrossfade`, `HudReadout`) — terminal arm→hatch→live, overlay boot handoff, YouTube/Spotify jack-in.
- Root metadata: `metadataBase`, title template, Open Graph / Twitter image, apple icon.


- **`src/base.css`** — CSS split: base styles, CSS reset, CSS variables (`:root`), and
  theme foundations (`@theme`) extracted from `src/index.css` for faster initial parse.

- **`src/animations.css`** — CSS split: all `@keyframes` definitions and animation
  utility classes extracted from `src/index.css`. Imported after `base.css` to preserve
  specificity order.

- **`vite.config.ts` — `manualChunks`** — Vendor bundle splitting for long-term caching:
  - `vendor-react`: react, react-dom, react-is
  - `vendor-radix`: all @radix-ui packages
  - `vendor-three`: three, @react-three/fiber, @react-three/drei
  - `vendor-motion`: framer-motion
  - `vendor-charts`: recharts
  - `vendor-i18n`: i18next, react-i18next, i18next-browser-languagedetector, i18next-http-backend

- **`vite.config.ts` — Brotli/Gzip compression** — `vite-plugin-compression2` added for
  production builds: generates `.gz` (gzip) and `.br` (brotli) files alongside each
  asset, reducing transfer sizes by ~30 %.

- **`package.json`** — `vite-plugin-compression2` added as dev dependency.

### Changed

- **`src/App.tsx`** — Additional components converted to `React.lazy()` for code
  splitting: `AdminButton`, `AdminLoginDialog`, `AudioVisualizer`, `OverlayEffectsLayer`,
  `MovingScanline`, `SystemMonitorHUD`, `LicenseStatusBadge`. All wrapped in `<Suspense>`
  with appropriate fallbacks (`null` for invisible elements, `<CyberSpinner />` for
  blocking UI).

- **`src/index.css`** — Reduced from 2028 lines to 4 `@import` statements; content moved
  to `base.css` and `animations.css`. Rule order and specificity preserved.

- **`src/ErrorFallback.tsx`** — Replaced `lucide-react` imports (`AlertTriangleIcon`,
  `RefreshCwIcon`) with `@phosphor-icons/react` equivalents (`Warning`, `ArrowsClockwise`),
  removing the duplicate icon library dependency from the bundle.


  state and business logic (previously embedded in `SetupWizard.tsx`). Exports typed
  interfaces `SetupWizardState`, `SetupWizardActions`, and `UseSetupWizardReturn`.
  Helper functions `needsActivationStep`, `toPreviewUrl`, `loadGoogleFont`, and
  `loadAllGoogleFonts` are also exported for independent reuse and testing.

- **`src/lib/setup-wizard-constants.ts`** — Centralised constants module for the
  Setup Wizard feature: `FONT_OPTIONS`, `SITE_TYPES`, `STEPS_BASE`, `ACTIVATION_STEP`,
  `getWizardSteps()`, `ENV_WARNING_COLOR`, `ENV_WARNING_BG`, `SOCIAL_LINKS_INITIAL`,
  `SOCIAL_FIELDS`, and the `SocialLinksState` type.

- **`src/components/setup-wizard/WizardUIElements.tsx`** — Shared, stateless UI
  primitives for wizard steps: `Field`, `NavigationButtons`, `CornerDecorations`,
  `StepIndicator`, and `WizardColorInput`.

- **`src/components/setup-wizard/steps/ActivationStep.tsx`** — Step component for the
  activation-key gate (shown before setup when a licence is required).

- **`src/components/setup-wizard/steps/WelcomeStep.tsx`** — Step 0: introduction screen
  with ENV variable health check display.

- **`src/components/setup-wizard/steps/SiteTypeStep.tsx`** — Step 1: site-type selection
  (band, DJ, artist, label, portfolio, custom).

- **`src/components/setup-wizard/steps/BasicInfoStep.tsx`** — Step 2: site name, tagline,
  description, genres, domain.

- **`src/components/setup-wizard/steps/ThemeStep.tsx`** — Step 3: theme preset selection
  with live hover preview.

- **`src/components/setup-wizard/steps/ColorsStep.tsx`** — Step 4: colour customisation
  with real-time WCAG AA contrast feedback.

- **`src/components/setup-wizard/steps/FontsStep.tsx`** — Step 5: font selection for
  heading, body, and mono typefaces.

- **`src/components/setup-wizard/steps/LogoStep.tsx`** — Step 6: logo URL entry with
  file-upload and Google Drive link rewriting.

- **`src/components/setup-wizard/steps/SectionsStep.tsx`** — Step 7: section
  enable/disable and reorder with custom labels.

- **`src/components/setup-wizard/steps/SocialLinksStep.tsx`** — Step 8: social-media
  platform URL fields.

- **`src/components/setup-wizard/steps/LegalStep.tsx`** — Step 9: Impressum and
  Datenschutz data entry.

- **`src/components/setup-wizard/steps/PasswordStep.tsx`** — Step 10: admin password
  creation with strength validation.

- **`src/components/setup-wizard/steps/DoneStep.tsx`** — Step 11: completion
  confirmation screen.

- **`.github/ARCHITECTURE.md`** — Architecture Decision Records (ADR-001, ADR-002,
  ADR-003) documenting the Setup Wizard refactoring rationale, alternatives considered,
  and trade-offs.

- **`src/lib/security-settings-types.ts`** — New canonical module for the
  `SecuritySettings` TypeScript interface and `DEFAULT_SECURITY_SETTINGS` constant.
  Extracted from `SecuritySettingsDialog.tsx` to give type definitions a proper home
  outside a UI component (BFF boundary separation).

- **`src/hooks/use-security-settings.ts`** — New BFF client hook encapsulating all
  `/api/security-settings` fetch and save logic. Exports typed `SecuritySettingsState`,
  `SecuritySettingsActions`, and the derived `activeModules` count. Constants
  `TOTAL_MODULES`, `SECURITY_LEVEL_HIGH_THRESHOLD`, and `SECURITY_LEVEL_MEDIUM_THRESHOLD`
  are exported for independent use in tests and other consumers.

- **`src/components/security-settings/SecuritySettingsPrimitives.tsx`** — Stateless
  `ToggleRow`, `SliderRow`, and `TextInputRow` primitives, extracted from the dialog.

- **`src/components/security-settings/tabs/ModulesTab.tsx`** — Security module
  toggle panel (11 modules + Under Attack Mode emergency toggle).

- **`src/components/security-settings/tabs/ParametersTab.tsx`** — Numeric slider
  parameters for thresholds, timing, and threat-reason points; text inputs for alert
  channel configuration (Discord webhook, email).

- **`src/components/security-settings/tabs/RulesTab.tsx`** — Conditional trigger
  rules for tarpit and zip-bomb countermeasures.

- **`src/components/security-settings/tabs/CountermeasuresTab.tsx`** — Offensive
  countermeasure panels (SQL Backfire, Canary Documents, Log Poisoning), always-visible
  detection panels (Scanner, Path Traversal, Probe), action button bar, and footer.

- **`.github/ARCHITECTURE.md`** — ADR-004 added: documents the SecuritySettingsDialog
  BFF decomposition decision, module table, and trade-offs.

### Changed

- **`src/components/SecuritySettingsDialog.tsx`** — Reduced from **1 155 lines** to
  **244 lines**. The component is now a thin orchestration layer: it delegates all state
  and API communication to `useSecuritySettings`, and renders the dialog chrome plus tab
  routing. `SecuritySettings` type and `DEFAULT_SETTINGS` are re-exported from this file
  for backward compatibility with existing test imports. Visual output is **identical**
  to the previous version — same DOM elements, same CSS classes, same animations.

- **`src/components/SetupWizard.tsx`** — Reduced from **1 342 lines** to **370 lines**.
  The component is now a thin orchestration layer: it calls `useSetupWizard`, maps the
  current step index to a step component, and renders the animation shell. Business logic
  and state management have been fully extracted into `use-setup-wizard.ts`. Visual
  output is **identical** to the previous version — same DOM elements, same CSS classes,
  same animations. No breaking changes to the public `SetupWizardProps` interface.

### Fixed

- Unused import warnings in the refactored hook (`toggleSection`, `reorderSections`,
  `SOCIAL_LINKS_INITIAL` were imported but not needed in the hook file; they are now
  imported only in the step components that use them).


## Unreleased | 2026-11-17
- Add an MFA-protected direct-seller invoicing domain in the admin area with customer records, draft invoices, transactionally allocated annual invoice numbers, payment ledger and locked issued snapshots.
- Add basic PDF 1.4, editable ODT and Flat OpenDocument Text exports in a separate private R2 billing bucket; these are *not* E-Rechnung/PDF-A outputs.
- Extend existing OAuth/MCP with customer and draft tools plus independently approved issuance/payment requests. Keep Stripe Managed Payments customer invoicing separate.
- Add tax/format scope documentation, tests and explicit production release gates. This feature is not yet verified in production.

- Harden invoice numbering by requiring per-year administrative confirmation of existing number ranges, add filtered ledgers and reconciliation CSV, and add disposable PostgreSQL financial contract tests in CI.

- Prevent duplicate manual payment records from repeated browser submissions by using transactional payment idempotency keys and regression coverage.

- Introduce experimental XRechnung 3.0 UBL XML, buyer reference and seller contacts, admin/MCP preflight, immutable XML archiving and pinned official KoSIT CI checks. The independent-validator and tax approval gate remains mandatory.


- Provision a dedicated EU R2 bucket for invoice archives and apply two billing-specific database changes remotely with explicit default-role permission revocation, keeping the repository's canonical-only `supabase/schema.sql` discipline. The feature remains a draft until the production release gates pass.


- Brand new customer-facing billing PDFs with the canonical NK vector logo, legible A4 invoice layout, paginated position table and payment summary while retaining deterministic offline generation.

- Fix authenticated PDF/ODT/FODT/XRechnung downloads by serving checksum-verified private R2 archive bytes through the same-origin admin API rather than redirecting browsers to presigned S3 URLs. Use native links instead of Next.js RSC navigation for documents.
- Replace the temporary NK PDF monogram with the full approved red NK bold logo from the bundled brand asset for newly issued PDFs. Already issued archive objects remain unchanged.

- Return stale invoice-editor submissions to the current invoice with an explicit conflict explanation rather than surfacing optimistic-concurrency rejections as HTTP 500. Preserve immutable issued invoices and do not auto-retry conflicting changes.

### NeuroSub release integration
- Support product-scoped official NeuroSub release metadata and Windows download redirects when demo downloads are enabled. Licensing support does not redirect to another plugin's account.

### Public discovery (2026-11-30)
- Add stable, individually indexable release pages with tracklists, external links, sitemap inclusion, metadata and MusicAlbum/MusicRecording markup.
- Connect public artist, member, event, news and software entities via stable schema identifiers.


- Add a weekly network-only crawler diagnosis with downloadable JSON report and an explicit, dry-run-first IndexNow submission command.
