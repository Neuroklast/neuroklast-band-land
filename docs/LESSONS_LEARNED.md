# Lessons Learned

## 2026-11-16 — suppress form garbage by structure, not broad keywords

A real inbox review showed that sales-pitch filters and a blacklist can cover obvious marketing but still accept an automated submission whose subject and body contain only the same URL. A narrow, generic URL-only echo predicate belongs in the shared contact pipeline before persistence and outbound mail, not as a hardcoded offender domain or an overly broad blacklist term. Include negative regression cases for real messages that merely contain URLs, and do not infer a current detector failure solely from historical inbox rows. Make side effects explicit: silent discard, no inbox record, no email.

---


## 2026-11-15 — browser history is not a durable audit trail

A client-only localStorage timeline cannot prove who performed a security-sensitive action. It is mutable, capped and removable by the browser user. Classify it as optional personal UI history and tell the user that explicitly; preserve a separate, server-side transactional audit contract for products, licensing, release publication and privileged operations. Never rely on a harmless browser preference/history API for compliance.

---

## 2026-11-15 — error responses are part of the API contract

A generic HTTP 400 for every plugin admin exception collapses invalid inputs, expired MFA, authorization failures, database outages and real conflicts into one user-unhelpful error. Map typed/known failures to correct status classes and retain sanitized response messages. Supabase queries return `{ data, error }` instead of always throwing: a product overview must not quietly show zero licences or missing signing credentials when one of its related-table queries failed. Check every returned error before presenting derived counts. Use contract tests for each class.

---


## 2026-11-15 — command validation must not masquerade as execution

The admin action registry mixed actual in-memory UI state mutations with 54 server command descriptors that returned `ok: true` without writing any data. A forged context with empty settings and dummy setters made that possible. Model `execution: 'local' | 'server'` explicitly. Let the pure validator verify input and disclosure, while only the dedicated authorized server action performs persistence. A local dispatcher must reject a server command instead of manufacturing success. Use tests for no-op classification, invalid input, disclosure, and error outcomes.

---


## 2026-11-15 — distinguish failed reads from absent content

Admin editors must not use catch-and-default patterns around privileged reads: an unavailable DB is not an intentionally empty draft. Central `loadAdminData` + `checkAdminReadError` differentiates successful empty data from query errors, and the editor never mounts on a failed read. Public release projections are canonical and schema-versioned by the real deployment contract, not selected by matching error-message text. A CI test walks protected admin pages and ensures every strict `admin()` invocation has MFA navigation coverage. This work addresses audit findings A-04, A-05, A-09 (obsolete preview code) and A-11 without changing storage or existing content.

---


## Session: 2026-11-15 — no media migration at serverless startup

The two Vercel runtime error groups `[legacy-url-migration]` and `[r2-reconcile]` were both `TypeError: fetch failed` when first reading Supabase `site_config`, before any R2 S3 request. Never label these as proved R2 bucket failures. Startup jobs repeat on cold starts, and bucket scans or DB writes must require an explicit authenticated admin action with dry-run. Delete obsolete migration code, preserve R2 upload and media URL guards, keep GET read-only, and check production logs after deployment. This removes the unnecessary failure paths without asserting the underlying Supabase network is permanently repaired.

---

## Session 2026-11-15 — permanent engineering ban on lazy/dirty shortcuts

Repository-wide inspection identified non-throwing Supabase audit writes with unchecked `error` values, fake/no-op admin registry success handlers, a temporary forged AdminActionContext, production-startup maintenance jobs, editable blank defaults after DB read errors, duplicate schema-error-driven release fallbacks, browser-only activity history and stale migration instructions. The recurring pattern is **reporting apparent success or hiding a failure instead of modeling the correct data and recovery contract**. The repository now forbids lazy/dirty fixes without exception: trace causes across callers, establish a canonical typed owner, test failures, make durable work observable, and reject incomplete changes at review. Full severity and ownership plan: [Architecture Debt Audit](ARCHITECTURE_DEBT_AUDIT_2026-11-15.md). This documentation change does not claim those defects are already repaired.

---

## Session: 2026-11-15 — protected server pages must route AAL1 sessions through MFA

