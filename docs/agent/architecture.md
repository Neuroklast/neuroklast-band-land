# Architecture & Code Structure

## Contact Security Center boundary

`app/_actions/contact.ts` is the only contact submission orchestrator. `lib/contact-security.ts` records bounded metadata as best-effort security evidence without changing the existing Resend outcome or leaking blocked content. `lib/security-center.ts` owns query filters and an atomic review RPC. Admin access uses `admin()` and `/admin/security-center` is included in the MFA route registry. MCP tools reuse the current OAuth client allowlist, admin role, recorded MFA consent and rate limit via `authenticateMcp()`. Never expose security events via editorial collection APIs.

`supabase/security-center.sql` adds RLS-enabled, public-inaccessible event and audit tables; the same definitions live in canonical `supabase/schema.sql` for idempotent application. Deploy migration first. HMAC request identifiers rotate daily and raw request IPs/UA strings do not enter the event ledger. The existing cron purges 30-day events and 90-day review audits. Network intelligence stays off until security privacy review. See `docs/SECURITY_CENTER.md`.


## Public background and roster ownership

The homepage resolves both saved image and video via the shared R2 helpers before using the existing public compositor; mobile retains a static asset and never loads the desktop background MP4. Membership status classifies already-visible rows and must never replace the public visibility filter. Apply the additive schema before deploying new reads.


## Mandatory architecture quality

