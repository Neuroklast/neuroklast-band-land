# Admin Patterns

## Mandatory clean admin implementation

**Lazy and dirty fixes are prohibited.** Follow the [root engineering mandate](../../AGENTS.md#mandatory-engineering-standard-no-quick-fixes), not a one-off page or action patch. Treat every admin operation as a complete contract across authentication, authorization, validation, mutation, confirmation, persistence and audit.

- No `{ ok: true }` without actual execution and checked storage results. Validation-only dispatchers must identify themselves as validation-only, not executable commands.
- No partial `AdminActionContext` built from `{} as Type` or inert setters. Use accurately typed contexts with explicit capabilities.
- No editable fallback data after an unsuccessful Supabase read; distinguish successful absence, loading and error. Never permit overwriting unknown live config.
- No silent failure of contact, product, licence, release, security or admin audit events. Separate best-effort UI conveniences from durable business effects.
- No scattered MFA/server-error redirect handlers. MFA is a mandatory login step for every admin page; preserve the standalone challenge and independently enforced AAL2 and current verified factor server guards. Extend the canonical policy and regression tests, not page-local special cases.

Tracked violations and remediation criteria: [Architecture Debt Audit A-01, A-02, A-04 and A-11](../ARCHITECTURE_DEBT_AUDIT_2026-11-15.md).

## Band member status and publication

Membership (`current` / `former`) and website visibility (`members.active`) are independent. Changing a member's status does not delete the record, alter its photo or biography, or change the visibility toggle. Only visible profiles reach the public biography, which groups current and former members separately. The legacy roster import does not overwrite or remove former members. Apply the additive schema before shipping the application; existing records keep their visibility and default to current until an admin explicitly changes their status.

## Background editor video presentation and preview/save boundary (2026-10-29)

The site-wide `BackgroundConfigEditor.tsx` owns all media/path state, `useUnsavedChanges`, `broadcastAdminDraft('background')`, `updateSiteConfig` saving and post-save refresh. Controlled display sections have been extracted: `BackgroundDesktopVideoControls.tsx` for the desktop video enable switch, picker and opacity; `BackgroundMobileVideoControls.tsx` for the mobile 'same', 'separate', 'off' selector and conditional video picker; `BackgroundOpacitySlider.tsx` reuses original Radix slider markup. Keep existing picker R2 prefixes, scrub variants, labels and CSS. The parent remains responsible for automatically enabling desktop video after successful upload and clearing errors.

`lib/admin-background-payload.ts` deliberately exports **different** `composeBackgroundPreview(fields)` and `composeBackgroundSave(fields)`: in the preview an empty media path/URL is `undefined` (omitted by JSON), whereas storage uses `null`. In save mode mobile paths/URLs are always null unless `mobileVideoMode === 'separate'`; the preview still retains the unselected media fields. Preserve this distinction and the exact field ordering, dirty snapshot and existing server action. Tests: `lib/admin-background-payload.test.ts`, `src/test/background-video-controls.test.tsx`, `src/test/background-editor-video-integration.test.tsx`.

## Hero editor atomic draft state and save payload (2026-10-29)

`HeroConfigEditor.tsx` now owns a single `useReducer(heroEditorReducer, currentValue, createHeroEditorDraft)` persisted draft rather than separate state hooks. Pure transitions in `lib/admin-hero-draft.ts` handle text/slider patches, nested PowerGlitch changes, atomic wordmark/background media resolve/reset/clear and the boot toggle. Parent still owns transient `status`, `errorMsg`, saved snapshot, `useUnsavedChanges`, `broadcastAdminDraft('hero')`, `updateSiteConfig`, and the save refresh. Existing `HeroWordmarkControls`, `HeroBackgroundControls` and `HeroGlitchControls` APIs and styles are unchanged.

`composeHeroPayload(draft)` retains every original persisted key in its original JSON order, the full nested PowerGlitch field order, blank media path/URL -> null conversion, and separate preview-only `DEFAULT_HERO_LOGO_URL`. `createHeroEditorDraft` keeps old defaults and legacy logo size parsing, and resolves R2 media exactly as before. A path-only successful media resolution updates the path but **does not** clear/overwrite the URL; reset/clear does. No server mutations belong in the reducer. See `lib/admin-hero-draft.test.ts`, `src/test/hero-editor-reducer-integration.test.tsx`, and earlier media integration tests.

## Hero media controls and preview boundary (2026-10-29)

The hero form now delegates **wordmark upload, desktop/mobile width sliders and responsive previews** to `app/admin/(protected)/site-config/HeroWordmarkControls.tsx`. The separate `HeroBackgroundControls.tsx` owns only the visual markup for the hero background picker and opacity slider. Both are controlled children: media resolution, clearing, errors, upload state, serialized draft and saving remain owned by `HeroConfigEditor.tsx`.

Preserved storage contract: empty media URL/path values save as `null`; the *broadcast preview only* substitutes `DEFAULT_HERO_LOGO_URL` for a missing logo, while the DB payload stores no substitute URL. The wordmark picker is still `hero/logo`, contain, max 4096px. The hero overlay picker is still `hero/background`, 16:9, cover. Preserve both responsive preview rail CSS, image width percentages, reset visibility and exact callback behavior (a path-only resolution does not overwrite the existing URL). The parent still controls `updateSiteConfig`, `useUnsavedChanges`, `broadcastAdminDraft`, status and refresh. Regression tests: `src/test/hero-wordmark-controls.test.tsx`, `src/test/hero-background-controls.test.tsx`, `src/test/hero-editor-media-integration.test.tsx`. No server-side authorization or R2 cleanup belongs in the child components.

## Hero wordmark glitch controls and width migration (2026-10-29)

`app/admin/(protected)/site-config/HeroConfigEditor.tsx` retains the hero form's state, `draftPayload`, unsaved-change snapshot, live preview broadcasts, `updateSiteConfig` server action and post-save refresh. Its PowerGlitch controls (mode Off/Hover/Always, duration, slice count, four checkboxes) now live in the controlled `HeroGlitchControls.tsx`. Existing labels, slider ranges, initial conditional visibility and CSS classes are intentionally unchanged. Callbacks only update parent state and never perform mutations themselves.

The pure `lib/hero-logo-widths.ts` exports `parseHeroDesktopLogoWidth` / `parseHeroMobileLogoWidth` and pins the legacy percentage/REM precedence and rounding/clamp behavior. Desktop default remains 55%, mobile 90%; do not merge the widths or discard legacy `logoMaxHeightRem` / `logoMaxHeight` conversion. Tests: `lib/hero-logo-widths.test.ts` and `src/test/hero-glitch-controls.test.tsx`. This is a behavior-preserving structural change only.

## Appearance editor atomic draft state (2026-10-29)

The editor owns one `useReducer(appearanceDraftReducer, init, createAppearanceDraft)` draft instead of fragmented per-field React state. The pure transitions in `lib/admin-appearance-reducer.ts` support individual `patch` changes, functional overlay animation updates, look/preset selection, readable surface defaults, theme field changes and deduplicated custom presets. A look switch updates the entire public-preview draft atomically rather than scheduling eight independent state setters.

`AppearanceEditor.tsx` still owns save status, error message, unsaved snapshot, the temporary preset-name input, `updateSiteConfig`, live draft broadcast and success refresh. Existing child components and their props have not changed. `composeAppearancePayload(draft)` retains the exact JSON field order, fallback animation and empty favicon values. Tests: `lib/admin-appearance-reducer.test.ts`, `src/test/appearance-editor-reducer.test.tsx`, plus the earlier appearance section/payload tests. Do not put persistence or browser effects in the reducer.

## Appearance visual effects and serialized draft contract (2026-10-29)

The remaining Visual effects accordion is now `app/admin/(protected)/site-config/AppearanceVisualEffects.tsx` (controlled boolean switches and numeric opacity sliders). Its original markup, switch labels, slider ranges, CSS and initially collapsed behavior were retained. All change handlers still belong to the parent `AppearanceEditor.tsx`, as do draft broadcasts, unsaved-change detection, server-action persistence and refresh.

The parent assembles its precise site-config JSON with the pure `lib/admin-appearance-payload.ts` `composeAppearancePayload()` helper. Field order is preserved because the same JSON representation drives dirty comparison, draft broadcasts and saving. Preserve the original empty favicon-to-null conversion and empty animation-pool fallback. Regression tests: `src/test/appearance-visual-effects.test.tsx` and `lib/admin-appearance-payload.test.ts`. Do not move admin authorization or persistence into either presentation module or this helper.

## Appearance editor storage boundary (2026-10-29)
## Appearance editor presentation sections (2026-10-29)

The parent `AppearanceEditor.tsx` owns all React state, `payload`, dirty tracking, `broadcastAdminDraft('appearance', payload)`, existing `updateSiteConfig` submission and save/refresh notifications. Controlled children in the same `site-config` folder render the original controls with identical labels, CSS classes, accordion defaults and handlers:

- `AppearanceQuickStart.tsx`: looks, overlay animation pool, built-in/user presets, section surfaces.
- `AppearanceColorsFonts.tsx`: color fields, font settings, font-size controls, Favicon `MediaSourcePicker`.
- `AppearanceOpacitySlider.tsx`: shared original Radix slider markup, also used by Visual effects in the parent.

State setters and domain callbacks are passed down; **do not** move saving, Supabase mutations, transient errors or public draft broadcasts to the child components. Tests in `src/test/appearance-editor-sections.test.tsx` cover interactions, overlay pool toggles, favicon callbacks and editor layout contracts. This is a structural extraction, not a redesign.



The appearance admin screen at `app/admin/(protected)/site-config/AppearanceEditor.tsx` renders the controls, tracks unsaved changes, broadcasts preview drafts and invokes the unchanged `updateSiteConfig` server action. Its persisted storage defaults and theme/overlay parsing now live in the pure `lib/admin-appearance-config.ts` module; use `parseConfig()` when initializing the editor. Preserve all previously accepted fields, defaults, user presets, the `zardonic-industrial` legacy look alias and fallback clip animation pool. `lib/admin-appearance-config.test.ts` verifies backwards compatibility. **Do not** add Supabase writes, revalidation or browser side effects to the pure parser.


## Shared admin visibility and remote media imports (2026-10-29)

Six protected list toggles (gallery, media, members, partners, products, releases) delegate only their visual state and optimistic rollback to `app/admin/_components/AdminVisibilityToggle.tsx`. Each wrapper still calls its original server action. Preserve the distinct accessibility labels and hover behavior. Do not move authorization, database mutations or revalidation into the UI.

Image/video URL imports share `lib/remote-media-download.ts` for the **SSRF-guarded** fetch, timeout and content-size check. Media-specific URL validation, MIME allowlists, image optimization, prefixes and R2 writes stay in `cacheRemoteImage.ts` and `cacheRemoteVideo.ts`. Tests validate header parity, HTTP/content-type errors and abort behavior.

## News ordering

`/admin/news` renders `NewsSortableTable` using existing `@dnd-kit` sortable sensors; only the grip initiates drag. The full list, including inactive posts, is submitted to `reorderNewsPosts(orderedIds, expectedIds)`. The server action validates UUID sets, requires the current admin session and calls the service-role-only `reorder_news_posts` RPC. The RPC locks the table, compares its current sorted IDs to the previous order and updates all `display_order` values in one transaction. A mismatch aborts without partial writes. The list rolls back and shows a message if saving fails. The public homepage orders by `display_order`, then `published_at` and ID. New posts are inserted before the first existing post; editing a post does not overwrite ordering. Numeric sort controls have been removed from the news forms.

## AI content review

New MCP release creation is published only upon MFA-backed admin approval, including older pending requests that have `active=false`. Other content creation remains draft-only. The review slider immediately advances on Accept/Reject while server actions complete, tracks pending writes and restores an item with an actionable failure notice if approval fails. Do not show optimistic success before the RPC confirms it. An unload warning protects in-flight operations from accidental page closure. Release create approval sets `manually_edited=true` to prevent subsequent sync overwrites.


**Viewport-fit exception:** `/admin/ai-content` opts out of the shell's ordinary main-page scrolling. The page and ReviewSlider use a bounded `h-full min-h-0` flex layout. The queue and the proposal header are compact; the action footer is `shrink-0` so Back/Reject/Accept/Skip remain visible without page scrolling. At most four short field highlights appear on the card (only the first two on narrow screens). Full fields, previous snapshots, technical JSON and recent decisions open as separate scrollable dialogs, never as tall content below the footer. Keep the review server action, MFA checks and deletion-confirmation semantics unchanged. All other admin routes continue using regular main scrolling.


The protected admin sidebar puts AI Content Review (`/admin/ai-content`) and AI Integrations (`/admin/integrations`) in the dedicated AI group. The review page renders only one proposal at a time through `ReviewSlider`, including field-wise before/after comparisons and a collapsed raw JSON view. Skip/Back, arrow keys and touch swipes never mutate state. Accept/Reject use the existing `reviewMcpContent` server action with AAL2 MFA and PostgreSQL atomic approvals; successful decisions advance the queue. Permanent deletion keeps a second confirmation. Back does not roll back an already committed decision. Review history remains available in a disclosure below the card.

## Two admin layers

| Layer | Storage | UI |
|-------|---------|-----|
| **Next.js admin** (primary) | Supabase tables + `site_config` | `app/admin/**` |
| Legacy AdminPanel / CMS | KV `admin:settings`, `zd-cms:*` | `AdminPanel.tsx`, `cms/AdminShell.tsx` |

New public-facing config → **Supabase `site_config`**, not KV.

Look & Feel tabs: Theme, Background, Hero, Loader, Sections, Site Text, **Terminal**. Terminal JSON key: `terminal` (`commands`, `secretCode`, `morseCode`) via `lib/terminal-config.ts`. Command files upload to R2 (`fileStoragePath`); included in full `site_config` backups and legacy `site-config-content` import (`terminalCommands` / `secretCode` / `terminalMorseCode`).

## Auto-optimized scroll background videos

The desktop and separate-mobile selectors in Background use VideoSourcePicker(scrubVariant).
The admin browser transcodes MP4/WebM/MOV with @ffmpeg/ffmpeg (single-threaded
@ffmpeg/core 0.12.10) to 30 fps H.264/yuv420p MP4 with a 6-frame GOP, no B-frames
and faststart. The build-time prebuild/predev script copies core assets into
public/vendor/ffmpeg-core (UMD wrapper, worker and core) so neither third-party scripts nor FFmpeg services
run on the public site. This works on Vercel without invoking FFmpeg server-side.
Maximum input/output is 50 MB. Encoding can consume significant browser CPU
and memory. On failure the old video remains selected and raw input is NOT published.

URL/Drive imports are fetched by the existing SSRF-guarded cache action into a
random temporary R2 key, read through an admin-authenticated same-origin streaming
route, then optimized and uploaded; the temporary object is deleted in finally.
Regular product video uploads are NOT transcoded. A separate manual Save background
is still required to persist the selected URL in site_config.

@ffmpeg/core is GPL-2.0-or-later. See docs/FFMPEG_CORE_LICENSE.md and comply with
the source/license distribution requirements before deploying.

## Shared editor navigation and scroll layout

The protected admin shell uses one scroll container for the content area and a separately
scrollable sidebar, sized to the viewport. Do not add nested page-height containers
(`min-h-screen`, `h-screen`) to editor pages.

Shared editor components:

- `AdminEditorLayout`: section navigation. The regular layout has a sticky local
  sidebar on wide screens, and a horizontal navigator on smaller screens. Use
  `compact` for a wrapping, sticky navigation bar in constrained contexts such
  as split preview editors.
- `useAdminEditorTab`: stores the selected section in `?tab=`, supports
  back/forward, and changes sections without a server-side navigation.
- `AdminSaveBar`: viewport-bottom action area with `formId`, dirty state,
  busy state and save status.

The plugin detail editor is the reference implementation. **Keep core form
sections mounted while hidden**: the product page, media, and pricing are saved
by a single `FormData` request, so conditional unmounting would drop values
from other sections. Signing keys, releases, and licences retain their own
actions and are not submitted by that form. Media/feature reorder and uploads
must set the dirty flag, not only native input change events. A refresh caused
by a key or visibility action must preserve an unsaved product draft.

Keep editor navigation and save status usable at narrow widths and at high
browser/Windows zoom. Each editor may supply its own saved-data mutation.
Do not replace the existing site-config editor actions with plugin actions.

## Site config mutations

`updateSiteConfig` in `app/admin/_actions/siteConfig.ts` validates the `update_site_config` command through `validateAdminActionAsAdmin`, then performs the real checked database write inside `runAdminAction`. Validation is not execution.

Revalidate paths include `/`, `/legal-notice`, `/privacy-policy` after saves.

## Image uploads (hero / media)

Crop → `encodeCanvasForUpload` (WebP, size-capped) → Server Action `uploadOptimizedImage` → R2.

**Object keys are content-addressed** (`lib/r2-object-key.ts`): the key is the sha256 of the exact stored bytes, `${prefix}/${HASH}.${ext}` — not `Date.now()`. Same content → same key, so after an R2 bucket move the DB reference stays valid and only the host changes (`canonicalizeR2MediaUrl` rewrites it at render time). Different content → different key, so the "replace deletes the previous R2 object" logic still works. Browser-signed PUT and multipart uploads hash client-side via Web Crypto; server actions hash the optimized buffer. `createSignedUploadUrl` no longer appends a timestamp — the caller supplies the full content key.

**The target bucket is resolved server-side, never by the client.** `createSignedUploadUrl(objectKey)` (`app/admin/_actions/r2Upload.ts`) ignores any client bucket and always signs against `MEDIA_BUCKET` (= runtime `process.env.R2_BUCKET_MEDIA`). Do not add a client-supplied `bucket` param back: client components read `MEDIA_BUCKET` from `lib/constants.ts`, where `process.env` is unavailable in the browser bundle, so it falls back to the hardcoded default (`neuroklast-media`) — which typically has no CORS rule, silently breaking presigned PUT uploads while the env var points at a correctly-configured bucket.

**Downloadable media** (`/admin/media`) is the exception: `FileSourcePicker` uploads **originals** (JPEG/PNG/WebP/GIF, PDF, ZIP, MP3/WAV) via signed PUT or multipart. Do not run press-kit files through the crop→WebP path.

EU-jurisdiction buckets (this project) must use `{accountId}.eu.r2.cloudflarestorage.com`. `createR2S3Client()` / `r2S3Endpoint()` in `lib/r2-s3-client.ts` default to `eu`; set `R2_JURISDICTION=global` only for a non-jurisdiction bucket. `R2_BUCKET_MEDIA` is the bucket **name** (`neuroklast-media`), not `eu_neuroklast-media`.

Always pass `requestChecksumCalculation: 'WHEN_REQUIRED'` to every R2 `S3Client`. `@aws-sdk/client-s3` ≥ v3.609 appends a flexible CRC32 checksum (`x-amz-checksum-crc32` / `x-amz-sdk-checksum-algorithm`) to presigned `PutObject` URLs by default; Cloudflare R2 does not accept it, so browser PUTs fail with `net::ERR_FAILED` / "failed to fetch" *even after* the bucket CORS preflight passes. The flag only suppresses the checksum — set it on `r2Upload.ts`, `lib/storage/r2.ts`, `r2-multipart.ts`, `r2-inventory.ts` and `/admin/health`. The R2 bucket CORS policy must still allow `PUT` + `Content-Type` (and expose `ETag`) from the admin origin or the preflight `OPTIONS` is blocked before R2 is ever reached.

- Next `experimental.serverActions.bodySizeLimit` = **4mb** (default is **1mb** — full-res PNG crops hit this and show production **React #441** / 413).
- Client guard: `SERVER_ACTION_IMAGE_UPLOAD_MAX_BYTES` (~3.5 MB) in `lib/optimize-image-constants.ts`.
- Do **not** export crop as raw full-res PNG for upload.

### Replace → auto-delete previous R2 object

`MediaSourcePicker` / `VideoSourcePicker` call `deletePreviousR2ObjectIfReplaced` **only after** a successful new upload or remote cache. The new path is committed first; delete failures do not roll back the new media (status warns). Manual **Delete upload** still available. **Clear selection** never deletes storage.

## AdminActionRegistry

`lib/admin-action-registry.ts` is a **typed command catalogue**, not a general database executor. Local UI actions have executable `execution: 'local'` handlers. Every persistent command uses `execution: 'server'` with **no fake execute callback**. Next.js server actions call `validateAdminActionAsAdmin` for schema/disclosure checks, then execute the real write with the correct auth and error checks. Calling `dispatchAdminAction` on a server command returns an explicit error, never `ok: true`. Tests: `src/test/admin-action-registry.test.ts` and `src/test/admin-action-validation.test.ts`.

### Release & data maintenance actions

| ID | Disclosure | Purpose |
|----|------------|---------|
| `enrich_release_tracks` | basic | Single-release tracklist + Odesli enrichment |
| `enrich_all_release_tracks` | basic | Batch enrichment (limit param) |
| `purge_releases` | expert | Delete **all** releases, including manually edited (hard reset) |
| `purge_gigs` | expert | Delete all gigs |
| `factory_reset` | expert | Hard wipe of all editorial tables + restore default `site_config`; requires echoing `neuroklast-factory-reset` (client) and optional R2 media wipe (`lib/factory-reset.ts`) |
| `reset_release_tracklists` | expert | Clear tracks on auto-synced releases |
| `purge_and_sync_releases` | expert | **Hard reset**: delete **all** releases (incl. manual), Spotify sync + enrichment |
| `purge_and_sync_gigs` | expert | Purge + Bandsintown sync |
| `rewrite_media_hosts` | expert | Rewrite stored R2 / `wsrv.nl` URLs onto current `R2_PUBLIC_HOST` (host-only; keys unchanged) |
| `reconcile_r2_media` | expert | List live R2 objects and rewrite DB URLs when the **filename** or **content hash** uniquely matches (re-uploads / prefix changes); backfills `content_hash` columns |
| `spotify_sync` / `discogs_sync` / `itunes_sync` | basic | Catalogue bulk import |
| `release_external_sync` | basic | Per-release ID sync |

Server actions: `app/admin/_actions/releaseTrackEnrichment.ts`, `dataMaintenance.ts`, `releaseExternalSync.ts`.

Authenticated admin dispatches use `dispatchAdminActionAsAdmin()` (`expert` disclosure). Real auth is `requireAdmin()`.

## Data import / export (`/admin/data`)

Full-site JSON backup of **editorial** tables via `lib/site-data-backup.ts`:

- **Included:** `releases` (all rows, including `manually_edited` and inactive), `news_posts`, `gigs`, `gallery`, `media_downloads`, `bio`, `partners`, `social_links`, `music_highlights`, `merchandise`, `soundpacks`, `products`, every `site_config` key.
- **Excluded:** `api_secrets`, `profiles`, `analytics_events`, `sync_jobs`, `newsletter_subscribers` (PII). R2 media is referenced by URL, not packed into the JSON.
- **Export:** `GET /admin/data/export` (admin session). Service-role client + paginated `select('*')` so the dump is not capped at 1000 rows and is **not** inlined into the admin HTML (old `data-export-json` embedding truncated large catalogues).
- **Import:** upsert by `id` / `site_config.key`. Accepts v1 aliases (`social`, `config`, `musicHighlights`, lone `bio` object). Empty unique IDs (`itunes_id`, …) are stored as `NULL`. Does **not** delete rows missing from the file.

Do not add a second backup format; extend `SITE_BACKUP_SECTIONS` when a new content table appears.

### R2 host rewrite + bucket reconcile (manual maintenance)

JSON import copies `storage_path` + leftover `*_url` values — not R2 objects. After a re-upload, **keys often change** (dropped prefixes, new timestamps), so swapping only the `pub-….r2.dev` host still 404s.

`/admin/data` → **Match files in current R2 bucket** lists the live bucket, then updates rows when the filename **or content hash** uniquely matches (exact key → suffix → unique basename → content hash). Content-hash matching reconnects rows that changed prefix **and** basename; ambiguous names are skipped. Host-only rewrite remains as a fallback when keys did not change. The reconcile also **backfills the `content_hash` columns** on media tables so future lookups are O(1) by hash.

Reconciliation is **manual only**. An authenticated administrator opens `/admin/data` → **Match files in current R2 bucket**, reviews the dry-run, and explicitly applies the changes. Check `R2_PUBLIC_HOST` on `/admin/health` first. It never runs during serverless startup, deploys, module imports or GET requests. This prevents repeated cold-start Supabase fetches, implicit full-bucket scans, and unexpected database writes.

The protected `GET /api/r2-reconcile` is **read-only** (dry-run). `POST /api/r2-reconcile?dryRun=1` also previews; only authenticated `POST /api/r2-reconcile` applies. `/api/media-fix` remains a non-mutating compatibility endpoint with no replacement. Logic: `lib/r2-inventory.ts`, `lib/r2-reconcile.ts`, `lib/media-fallback.ts`.

Manual reconciliation requires server-side `R2_PUBLIC_HOST`, `R2_BUCKET_MEDIA`, `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `NEXT_PUBLIC_SUPABASE_URL`, and `SUPABASE_SERVICE_ROLE_KEY`. A `TypeError: fetch failed` while reading Supabase `site_config` is not evidence of an R2 S3 failure.

### Async sync jobs

Long catalogue / maintenance syncs use `sync_jobs` (Supabase) + API workers:

| Route | Purpose |
|-------|---------|
| `POST /api/sync-jobs` | Start job (`discogs_sync`, `spotify_sync`, `purge_and_sync_*`) |
| `GET /api/sync-jobs/[id]` | Poll status |
| `POST /api/sync-jobs/[id]/tick` | Process one chunk (cron self-chain + reap cron) |

UI: `CatalogueSyncClient`, `DataMaintenanceClient` + `hooks/useSyncJobPoll.ts`.

## Data maintenance UI

`/admin/data` → `DataMaintenanceClient.tsx` — AlertDialog confirmations, progress for batch enrichment.

## Look & Feel live preview

`AdminPreviewPane` (`app/admin/_components/AdminPreviewPane.tsx`) wraps site-config tabs:

| Control | Behaviour |
|---------|-----------|
| Editor only / Split preview | Hide or show the public iframe |
| **Desktop / Mobile** | Constrains iframe width (mobile = 390px) so CSS media queries fire — hero `logoWidthPercentMobile`, mobile nav, etc. |
| Refresh | Reload iframe + draft broadcast |
| New tab | Open `/?adminPreview=1` |

Drafts: `broadcastAdminDraft` → public `AdminDraftListener` in the iframe. Save still required for production.

## Legal editor

`/admin/legal` — `LegalConfigEditor.tsx`. Draft preview: `broadcastAdminDraft('legal', ...)`.

Footer URL fields: Site Config → Footer & Legal tab.

## Undo / analytics (legacy)

`AdminPanel.tsx`: undo stack (max 50). Analytics gated by `adminSettings.analytics.*` + cookie consent.

## Catalogue import — idempotency (2026-09-01)

- The async job runner seeds `existingIds` from the DB every import tick and reuses the mutated Set, so re-imported `itunes_id`/`spotify_id`/`discogs_id` never re-`INSERT` (`lib/sync-job-runner.ts`). An `INSERT` that still hits the unique constraint is resolved as a backfill in `importCatalogueBatch`, never an error (`lib/catalogue-import.ts`).
- The job lock is an atomic conditional UPDATE (15 min stale window), so a long tick or a redundant tick cannot run the import twice.
- Track backfill is skipped for `manually_edited` releases.
- Every catalogue import's enrichment phase also backfills missing cover art (iTunes → Spotify → Discogs) onto R2 automatically — no separate backfill button/job exists (`lib/release-enrichment.ts` + `lib/release-cover-r2.ts`). The manual "Enrich / Consolidate / Reset / Backfill" repair buttons were removed from the Catalogue Sync screen; imports now self-heal.