The contact inbox, spam filter and several other admin pages invoked the strict `admin()` guard, which throws `MFA required` for an enrolled AAL1 session. Scattering try/catch redirects across pages hides the shared architecture problem and loses query filters. Instead, define strict navigation routes in `lib/admin-mfa-policy.ts`, check assurance centrally in `proxy.ts` *after* the role lookup, and redirect through the existing cookie-preserving helper to `/admin/mfa` with an internal return URL. Continue to enforce the same MFA policy inside `admin()` as defense in depth; the proxy is navigation, not authorization. Skip API/form methods, preserve query strings, and leave the MFA page outside the gate to avoid loops. Add proxy-level tests for AAL1/AAL2, exceptions, roles, cookie refresh and failures. Do not build in GitHub Actions.

---
## Session 2026-10-29 — background preview is intentionally different from storage

A background editor preview may retain video URLs that are not active on mobile, while the save payload explicitly clears mobile fields except when mobile mode is 'separate'. Empty preview media fields are undefined (omitted in JSON), while save uses null. Do not collapse these representations into one normalizer. Extract controlled media UI without moving automatic desktop-enable-on-upload, existing MediaSourcePicker error callbacks, draft broadcasts or server mutations out of the parent. Never use GitHub builds.

---

## Session: 2026-10-29 — serialize hero draft deterministically and update media atomically

The hero editor has one saved configuration representing text, two independent media sources, two wordmark width settings, a boot flag and nested PowerGlitch configuration. A pure reducer makes media resolve/reset, boot toggle and nested glitch updates atomic. Preserve the old optional-URL rule on media resolution: a path-only success retains the prior URL. Keep the fallback logo **only in the preview broadcast**, never in persisted JSON. Serialized field order also matters for saved-snapshot dirty comparisons; protect it with tests. Keep transient save UI outside the reducer and never run builds inside GitHub Actions.

---

## Session: 2026-10-29 — hero media previews are not saved media URLs

The HeroConfigEditor must broadcast the fallback `DEFAULT_HERO_LOGO_URL` for rendering the preview, but must serialize `logoImageUrl: null` when no custom logo exists. Extract media pickers and wordmark previews as **controlled presentation** components without moving this distinction, server actions or errors to the child. Keep R2 prefixes, image crop mode, max dimension, logo reset behavior and separate mobile/desktop width styling exactly. Test the parent draft and save integration separately from component callback wiring; no builds in GitHub Actions.

---

## Session 2026-10-29 — hero wordmark legacy widths are a storage contract

The hero editor contains two independent width settings with different defaults and backward-compatibility conversion from historical max-height values. Extract the **same parsing semantics** into pure functions with regression tests before refactoring state. A long JSX controls block can be split into a controlled child without moving the parent state, draft broadcast, save action or media cleanup. Keep the exact existing PowerGlitch slider ranges and hide detail controls when mode is Off. Do not run any Next.js builds inside GitHub Actions.

---

## Session: 2026-10-29 — atomically update theme state, not several React hooks

A selected look modifies the theme, accent, chromatic strength, grain, vignette, CRT, scanlines and noise together. A pure reducer avoids spreading this transition across independent setters and makes invariants directly testable. Keep `useReducer` field updates typed, honor functional overlay update callbacks against the **latest** draft, and leave save-state and user input concerns outside the persisted draft. Confirm that the exact serialized payload and cross-tab preview broadcast are unchanged. Never run builds in GitHub Actions.

---

## Session 2026-10-29 — centralize editor payloads without changing JSON semantics

A controlled React editor can safely delegate the final visual-effects accordion, but the parent must still own all state and save/draft side effects. When extracting the form payload into a pure helper, preserve exact serialized key order (used by unsaved-change comparisons), null handling for blank media and the fallback animation when the pool is empty. Test the data mapping separately from Radix UI. jsdom requires a local ResizeObserver stub for slider component tests. GitHub workflows must remain build-free.

---


## Session: 2026-10-29 — extract stateful admin UI as controlled sections

A large React editor can be reduced safely by first extracting **controlled visual sections**, not moving its form state or server action. Keep accordion default-open behavior, all Radix props, current selection styling, callback order and the exact serialized `payload` unchanged. For shared visual controls, preserve one source of markup and use interaction-focused tests. The parent remains the sole owner of the `updateSiteConfig` call, dirty tracking and live preview broadcasts. Do not run Next.js builds in GitHub Actions.

---

## Session: 2026-10-29 — parse appearance storage outside the React editor