**No lazy or dirty fixes, under any circumstances.** A change must repair the owning architectural boundary, not patch the nearest component until the visible symptom disappears. Apply the canonical [engineering standard](../../AGENTS.md#mandatory-engineering-standard-no-quick-fixes).

- Shared concerns belong in a **single typed contract** or owned service, with every route/action consuming it and contract tests preventing divergence.
- Do not substitute fake contexts, dummy setters, validation-only `ok` responses or schema-error string sniffing for a real domain interface.
- Distinguish successful empty data from database/query failure, and durable success from best-effort secondary work.
- Keep asynchronous maintenance out of ordinary request boot paths. Provide idempotent workers, leases, retries and operator-visible failure states.
- Test failure modes and migrations, not just the happy path. Preserve compatibility deliberately and remove obsolete bridges when the migration has been validated.
- Existing violations, severity and owner proposals are recorded in [the 2026-11-15 architecture audit](../ARCHITECTURE_DEBT_AUDIT_2026-11-15.md); none is waived by being listed.

## Stack

Next.js App Router (public + admin), Supabase (`site_config`, content tables, auth), Cloudflare R2, Resend. Legacy root `api/` remains for some proxies (rate-limited via Upstash) — prefer `app/api/**` for new routes.

**Never dual-mount the same path:** root `api/<name>.ts` can shadow `app/api/<name>/route.ts` on Vercel. Public `/api/geo` is App Router only. Partner SVG rewrite is `/api/partner-logo` (R2/Supabase SVGs only + SSRF guard) — public `*.r2.dev` has no CORS. Secret Terminal is `app/api/terminal/route.ts` (do not add a root `api/terminal.ts`).

**Public Supabase reads:** use `createPublicClient()` from `lib/supabaseServer.ts` (cookie-less anon). Do not use `createClient()` (cookie session) for homepage/browse content — admin JWT skew must not blank the public site.

**Caching rule (ISR, 2026-09):** `createClient()` reads `cookies()`, which silently forces **every** route dynamic and neutralises all `revalidate` exports — a pageview then costs 12-17 PostgREST queries and zero CDN cache. Rules:
- Root layout, `site-config-bootstrap`, legal shell/pages, `news/[slug]` (+ `generateStaticParams`), `/api/sitemap`, `/api/og`, `/api/analytics` use `createPublicClient()`; public pages ship `revalidate = 60`.
- Pages that must stay request-dynamic (searchParams like the homepage `adminPreview`): wrap DB reads in `unstable_cache(fn, [keys], { revalidate })`.
- Admin mutations revalidate the public tree: `revalidatePath('/', 'layout')` in `runAdminAction`.
- Edge bot shield: `proxy.ts` returns 403 for UA matches in `lib/crawler-blocklist.ts` before render (extend the list, keep Googlebot/Bingbot/link-preview agents allowed); mirror in `public/robots.txt`.
- `.supabase.co` media is never rendered (`lib/r2.ts`, `lib/image-cache.ts`, `lib/partner-logo-white.ts`). R2 public-host rewriting stays supported. Neither the obsolete legacy media migration nor an R2 inventory reconcile runs on function startup. Reconciliation is explicitly triggered by an administrator from `/admin/data` after previewing the changes.

## Import paths

## Safe legacy migration boundary (2026-10-29)

The `src/` tree still includes Vitest tests and legacy modules. The live animation stylesheet now lives at `styles/animations.css`, used by `app/globals.css` and the legacy `src/index.css` bridge. Do not treat the remaining tree as unused. Use `npm run audit:architecture` (read-only) to inventory byte-identical duplicates and reject new runtime TS/JS imports into `src/`. See `docs/REFACTOR_AUDIT_2026-10-29.md` for the staged migration plan. Do not bulk-remove mirrored files. `npm run audit:legacy` reports literal static importers for identical source mirrors; results are advisory and never trigger deletion. The canonical `lib/fetch-retry.ts` and `lib/contrast.ts` are shared by retained legacy consumers.

Root-level `components/`, `hooks/`, `contexts/`, `layouts/`, `lib/`, `cms/`, `app/` are canonical `@/*` targets. Mirror `src/` only where migration bridge requires it.

## Canonical root modules after mirror cleanup (2026-10-29)

The root `components/`, `hooks/` and `lib/` directories are authoritative for files that previously had byte-identical legacy counterparts. After verified SHA parity and static-import inventory, 16 redundant `src/` copies were removed; root implementations remain unchanged. The new test requires the inventory to report zero exact mirrors. Non-identical legacy modules remain out of scope until their dynamic and static consumers are understood.

## Background performance budget

Shared helpers in [`lib/canvas-perf.ts`](../../lib/canvas-perf.ts):

| Helper | Role |
|--------|------|
| `getCanvasDpr(perfMode)` | Cap 1.0 (perf) / 1.25 (default) |
| `shouldSkipFrame` / `targetFpsForRuntime` | Idle 24–30 FPS; scrolling 12–15; hidden = 0 |
| `subscribeScrollActivity` | Passive window scroll → isScrolling flag |
| `resolveBackgroundPerfMode` | Mobile / video / image / heavy types → `perfMode` |

Heavy types: matrix, terminal, data-stream, glitch-grid, cloud-chamber, circuit, 3d-model, cyberpunk-hud. Stars/minimal stay full quality on desktop without media. Both BackgroundStacks pass the same policy.

**Image vs video exclusivity (public `BackgroundStack`):** render the static background image only when `resolveActiveBackgroundVideoUrl` returns nothing for the current viewport. Active video must not leave the image layer at opacity underneath. Mobile `mobileVideoMode: 'off'` → image fallback on mobile while desktop video can remain on.

## PageLayout (required)

Every public page uses [`layouts/PageLayout.tsx`](../../layouts/PageLayout.tsx). Slots:

| Slot | Use |
|------|-----|
| `backgroundLayers` | Fixed backgrounds |
| `nav` | `SiteNav` |
| `children` | `<main>` content |
| `footer` | `SiteFooter` |
| `globalEffects` | CRT, noise, vignette |
| `overlays` | Modals (releases, contact) |
| `system` | Cookie consent, loading |

Admin shell (`app/admin`) is exempt — uses `data-admin-ui="true"`.

## Z-index

Use CSS tokens from `src/layers.css` / `src/lib/layer-contract.ts` only — **no raw z-index numbers**.

| Token | Value | Usage |
|-------|-------|-------|
| `--z-content` | 10 | Sections, footer |
| `--z-nav` | 30 | Navigation |
| `--z-overlay` | 50 | Modals |
| `--z-system` | 60 | Cookie banner |

Section-local effects need `isolation: isolate`.

## IoC (leaf components)

UI sections/cards receive data via props — no direct context reads in leaf components. Contracts: `src/lib/component-contracts.ts`.

## Schema-driven admin (legacy panel)

| Registry | File |
|----------|------|
| `FIELD_REGISTRY` | `cms/schemas.ts` |
| `SECTION_REGISTRY` | `lib/sections-registry.ts` |
| `DESIGN_REGISTRY` | `lib/sections-registry.ts` |

New CMS fields → `FIELD_REGISTRY`. New section fields → `SECTION_REGISTRY`. Footer **styling** → `DESIGN_REGISTRY`.

## Supabase site config (canonical for public site)

Key-value rows in `site_config`. Public homepage and legal pages read from here.

| Key | Purpose |
|-----|---------|
| `legal` | Operator identity + privacy override — see [security.md](./security.md) |
| `footer` | `legalNoticeUrl`, `privacyPolicyUrl` |
| `appearance`, `hero`, `sections`, … | Site chrome |
| `catalogue_sync` | Artist IDs for iTunes / Spotify / Discogs bulk import |

Admin edits via `app/admin/_actions/siteConfig.ts` → `update_site_config` action.

## Sync-job API contracts (2026-10-29)

The seven supported job types and their initial states are defined once in `lib/sync-job-types.ts`. Creation (`app/api/sync-jobs/route.ts`) and protected read-only polling (`app/api/sync-jobs/active/route.ts`) share it. Keep the admin authorization before parsing, preserve the existing no-store response, and validate any new type in this shared contract and its tests. No private database functions should be imported into the pure contract module.

## Release enrichment (Supabase)

| Layer | File | Role |
|-------|------|------|
| Tracklists | `lib/release-enrichment.ts` | Spotify → Discogs → iTunes; respects `manually_edited` |
| Streaming links | `lib/release-streaming-enrichment.ts` + `lib/odesli.ts` | Odesli merge into `streaming_links` |
| Cron | `app/api/releases-track-enrich/route.ts` | Daily batch (15 releases/call) |
| Admin | `app/admin/_actions/releaseTrackEnrichment.ts` | Manual + bulk triggers |
| Async jobs | `sync_jobs` table + `app/api/sync-jobs/**` | Chunked Spotify/Discogs import, purge+sync |

Schema: `releases.tracks`, `tracks_source`, `last_enriched_at`, `manually_edited`.

## Sitemap

`/sitemap.xml` is a rewrite to `app/api/sitemap/route.ts` (`next.config.mjs` + `vercel.json`). The route adapter owns the cookie-less public Supabase reads (active records only), existing limits and ordering, parallel fetches, response caching and `revalidate = 300`. Pure XML escaping, static and localized legal URLs, news/gig/plugin/soundpack URL mapping live in `lib/sitemap-entries.ts`. Gig entries reuse the public `buildGigSlugMap`; no event date should be emitted as `lastmod`. Keep the order **static → legal → plugins → soundpacks → gigs → news** and retain the existing XML and cache headers. Unit tests: `lib/sitemap-entries.test.ts` and `lib/sitemap-route-contract.test.ts`. **Never** add `public/sitemap.xml` — a static file shadows the rewrite.

## Legal pages

- `/legal-notice` — templates in `lib/legal-templates.ts`
- `/privacy-policy` — admin override: `site_config.legal.privacyPolicyCustom`
- Editor: `/admin/legal`

Do not reintroduce impressum overlays or `admin:settings.legal` KV paths.

### Release cover priority (2026-09-01)

Cover source priority is **iTunes > Spotify > Discogs** (`coverSourceScore` 100/60/40 in `lib/release-cover-art.ts`). `resolveMergedCoverUpdate` adopts the higher-priority cover and discards the losing R2 object. `shouldImportCoverFromSource` allows all three sources. All covers are cached to R2 via `lib/release-cover-r2.ts` (`cacheReleaseCoverToR2`), which both server actions and the async job runner use. When a release has multiple ids, enrichment tries iTunes first, then Spotify, then Discogs (`resolveBestCoverSource` in `lib/release-cover-r2.ts`, invoked during the `lib/release-enrichment.ts` pass).

## Direct billing (2026-11-17)

Billing is its own domain under `lib/billing/`. Generated PDF/FODT documents live in private R2 via the shared `getStorageProvider()` abstraction, never the public media bucket. Persistent state is in `billing_` Postgres tables in the canonical `supabase/schema.sql`. Do not generate invoices at cold start or auto-migrate. Number reservation is database-transactional. Do not duplicate monetary calculations in route components. See `docs/BILLING_ARCHITECTURE.md` for state machine and known format limitations.

Billing invoice payment balances are aggregated in the security-invoker `billing_invoice_balances` view and served only to authenticated administrator endpoints. Every year requires an explicitly confirmed sequence. The CSV ledger export is read-only and excludes tax-filing or DATEV claims. See `docs/BILLING_ARCHITECTURE.md`.

- Contact sender rules use `contact_sender_blocks` with unique kind/value and transactional audit RPC; the public form checks the canonical server-side lookup before any persistence or Resend. Apply the additive schema before application deployment.
