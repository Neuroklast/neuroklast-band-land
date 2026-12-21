# Security & GDPR

## Contact Security Center: minimization and security contract

- Only form submissions trigger security-event capture, not general browsing. No canvas/WebGL/font fingerprinting, persistent device ID, raw IP/UA or cross-site tracking is collected.
- Daily HMAC pseudonyms from `RATE_LIMIT_SALT` allow short-term correlation only. Geo/ASN/browser labels and Unicode obfuscation flags are uncertain metadata, not human identities or proof of culpability.
- Optional IPinfo request privacy classification requires ALL of `SECURITY_IP_INTELLIGENCE_ENABLED=1`, `SECURITY_IPINFO_COMPLIANCE_APPROVED=1`, plus `IPINFO_TOKEN`. `IPINFO_API_MODE` selects plus/max/core/custom; without the correct paid data rights the result remains unknown. Default to disabled and `unknown`; do not infer `none` without provider evidence or block solely for VPN status. Before enabling, verify Art. 6(1)(f) legitimate-interest assessment, DPA, transfers, Article 13 transparency and necessity under § 25 TDDDG for any later high-entropy client collection.
- Tables have RLS enabled, public grants revoked, only service-role access. Admin and MCP require verified admin and MFA; reviews are transactional RPCs with actor/client/reason audit.
- Security events expire at 30 days, review audits at 90 days via the existing CRON_SECRET-protected retention job. Distinct support-message retention remains in effect.
- New Security Center or risk-provider failures may not falsely claim contact delivery succeeded or silently bypass a mandatory security gate. Event logging best-effort status is documented; prevent raw diagnostic details from leaking.
- Security Center classification is never grounds to identify, shame, blacklist or report a natural person without separate, verified evidence.


## Admin video worker

The exact authenticated FFmpeg Worker response owns a narrow policy that permits same-origin scripts and WebAssembly compilation without JavaScript eval, inline JS or nested workers. The other assets and public routes keep the standard policy. Authorization and private no-store asset delivery still apply, and FFmpeg binaries remain outside the public directory.


## Former member visibility

Former is a membership state, not publication permission. Keep the existing anonymous RLS and homepage visibility filter. A legacy importer must not update or delete a former profile or implicitly publish an existing profile. Membership changes via MCP retain existing editorial approval and MFA.


## Security and audit completeness: never use dirty fixes