The `AppearanceEditor` combined UI rendering and state with pure compatibility parsing for stored site settings. Extract the latter **without altering its default values or validation behavior**. Contract tests must pin boolean `false`, numeric `0`, legacy look aliases, custom presets and clip animation fallbacks. UI draft broadcasts, unsaved-change prompts and the `updateSiteConfig` action stay in the component. Keep the refactor separate from design changes and check non-build GitHub CI; local production build/E2E still requires the maintainer.

---


## Session: 2026-10-29 — extract pure sitemap mapping without changing ISR

Sitemap XML, published URL mapping, and public Supabase selection were combined in a single route handler. Move deterministic XML serialization and mapping into `lib/sitemap-entries.ts`, but leave auth-free cookie-less Supabase reads, `active=true` filters, publication limits, domain-level fallbacks, response headers and revalidation in `app/api/sitemap/route.ts`. Guard exact static URL order, XML escaping, locale coverage and query filters with pure and adapter-level regression tests. Do not replace `createPublicClient()` with cookie-based clients; this would disable ISR. GitHub Actions must remain free of build steps.

---

## Session 2026-10-29 — avoid costly GitHub build jobs

Both the general CI and Lighthouse workflows contained `npm run build`, contrary to the explicit local-build-only requirement. Remove the build job and the auto-building Lighthouse workflow, then enforce the restriction with a script that scans the remaining workflows. Keep non-build tests, typechecking and security audit. A green CI means **no** GitHub production build was attempted; local build and browser/Lighthouse checks must be reported separately. Consolidate duplicated API domain contracts as pure functions with regression cases before editing route adapters.

---


## Session: 2026-10-29 — remove exact mirrors only after dependency classification

The import inventory reported 16 remaining exact `src/` mirrors with no literal importers. Each file's SHA was compared to its canonical counterpart before deleting the legacy copy. A zero-exact-mirrors regression test protects the structure, but zero literal imports does not establish runtime dead code in the presence of dynamic names, asset URLs or conventions. Other legacy modules require a separate dependency review.

---

## Session: 2026-10-29 — separate exact duplication from static reachability

A duplicate Git blob is safe to consolidate only after updating every known importer to the canonical implementation. `src/lib/fetch-retry.ts` and `src/lib/contrast.ts` were identical to root counterparts but still used by legacy relative imports. Preserve behavior by changing those imports first. For remaining modules, `npm run audit:legacy` gives **static import evidence**, not authorization to delete files with zero static importers; assets and dynamic resolution can escape that graph.

---

This file captures technical decisions, pitfalls, and actionable lessons from each development session. Future agents and developers should read this before starting a new session.

---

## Session: 2026-10-29 — refactor by contracts, not filenames

`src/` contains 486 files, including 216 tests and a CSS file imported by the live app. 106 files have a same-named root counterpart, but many have diverged. A filename overlap or identical blob is not evidence that a file can be removed. Preserve known entrypoints and server-action permissions, add behavior-parity tests before consolidating implementations, and keep legacy discovery as a read-only audit until a dependency graph and UI tests prove removal safe. See `docs/REFACTOR_AUDIT_2026-10-29.md`.

---

## Session: 2026-10-28 — OAuth MFA assurance does not propagate to tokens

Supabase creates a distinct OAuth session with AAL1 when the browser's admin consent session is AAL2. Requiring JWT `aal2` on the MCP API guarantees 403 `action discovery failed` even after successful OAuth. Keep MFA as a verified condition of the server-side approval and record a private, expiring user/client attestation. MCP bearer requests must verify both the genuine `auth.sessions.oauth_client_id` and nonrevoked `auth.oauth_consents` using a service-role-only function. Never silently accept arbitrary AAL1 tokens and never grant a client access merely because it is in the allowlist. Existing already-approved clients need a secure admin MFA re-attestation path.

---

## Session: 2026-10-28 — ChatGPT action discovery after OAuth

OAuth success only validates client identity and the authorization grant. ChatGPT then performs a separate MCP tool-discovery handshake. The manually implemented MCP server only supported legacy `initialize`/`tools/list`; modern MCP clients can request `server/discover` and require `resultType`, `cacheScope`, `ttlMs`, and supported protocol versions. Implement both modern and legacy paths, preserve authorization on every method, and add tests with representative wire-format requests. Only log sanitized reasons for server-side bearer rejections; never log credentials.