The [mandatory root-cause engineering standard](../../AGENTS.md#mandatory-engineering-standard-no-quick-fixes) applies especially to auth, MFA, financial transactions, licences, customer data and auditing. **No silent security or audit failures, fake success responses, disabled guards, local-only security evidence or ad hoc bypasses.** Check returned Supabase `error` objects, not just thrown exceptions. Design atomic, audited mutations or a durable, monitored outbox when events cannot be committed together.

Differentiate unauthenticated, forbidden, invalid, conflicting and unavailable responses. Refuse to claim a protected operation succeeded without evidence. Never sacrifice these guarantees to make a page load. See [A-01, A-06 and A-08 in the audit](../ARCHITECTURE_DEBT_AUDIT_2026-11-15.md).

## Embeds (TDDDG / GDPR)

Spotify, YouTube, SoundCloud: **never** auto-load. Two-click consent before `<iframe>`. Spotify must be a static `open.spotify.com/embed` iframe. Do **not** load `https://open.spotify.com/embed/iframe-api/v1` — that script eval()s and production CSP forbids `unsafe-eval`.

YouTube iframes must use `referrerPolicy="strict-origin-when-cross-origin"` because YouTube requires the embedding site's origin in the `Referer` request header (otherwise player error 153). This shares the origin, not the full URL path, with YouTube only after the visitor has consented.

## Public forms

- Contact + newsletter: honeypot (`_hp`), Zod validation, Resend delivery
- Contact subject/body word blacklist: admin-only `/admin/contact-spam` (`site_config.contact_spam_filter`), Unicode whole-word/phrase matching before DB insertion or Resend; the sender sees an explicit spam-suspicion rejection with Impressum fallback. Malformed or unreadable config fails closed. The `site_config` RLS public-read policy excludes `contact_spam_filter`; admin/service-role access remains available. Do not expose rule lists publicly or log rejected message content.
- Rate limits via `lib/rate-limit.ts` (Supabase Postgres, hashed IP + `RATE_LIMIT_SALT`, fail-closed)

## Rate limiting (no Redis)

Distributed, durable rate limiting runs on the **existing Supabase Postgres** (`lib/rate-limit.ts` → `public.rate_limits` + `consume_rate_limit()` in `supabase/schema.sql`).
- Keys are SHA-256(`RATE_LIMIT_SALT` + IP) — never raw IPs (GDPR).
- **Fail-closed** on infra errors. Callers deny the request when Postgres is down. A per-process memory counter would reset on every cold start.
- Set `RATE_LIMIT_SALT` in production — `lib/rate-limit.ts` throws if missing.
- Throttled: admin login, analytics POST, contact, `/api/media-fix`, `/api/partner-logo`, `/api/bandsintown`.

## Storage & consent

- Analytics / tracking localStorage: gated by `CookieConsent` + `lib/consent.ts`
- Functional prefs (theme, locale, sound): permitted without analytics consent
- Import consent helpers from `@/lib/consent`, not from `CookieConsent` in non-UI modules

## Data minimization

Never log plaintext IPs — use hashed IPs (`lib/rate-limit.ts`) where server-side identification is needed. Contact form must not log email/name in production.

## Legal content (Supabase only)

| Field path | Purpose |
|------------|---------|
| `site_config.legal.operatorName` | Legal name |
| `site_config.legal.street` | Street + number (service of process) |
| `site_config.legal.zipCity` | Postal code + city |
| `site_config.legal.email` | Contact |
| `site_config.legal.privacyPolicyCustom` | Full policy override (optional) |

Templates: `lib/legal-templates.ts`. Human reference: [GDPR_COMPLIANCE.md](../GDPR_COMPLIANCE.md).

## Admin auth (canonical)

**Only** native form `POST` → `app/admin/login/submit/route.ts` → `signInWithPassword` via server client → cookies on **same 303 response**.

Never browser `signInWithPassword` + `router.push` (cookie race / redirect loops).

`setAll` must pass Supabase `options` unchanged. Forward `@supabase/ssr` ≥ 0.12 cache headers on all `setAll` sites.

`proxy.ts` copies refreshed cookies onto **every** redirect branch.

**Mandatory admin MFA at sign-in:** the native login POST sends the cookie-bearing 303 directly to `/admin/mfa`, retaining a sanitized admin return path and query. The challenge is outside the protected admin layout; only MFA enrollment and verification use role-only authentication. `lib/admin-mfa-policy.ts` covers every `/admin` page except the login/logout/MFA bootstrap and independent download/action routes. `proxy.ts` restores the verified session on navigation and redirects any missing, stale or unreadable assurance to MFA. The layout, `requireAdmin()`, `isAdminSession()` and `admin()` independently require both current and next levels to be AAL2 plus at least one verified factor from a fresh Auth user/factor response. Supabase Auth JS 2.120.1 initializes nextLevel from currentLevel, so AAL2 alone cannot prove that a factor still exists. Do not copy middleware request override headers to redirects. Reuse that verified session until it expires, the factor is removed or the user signs out. Do not remove individual MCP review, finance or OAuth authorization checks, alter OAuth attestation lifetime, or grant a client publishing authority.

**Login hardening:** the submit route is rate-limited per-IP (fail-closed) and adds a small delay on failed sign-in. It does **not** modify `profiles.role` — admin rows are created in Supabase, never auto-promoted.

**Form gotcha:** Do not `disabled` email/password inputs during submit — only disable the submit button.

Admin accounts must have verified Supabase **Auth MFA (TOTP)**. Accounts without a factor must enroll from the MFA challenge before entering the admin area.

**Change-password** (`/admin/security`): the admin can change their own password in-app. Server action `app/admin/_actions/changePassword.ts` → `requireAdmin()` → verifies `current` via `signInWithPassword` (session email/phone) → `auth.updateUser({ password: next })`. Enforces min-8 chars, match, and new≠current. **MFA-lenient:** if verification fails with an MFA/TOTP error, we proceed anyway because the signed-in session already passed the MFA challenge — an MFA-enabled admin is not blocked. For a change-password from a non-session context (e.g. forgotten password), use the Supabase dashboard (Auth → Users).

## Environment

Document and fail fast on missing security-critical env vars (`RATE_LIMIT_SALT`, Supabase keys, `SECRETS_ENCRYPTION_KEY`).

> This project does **not** use Vercel cron triggers (Vercel Free — no `crons` block in `vercel.json`). `CRON_SECRET` is optional, used only by the internal async sync-job continuation (`lib/sync-job-chain.ts`) bearer fallback, not by any Vercel scheduler.

## CSP (`unsafe-inline` styles)

Production CSP lives in `security-headers.mjs` (imported by `next.config.mjs`), not `vercel.json`. `style-src` includes `'unsafe-inline'` for Tailwind runtime classes and inline theme CSS variables. **Accepted risk** (TD-004). `script-src 'unsafe-eval'` is **development-only** (React Refresh / Turbopack). Production must not allow eval; third-party players that eval (Spotify iframe-api) are replaced with static iframes.

## SSRF

## Shared remote media download (2026-10-29)

Admin image/video cache actions use `lib/remote-media-download.ts` for guarded GET, AbortController timeout, MIME validation and byte-size assertion. The helper **always** calls `fetchUrlWithResolvedCheck`; do not replace it with ordinary `fetch` or move it outside `runAdminAction`. Image imports retain their 20-second/10 MB limits, videos 60-second/50 MB limits and each type's MIME policy.

`app/api/partner-logo/route.ts` and the admin media-fetch actions use `lib/ssrf-guard.ts` (`assertSafeRemoteUrl`): block private/metadata hosts, resolve DNS before fetch, protocol allowlist. `lib/remote-image-url.ts` shares the host blocklist for client-side URL validation.

## URLs — scheme hardening

User/admin-supplied URLs are constrained to `http`/`https`:
- Write-time: a shared `safeExternalUrl`/`safeExternalUrlOptional` guard (`lib/safe-external-url.ts`) on all external-URL schemas/actions (social, partners, gigs, merchandise, soundpacks, media downloads, music highlights, release streaming/custom links, visuals, footer legal).
- Render-time: `sanitizeExternalHref` (`lib/sanitize-href.ts`) on every DB-backed `<a href>`/download link as defense-in-depth.
- This blocks `javascript:`/`data:`/`vbscript:` click-to-XSS.

## Config

`env.mjs` validates server env vars and fails fast in production.


## Finance and invoice safeguards (2026-11-17)

The `/admin/billing/**` subtree requires `admin()` and the centralized MFA page guard. Billing data tables have RLS with no anon/authenticated read/write policies. Only server-side service-role code receives financial records. MCP is restricted to the existing OAuth allowlist, MFA grant and administrator identity. MCP may create/update drafts and customers but can only queue issuance/payment requests for separately authenticated human review. Private invoice files must use a dedicated R2 bucket without a public host. Document URLs are signed for 90 seconds. Never reveal these URLs through public endpoints or public caching. Database functions should be callable by service_role only.

- Sender blocks: service-role-only `contact_sender_blocks`, exact normalized email/domain, independent of word filter. Same-origin, rate-limited MFA admin mutations through transactional `set_contact_sender_block`; audit failure rolls back the mutation. Contact delivery fails closed if block lookup fails.

### Seller contact email scope
Both seller contact email tools require the existing billing administrator and MFA gate. The mutation accepts a validated email and expected prior value, uses a conditional update, and cannot change invoice snapshots, tax settings or payment details. Do not treat this permission as invoice issuance or payment approval.