---

## Session: 2026-10-28 — OAuth authorization redirect and opaque request IDs

Supabase's OAuth Server Authorization Path is independently configured in its dashboard and is concatenated with Auth Site URL. The live setting pointed at `/oauth/consent`, while our only UI lived at `/admin/oauth/consent`, resulting in 404 before login. Always provide a compatible redirect or verify the exact dashboard setting before connecting a client. `authorization_id` is an opaque token, **not necessarily a UUID or hex**, so reject only invalid URL-safe formats and delegate authentication to Supabase. Never insert the token into a client-controlled external redirect.

---

## Session: 2026-10-27

YouTube embeds need a non-empty HTTP `Referer` to identify the embedding site. `referrerPolicy="no-referrer"` on an iframe overrides the correct global `Referrer-Policy` header and can trigger YouTube error 153. Use `strict-origin-when-cross-origin` on all YouTube iframes so only the site origin is shared cross-site. Preserve two-click consent so no YouTube request occurs before the visitor opts in.

## Session: 2026-10-26

GitHub asset SHA-256 digests establish download identity, not Authenticode signing. Public release imports must keep signature status unverified, validate exact repository asset URLs and retain the existing product visibility/download gates. Legacy CMS beta versions can omit their suffix; compare them using their declared channel before selecting a newer external release.

## Session: 2026-10-25

### What to Avoid

**Do not load Spotify `embed/iframe-api/v1` under production CSP.**  
That script (`iframe_api.*.js` on `embed-cdn.spotifycdn.com`) calls `eval()`. Production `script-src` has no `unsafe-eval` (dev-only for React Refresh). Use a static `https://open.spotify.com/embed/{type}/{id}` iframe after two-click consent (`SpotifyEmbed` + `spotifyEmbedUrl`). Adding `'unsafe-eval'` to production CSP would re-open the Next-runtime hole this policy closed.

---

## Session: 2026-09-18

### What Worked

**One progress value, many channels.** Hatch quality comes from coupling handle/fill/ticks/servos/HUD to the same 0–1 physics tick — not extra CSS animations.

**PhaseCrossfade instead of XOR unmount.** `loading | glitch | revealed` as exclusive trees is the hard cut. Keep outgoing mounted while incoming clips in on the same progress.

### What to Avoid

**Do not unmount the terminal gate on grant.** `if (!unlocked) return Gate` drops chrome and kills continuity. Keep one shell: arm → hatch → live.

**Cookie consent is not a hatch.** Accept/Reject must stay equally prominent. Two-click embeds may use LatchRail plus an explicit load button.

---

## Session: 2026-09-14

### What Worked

**Static `public/sitemap.xml` shadows rewrites.** Next/Vercel serve files in `public/` before `rewrites()`. A one-URL placeholder sitemap hid `/api/sitemap` (releases, gigs, legal, news). Delete the static file; keep the rewrite in both `next.config.mjs` and `vercel.json`.

**TTDSG vs TDDDG.** The cookie banner `essentialDesc` still said TTDSG after the privacy templates moved to TDDDG. Grep both `TTDSG` and `TMG` in i18n + locales, not only `lib/legal-i18n.ts`.

### What to Avoid

**Do not add GSAP alongside Lenis.** Smooth scroll is owned by `LenisProvider` in root `Providers`. Scroll-linked video uses `attachScrollVideoSync`. A second scroller (ScrollTrigger without `scrollerProxy`) fights Lenis. Circuit parallax stays on Framer `useScroll`.

---

## Session: 2026-04-01

### What Worked

**Alpha-channel-aware CSS filters on image wrappers**  
The existing codebase already had the correct pattern: `filter: drop-shadow()` must sit on a _wrapper div_, not directly on `<img>`. This is because `drop-shadow` respects the alpha channel of the image (follows the silhouette), but only when there is no `overflow: hidden` on the wrapper. This pattern should be preserved for any future logo/image effects.

**Using existing CSS class patterns**  
The codebase had `.chromatic-aberration-hover` and `.hover-chromatic-image` already established. When adding the new `hero-logo-chromatic-hover` class, following the same pattern (transition on the base class, effect inside `@media (hover: hover)`) kept the CSS consistent and touch-device-safe.

**CORS pattern already existed in image-proxy**  
`api/image-proxy.ts` already used `const CORS_ORIGIN = process.env.ALLOWED_ORIGIN || '*'`. Reusing this exact pattern in `contact.ts` and `newsletter.ts` was the right approach — no new env vars, no breaking changes.

**Zod validation coverage is comprehensive**  
`api/_schemas.ts` already validates every API endpoint. No injection risks found. The existing approach (validate → reject early → process) is solid and should be maintained.

### What to Avoid

**Do not remove the `drop-shadow` wrapper comment**  
The German comment `ALPHA-KANAL-GLOW: filter: drop-shadow() MUSS auf dem Wrapper-<div> sitzen` exists for a reason. Future agents might misread this and try to apply the filter directly on `<img>`, breaking the effect. The comment was updated to reflect the new "chromatic hover" approach but the underlying principle remains.

**Do not remove the `chromatic-aberration-hover` class from the title image**  
The hero title (`src/components/Hero.tsx` lines ~241-284) still uses `chromatic-aberration-hover` for the band name title image. This is intentional and separate from the logo hover effect.

**Do not wildcard `Access-Control-Allow-Origin` on state-mutating endpoints**  
Using `*` on POST/DELETE endpoints that write to KV (contact messages, newsletter subscriptions) allows cross-origin forgery by malicious sites. Always use `ALLOWED_ORIGIN` env var or `'self'`-equivalent pattern.

**Do not tighten `img-src 'self' data: https:` without understanding consequences**  
The admin allows arbitrary image URLs (cover art, member photos, band logos). Restricting `img-src` to specific domains would break admin functionality. Any CSP tightening here requires auditing all places where user-provided image URLs are rendered.

**Do not add `script-src 'unsafe-inline'`**  
The current CSP correctly uses `script-src 'self'` with no unsafe-inline. Adding unsafe-inline would defeat XSS protection. If inline scripts are ever needed, use a nonce-based approach.

**Do not merge Jules AI PRs blindly**  
PRs #322, #332, #341, #344 all have "OMNI-PROTOCOL" in the title. They make overlapping/conflicting changes and were all generated by Jules AI without proper review. Close them rather than merging.

### Technical Decisions

**Why `ALLOWED_ORIGIN || '*'` instead of hardcoded origin?**  
The site can be deployed by different teams to different domains (as it was originally a template). Using an env var allows each deployment to configure its own origin without code changes. The `'*'` fallback preserves backward compatibility for existing deployments that don't set the variable.

**Why `@media (hover: hover)` wrapper for chromatic aberration?**  
On touch devices, `:hover` stays activated after a tap (sticky hover). Without the media query guard, users on mobile would see the chromatic effect permanently after tapping the logo. The `@media (hover: hover)` guard limits hover effects to devices with a true pointing device.

**Why `upgrade-insecure-requests` in CSP?**  
This directive instructs browsers to upgrade any HTTP sub-resource requests to HTTPS automatically, providing a defense-in-depth layer against accidental mixed content. It does not replace HSTS but complements it.

**Why add Nominatim to `connect-src`?**  
`src/components/GigEditDialog.tsx` makes a direct `fetch()` call to `https://nominatim.openstreetmap.org/search` for geocoding gig venues. Without this entry in `connect-src`, the fetch would fail silently with a CSP violation, breaking venue coordinate lookup in the admin.


## 2026-11-30 — Discovery is not equivalent to ranking
An overlay and a listing are not a canonical release document. Use persistent CMS identifiers, linked server-rendered pages, actual track data and one shared path helper. Treat crawl access, indexing and AI citations as separate outcomes. Never invent credits or reviews.

## 2026-11-15 — privileged mutations and audit evidence must commit atomically

A PostgREST `.insert()` can return `{ error }` without throwing, and standalone audit writes after a committed mutation cannot make the original write atomic. Catch-and-ignore audit callbacks therefore create undetectable gaps, while turning them into HTTP errors after success risks duplicate retries. Use a PostgreSQL AFTER ROW audit trigger in the same transaction as the mutation. Do not log keys, license material, contact messages or payment PII; store metadata such as changed column names and record IDs. Preserve history when products are deleted. Privileged routes must assert that the migration is installed before changing data, and use the verified actor in PostgREST request metadata. CI should inject journal failures and prove the parent mutation rolls back.

---
