# Quality journal

Chronological and append-only record of source changes. The CI check validates newly added lines, not historical entries.

## 2026-11-15 | Introduce enforceable living document requirements
- Scope: Band Land repository quality policy, source-diff CI check and document owner map.
- Root cause: Existing agent documentation rules were not required by CI and could be skipped.
- Owner: Repository maintainers review source changes and the matching documentation.
- Tests: Added Node tests for path classification and invalid journal entries, executed in PR CI.
- Failure path: Missing documents or inaccessible git base fail closed, not with silent success.
- Docs updated: Architectural baseline, agent guidelines, operations workflow, QA checklist and changelog.
- Residual risk: A human must still validate semantic accuracy and independently check production.

## 2026-11-16 | Reject duplicate URL-only contact form bot probes
- Scope: Shared NEUROKLAST public contact form and its dedicated spam screening module, with tests and inbox evidence review.
- Root cause: The existing lead-generation classifier and admin keyword blacklist did not identify content-free submissions repeating the same URL in both subject and message.
- Owner: `lib/contact-spam.ts` owns pure spam classification; `app/_actions/contact.ts` controls the single persistence and outbound email path.
- Tests: Added two unit cases for positive and negative URL-only patterns and one server-action test for no database insertion or email; full CI and controlled production smoke verification remain required.
- Failure path: Exact mirrored URL-only submissions are acknowledged but never stored or emailed; normal booking and licensing enquiries with embedded URLs continue through the existing configured checks.
- Docs updated: ADR in .github/ARCHITECTURE.md, contact protection guide, QA checklist, development log, lessons learned and changelog.
- Residual risk: Sophisticated spam may contain plausible text; keyword widening could reject legitimate contacts, and a real production submission test is required after deployment.


## 2026-11-17 | Introduce seller invoice domain, private archive and MCP finance review
- Scope: Direct NEUROKLAST invoice drafts, customer address book, issuance numbers, payment records, Flat ODF/PDF exports, admin and MCP access.
- Root cause: Existing CMS supported checkout orders but had no independent issuer-controlled invoicing workflow or customer registry.
- Owner: `lib/billing/service.ts` controls billing mutations; `lib/billing/domain.ts` owns money validation; PostgreSQL RPCs own number/payment concurrency; `lib/mcp/billing.ts` owns finance tool definitions.
- Tests: Added deterministic monetary arithmetic and document structure unit tests. PR CI, database transaction isolation, R2 integration and human review remain outstanding pending independent execution evidence.
- Failure path: When document upload fails, reserved number remains with `preparing` invoice to retry using same UUID. Database read failures are errors, not empty lists. All MCP financial requests require a separate MFA-approved action.
- Docs updated: Billing architecture, tax compliance and MCP guides; architecture, security, data, QA, changelog, development log and journal.
- Residual risk: NO production sign-off; E-Rechnung, PDF/A, real legal review, complete GoBD archival validation, new private R2 bucket setup and live concurrency tests are still outstanding.

## 2026-11-17 | Harden PDF/ODF archive and retry semantics
- Scope: Direct invoices, immutable Cloudflare R2 objects, three document formats and PostgreSQL issuance finalization.
- Root cause: Initial version overwrote deterministic R2 object keys during retries and checked only object length, not content integrity; packed ODT was unavailable.
- Owner: `lib/billing/archive.ts` owns create-only writes and checksum validation; `lib/billing/documents.ts` owns renderers; PostgreSQL `billing_finalize_issue` owns finalization.
- Tests: Added archive overwrite/tampering and OpenDocument packaging tests; full CI, SQL contract and real LibreOffice/PDF validation remain independent release gates.
- Failure path: `If-None-Match: *` prevents overwrites; byte-for-byte verification is required for retries. Archived hashes are checked before issuing a short-lived URL. Conflicting finalization fails and an identical one is idempotent.
- Docs updated: Billing architecture, MCP, tax compliance, changelog and QA checklist.
- Residual risk: R2 private bucket lock and real-world recovery tests remain unverified, as do EN 16931/PDF-A and full GoBD compliance.

## 2026-11-17 | Billing number-series confirmation and payment-ledger verification
- Scope: Confirmed annual numbering sequences, searchable invoices/customers, aggregated payment totals, read-only CSV export and PostgreSQL contract tests.
- Root cause: An unconfirmed fresh year could allocate number 000001 despite externally issued invoices; the first listing lacked payment balances and only exposed the first page of customer records.
- Owner: PostgreSQL `billing_prepare_issue`, `billing_seed_sequence` and `billing_invoice_balances` govern integrity; the billing domain service mediates reads; admin and MCP use shared filters.
- Tests: Added `supabase/tests/billing.sql` to disposable PostgreSQL CI and unit tests for payment state and CSV safety. Independent integration/real-bank verification is still pending.
- Failure path: Unconfirmed year fails before allocating any number; paid amounts are aggregated from append-only payment records, and invalid overpayments are flagged. CSV refuses inconsistent balances and escapes untrusted spreadsheet cells.
- Docs updated: Billing architecture, tax compliance, operations runbook, MCP, agent workflow, QA checklist, development log and changelog.
- Residual risk: A real R2 bucket lock, tax sign-off, high-concurrency DB/R2 tests, E-Rechnung and live PDF/LibreOffice checks are still outstanding.

## 2026-11-17 | Make manual payment submission retries idempotent
- Scope: Manual billing payment form, shared payment service and PostgreSQL recording RPC.
- Root cause: Double-clicks and retried form submissions previously had no stable operation identifier and could create two payment entries when the outstanding balance allowed it.
- Owner: `public.billing_record_payment` in canonical schema serializes payments and validates the unique payment request ID; the admin form supplies that ID to `lib/billing/service.ts`.
- Tests: Extended the disposable PostgreSQL billing contract to assert that identical payment retries return one record and that overpayment remains rejected. GitHub plugin contract passed at the latest inspected commit; browser E2E remains outstanding.
- Failure path: A same-key replay with identical details returns the original row; mismatched reused keys fail closed; invoice-row locking protects the outstanding balance.
- Docs updated: Billing architecture, operations, MCP, QA checklist, changelog and quality journal.
- Residual risk: This only prevents duplicate CMS posting, not duplicate external transfers or false manual claims of payment. Production financial reconciliation and accountant review remain necessary.

## 2026-11-17 | Optional XRechnung and independent validator gate
- Scope: XRechnung 3.0 UBL generator, admin/MCP preflight, seller/buyer metadata, immutable XML archive.
- Root cause: Existing printable PDF and editable ODF formats cannot satisfy structured B2B e-invoice requirements.
- Owner: `lib/billing/einvoice.ts` maps frozen integer-cent invoice data into standardized UBL; `lib/billing/service.ts` preflights before legal number allocation; PostgreSQL finalization enforces XML archive/hash when selected.
- Tests: Added local XML regression fixture and a dedicated GitHub KoSIT workflow using pinned official validator/configuration. Official run acceptance has not been independently confirmed yet.
- Failure path: Missing buyer reference or contact data stops local generation; XML checksum is committed with the immutable invoice; KoSIT rejection must block release.
- Docs updated: Billing architecture, tax compliance, operations, MCP, development log, QA and changelog.
- Residual risk: No XRechnung production approval until official KoSIT conformance and accountant review; PDF/A-3 and ZUGFeRD not implemented; §19 XML categorization not implemented.


## 2026-11-17 | Provision dedicated EU R2 bucket and billing-only Supabase migrations
- Scope: Existing Cloudflare account, Vercel production environment and connected NEUROKLAST Supabase database.
- Root cause: Billing artifact archival could not proceed until a dedicated bucket was configured. Existing R2 uses EU jurisdiction, so default Cloudflare REST bucket listings did not see the existing `neuroklast-media` bucket without jurisdiction headers.
- Implementation: Created `neuroklast-billing-private` via the EU S3 endpoint using existing private R2 credentials. Verified create-only writes, HEAD/GET and object cleanup. Set `R2_BUCKET_BILLING` and explicit XRechnung feature-off flag in Vercel production settings.
- Database: Applied billing-only changes on the connected Supabase instance as migration versions `20261117125004` and `20261117125509`. Per the enforced single-schema architecture, the **only repository source is `supabase/schema.sql`**, not a `supabase/migrations` directory. No existing shop tables were modified. The Supabase client-role privilege checks are negative and service-role checks positive.
- Tests: CI PostgreSQL tests apply the single canonical schema twice and check payment/number security and direct client role revocation. Infrastructure smoke test used a disposable R2 object; no real invoice data.
- Residual risk: PR not merged, no end-to-end production admin use, no retention lock, backup/restore, complete GoBD process validation or tax owner approval. Real invoices and number-series activation remain deliberately unperformed.


## 2026-11-17 — Invoice-brand visual fidelity and issue gate

- Root cause: Initial PDF generator was plain unbranded Helvetica text despite the available official `nk-mark.svg`; a legal invoice must be reproducible and readable without online rendering.
- Change: Isolated, deterministic PDF layout module with canonical mark vector, table, pagination, totals and payment details. All issuance paths continue to use the single `renderPdf` contract.
- Tests: Byte structure, invariant amount/tax rendering, logo commands, multi-page behavior, document reading and controlled live deployment are release gates. Do not touch other signed archived documents. Unicode beyond WinAnsi and PDF/A-3 still require subsequent development.

## 2026-11-17 | Replace unbranded invoicing PDF before the first Four Runners invoice
- Scope: Direct-seller invoice presentation, immutable PDF document generation and the first 120 EUR DJ invoice for the Four Runners Club.
- Root cause: The initial primitive PDF used a one-column monospaced-feeling layout without the canonical NK brand mark, risking a poor professional presentation.
- Owner: The new `lib/billing/pdf.ts` renderer owns A4 layout and vector branding; `lib/billing/documents.ts` retains the canonical document API for `lib/billing/service.ts`.
- Tests: Verify PDF structure, logo path, WinAnsi escaping, page count, unit sums, long invoice pagination, independent PDF viewer output and complete GitHub quality checks.
- Failure path: Broken PDF layout or mismatched amount fails validation before issuing; archive failures keep the same reserved invoice ID for retry without duplicating legal numbers.
- Docs updated: Updated `.github/ARCHITECTURE.md`, `QA_CHECKLIST.md`, billing architecture and operations, development log, changelog and this quality journal.
- Residual risk: PDF/A-3 and fully Unicode embedded fonts are not supported; this must not be mistaken for an EN16931 e-invoice or certified GoBD workflow.

## 2026-11-17 | Fix private billing download redirects and incorrect PDF logo
- Root cause: admin download route returned 302 to presigned R2 S3 endpoint, triggering browser CORS/preflight failures; Next `Link` invoked RSC navigation for files. The renderer used a synthetic NK vector mark instead of the actual branded red wordmark.
- Implementation: same-origin authenticated binary delivery with verified immutable R2 SHA-256, native document anchors, no-cache headers, approved `nk-logo-red-bold.png` embedded into PDF and explicit Vercel file tracing.
- Scope: no changes to billing sequence allocation, issued invoice objects, customer identity, financial values, R2 public permissions or MCP signed-URL access.
- Required verification: CI typecheck/lint/tests, actual PDF visual render, authorized and unauthorized downloads, no external redirects, post-deploy smoke. These validations are not claimed complete here.
- Owner: Billing archive adapter and canonical service own verified reads; admin route owns same-origin responses; PDF renderer owns actual wordmark layout.
- Tests: Added route denial/format/redirect/no-store contracts, immutable SHA-256 reads and multipage image XObject checks; CI and visual rendering remain release gates.
- Failure path: Authentication denial returns 403, invalid format 400, missing or tampered objects fail closed; numbered original invoice objects are never rewritten.
- Docs updated: Updated architecture ADR, billing architecture, operations runbook, QA checklist, development log, changelog and this journal.
- Residual risk: CI and live browser checks are pending, rendered PDF logo fidelity is not visually certified, and issued invoice branding cannot be retroactively changed without a reviewed process.

## 2026-11-17 | Explicit stale-draft conflict recovery after invoice issuance
- Scope: Billing service optimistic draft update, admin server action and invoice detail conflict notice.
- Root cause: Production invoice `RE-2026-000001` was issued at 17:15:33 UTC, and a stale form submitted an update at 17:15:36 UTC. Revision and issued-status protection worked, but the generic exception surfaced as HTTP 500.
- Owner: Canonical `lib/billing/service.ts` owns `BillingDraftConflictError`; the admin action maps that domain conflict to a reload; the detail page owns the visible notice.
- Tests: Added action tests for optimistic conflict, unrelated failure propagation and normal success redirection. End-to-end browser verification remains pending.
- Failure path: Stale write matches no draft row and must never overwrite a newer revision or issued invoice. Other DB errors must still surface rather than becoming a false conflict.
- Docs updated: Billing architecture, operations, changelog, QA checklist, development log and this quality journal.
- Residual risk: No live browser reproduction is completed; the change must pass CI, and original issued invoice `RE-2026-000001` cannot be rebranded by overwriting its stored PDF.

## 2026-12-07 | Restore site background and archive band membership
- Scope: Public homepage compositor, members CMS, public viewer projection and additive membership schema.
- Root cause: The public compositor only received video props; the member record conflated display with current membership.
- Owner: Homepage resolves saved media; existing compositor owns responsive display. Members table owns status, while the existing public visibility policy is unchanged.
- Tests: Reproduced four broken image branches in the active React compositor; verified desktop override, compact image fallback, failed-video recovery and status persistence on synthetic rows.
- Failure path: A broken configured video reveals the image; a hidden former profile does not enter the public projection; invalid status values are rejected.
- Docs updated: Architecture, admin, security, changelog and QA checklist.
- Residual risk: Preview and production need the additive schema before rendering the new app; verify the exact deployed revision and live public URL.

## 2026-12-07 | Repair the protected video encoder policy
- Scope: Admin FFmpeg Worker response headers and a local browser encoding smoke test.
- Root cause: The shared production page CSP also governs the separate Worker and prevents its WebAssembly module from compiling.
- Owner: Next header configuration uses the shared security module with a dedicated exact Worker route.
- Tests: Real Chromium and bundled FFmpeg reject the old policy and encode a tiny synthetic MP4 with the new one; route tests preserve private authorization.
- Failure path: Failed or unauthorized requests receive no executable encoder bytes; public routes never gain the Worker exception.
- Docs updated: Security, QA checklist, operational workflow and changelog.
- Residual risk: Live protected upload must still be confirmed in a real administrator session; local browser verification does not write to storage.

## 2026-12-11 | Contact sender and domain blocks
- Scope: Contact Inbox, Contact Spam Filter, public contact action and additive Supabase schema.
- Root cause: Existing blacklist matched subject/body only, so no durable sender-specific rule or inbox control existed.
- Owner: Contact sender blocklist server module and transactional database RPC.
- Tests: Added regression coverage for disabled word filter, exact matching, lookup/mutation failure, database privacy, idempotency and historical preservation; CI and disposable Plugin commerce contract passed for commit 9f38f2f; final revision and production verification pending.
- Failure path: Lookup failure prevents delivery; mutation failure does not report success; audit failure rolls back rule change.
- Operations: Apply additive schema first, deploy app second; rollback app first. Historical messages retained.
- Docs updated: CHANGELOG.md, QA_CHECKLIST.md, docs/CONTACT_SPAM_PROTECTION.md, docs/agent/security.md, docs/agent/architecture.md, .github/ARCHITECTURE.md and bilingual contact privacy copy.
- Residual risk: Self-reported sender identity and direct mailbox traffic are outside authentication and scope; local build, CI and production smoke checks pending.

## 2026-12-11 | Document scoped seller contact email mutation
- Scope: Seller contact email MCP tools and billing settings concurrency contract.
- Root cause: The implementation did not update all mandatory architecture, QA and security owner documents.
- Owner: lib/mcp/billing.ts owns the privileged seller-email dispatcher and conditional update.
- Tests: Six existing focused unit tests are included; previous CI passed. Repeat CI on this head and verify the checklist in an authorized environment.
- Failure path: Invalid input, stale expected email or missing administrator/MFA context must not change seller settings.
- Docs updated: Architecture, QA checklist, security guide and this journal.
- Residual risk: No production email change or live authorization verification has been performed.

## 2026-12-11 | Record compatibility contract for Node types 26
- Scope: Dependency update Node types 26 in pull request #603 and its existing consumer contract.
- Root cause: The type declarations cross a major Node version boundary and must remain aligned with the actual deployment runtime.
- Owner: Repository maintainers own dependency compatibility and lockfile consistency.
- Tests: Run TypeScript and full CI; verify actual runtime Node version and avoid calling APIs absent from it.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip checks.
- Docs updated: Quality journal documents the upgrade and its acceptance criteria.
- Residual risk: Passing typecheck with newer declarations alone does not establish runtime compatibility.

## 2026-12-11 | Record compatibility contract for globals 17
- Scope: Dependency update globals 17 in pull request #618 and its existing consumer contract.
- Root cause: The updated ESLint globals database changes recognized environment identifiers.
- Owner: Repository maintainers own dependency compatibility and lockfile consistency.
- Tests: Run lint and typecheck on the new dependency head and ensure no application runtime dependency is introduced.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip checks.
- Docs updated: Quality journal documents the upgrade and its acceptance criteria.
- Residual risk: New global names could mask undefined-variable mistakes if the ESLint environment is configured too broadly.

## 2026-12-11 | Record compatibility contract for postgres 4.2
- Scope: Dependency update postgres 4.2 in pull request #642 and its existing consumer contract.
- Root cause: The dependency major upgrade affects the explicit schema command's authentication, connection handling and parameter serialization.
- Owner: Repository maintainers own dependency compatibility and lockfile consistency.
- Tests: Repeat CI and run the explicit schema check and disposable database contracts against the new client before any production schema operation.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip checks.
- Docs updated: Quality journal documents the upgrade and its acceptance criteria.
- Residual risk: Real PostgreSQL authentication and connection behavior are not verified by source-only tests.

## 2026-12-11 | Record compatibility contract for React Hook Form resolvers 7
- Scope: Dependency update React Hook Form resolvers 7 in pull request #651 and its existing consumer contract.
- Root cause: The major resolver upgrade changes validation integration and includes fixes for Zod 4 overloads and async validation.
- Owner: Repository maintainers own dependency compatibility and lockfile or workflow consistency.
- Tests: Existing CI and KoSIT validation passed; repeat CI and verify validation errors on representative forms.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip the checks.
- Docs updated: Quality journal for this upgrade.
- Residual risk: Browser form interactions and async error mapping require smoke verification.

## 2026-12-11 | Record compatibility contract for jest-dom 8
- Scope: Dependency update jest-dom 8 in pull request #652 and its existing consumer contract.
- Root cause: The matcher package drops support for Vitest below version 5; the application already declares Vitest 5.
- Owner: Repository maintainers own dependency compatibility and lockfile or workflow consistency.
- Tests: Existing CI and KoSIT validation passed on the dependency head; repeat on the new head, including DOM matcher assertions.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip the checks.
- Docs updated: Quality journal for this upgrade.
- Residual risk: Future Vitest downgrades would violate the peer dependency contract.

## 2026-12-11 | Record checkout 7 workflow security contract
- Scope: GitHub Actions checkout 7 dependency update and its pull request security defaults.
- Root cause: Checkout 7 tightens fork pull request checkout restrictions for privileged events, protecting against untrusted code execution.
- Owner: Repository maintainers own workflow action compatibility and security defaults.
- Tests: Repeat CI and documentation gate; verify the checkout ref and PR diff base are correct.
- Failure path: Failed setup, checkout or validation blocks release; do not bypass the checks.
- Docs updated: Quality journal and workflow operations guide document this upgrade.
- Residual risk: Privileged workflows relying on fork PR checkout may intentionally fail under the new safety defaults.

## 2026-12-11 | Record compatibility contract for setup-node 7
- Scope: GitHub Actions dependency update setup-node 7 in pull request #640 and its CI consumer contract.
- Root cause: The action upgrade changes its implementation and Node provisioning behavior; the workflow's selected Node version must remain explicit.
- Owner: Repository maintainers own workflow action compatibility and security defaults.
- Tests: Repeat CI with npm ci, lint, typecheck and unit tests, verifying the selected Node version and lockfile-based cache.
- Failure path: Failed setup, checkout or validation blocks release; do not bypass the checks.
- Docs updated: Quality journal and workflow operations guide document this upgrade.
- Residual risk: Runner runtime and package-manager cache changes could affect dependency installation.

## 2026-12-11 | Record compatibility contract for setup-java 6
- Scope: GitHub Actions dependency update setup-java 6 in pull request #648 and its CI consumer contract.
- Root cause: The action major upgrade changes implementation runtime and must preserve the Java distribution, configured JDK and cache contract.
- Owner: Repository maintainers own workflow action compatibility and security defaults.
- Tests: Repeat the billing KoSIT workflow and verify JDK provisioning and validator execution.
- Failure path: Failed setup, checkout or validation blocks release; do not bypass the checks.
- Docs updated: Quality journal and workflow operations guide document this upgrade.
- Residual risk: Self-hosted runner compatibility and any Java cache behavior changes need confirmation.

## 2026-12-11 | Record compatibility contract for upload-artifact 7
- Scope: Dependency update upload-artifact 7 in pull request #649 and its existing consumer contract.
- Root cause: The major action upgrade changes its runtime and adds optional direct single-file uploads; existing archive behavior remains the intended contract.
- Owner: Repository maintainers own dependency compatibility and lockfile or workflow consistency.
- Tests: Existing CI and KoSIT validation passed; verify artifact upload and download on the new head.
- Failure path: Failed dependency installation, typecheck or tests block release; do not skip the checks.
- Docs updated: Quality journal and workflow operations guide for this upgrade.
- Residual risk: Self-hosted runners must support the action runtime; artifact consumers must retain archive compatibility.

## 2026-12-11 | Harden NeuroSub official download selection and document scope
- Scope: Product-scoped official release parsing, catalog and public Windows download selection.
- Root cause: The download handler used inconsistent type assertions, obscuring the supported NeuroSub slug, and the required owner documentation was missing.
- Owner: lib/plugins/github-releases.ts owns official metadata validation; the download handler owns redirect selection.
- Tests: Existing cross-product and foreign URL regression tests; CI and plugin commerce contract passed on the preceding head. Repeat after documentation changes.
- Failure path: Disabled demos or untrusted artifact metadata must never produce a public official download redirect.
- Docs updated: Architecture, changelog, QA checklist and quality journal.
- Residual risk: Native signing, real artifact availability and separate R2 import remain outside the verified source changes.

## 2026-11-30 | Public release discovery and connected artist entities
- Scope: Crawlable release detail pages, discography links, sitemap coverage and connected JSON-LD for releases, members, news and software.
- Root cause: Releases were only accessible in a JavaScript overlay and lacked individual canonical addresses; existing schemas identified the artist separately across routes.
- Owner: Existing public release repository and mapper own published data; release-discovery owns canonical paths and release markup; structured-data owns the artist identity.
- Tests: Added release identity, track mapping, credit and unsafe-link tests; connector-only implementation cannot execute repository tests or a local Next.js build; validation remains pending.
- Failure path: Unknown or inactive IDs return not found; public release read failures propagate instead of publishing a false not-found response or silently omitting releases from the sitemap.
- Docs updated: Architecture, QA, changelog, SEO guide, workflow and lessons learned.
- Residual risk: Existing production WAF access and provider indexing are not verified; external citation visibility is not guaranteed. No production deployment until reviewed.


## 2026-11-30 | Discovery verification and controlled IndexNow submission
- Scope: Production crawl audit, weekly non-build workflow, explicit changed-URL IndexNow command and regression tests for sitemap and graph changes.
- Root cause: Existing documentation described checks without a repeatable production report and no safe IndexNow submission path existed.
- Owner: scripts/geo-audit.mjs owns HTTP crawl probes; scripts/indexnow.mjs owns explicit public URL submission and ownership verification; maintainers choose genuinely changed public URLs.
- Tests: Added Node mock tests, active-only sitemap adapter cases and graph tests; source changes persisted via connector but local test/build execution is pending.
- Failure path: Audit exits nonzero for crawler errors or invalid content; IndexNow fails closed on ownership failure and provider rejection; 200/202 is acceptance, never indexing success.
- Docs updated: Architecture, SEO, workflow, QA and changelog with explicit release and monitoring limitations.
- Residual risk: Scheduled workflow and real IndexNow requests require deployment and operator verification. Automatic CMS-triggered submissions and measured AI citations remain separate work; user-agent simulation does not establish real bot identity.

Audit follow-up: write silent npm output as valid JSON and require matching absolute HTML canonical links; added a corresponding negative and positive regression test. Tests remain unexecuted locally.

## 2026-12-11 | Run GEO CLI tests in their native test runner
- Scope: Vitest discovery and the main npm test command for GEO command-line tools.
- Root cause: Vitest discovered a node:test suite and reported no Vitest tests despite successful native assertions.
- Owner: vitest.config.ts and package.json define disjoint test-runner ownership.
- Tests: Existing five native assertions remain mandatory via npm test; previous CI passed 275 Vitest suites but failed on duplicate discovery. New CI result pending.
- Failure path: Either runner returning nonzero fails the combined npm test command.
- Docs updated: Quality journal records test runner separation; existing GEO operations instructions remain applicable.
- Residual risk: New head must pass CI; no production indexing or crawler acceptance is implied.

## 2026-12-12 | Contact Security Center with bounded evidence and MFA MCP

- Scope: Public NEUROKLAST contact form, its admin security dashboard, private database audit, daily retention, privacy notice and administrative MCP tools.
- Root cause: Contact anti-spam decisions were transient and support messages offered no securely queryable, minimised technical record for spotting repeated attacks without preserving more personal data than necessary.
- Owner: `lib/contact-security.ts` owns short-lived pseudonymous telemetry; `lib/security-center.ts` owns filtered queries and review RPC; existing `app/_actions/contact.ts` owns form outcomes; `app/api/mcp/route.ts` reuses verified OAuth/MFA.
- Tests: Added contact-security privacy-network unit tests, isolated existing contact action mocks, and retained typecheck, lint, living-document check and integration requirements. Production testing pending schema deployment.
- Failure path: Optional provider failures produce network_state=unknown and do not auto-block legitimate contacts; evidence storage errors are logged without raw PII, and missing schema makes admin view fail explicitly. Review updates and audit are atomic or roll back.
- Docs updated: ARCHITECTURE ADR, canonical schema, SECURITY_CENTER deploy/privacy guide, QA checklist, changelog, agent security/architecture/workflow.
- Residual risk: User acceptance testing, legal assessment of Art. 6(1)(f) and § 25 TDDDG, third-party IPinfo agreement before enabling, operational notification and RLS verification are required prior to production approval.


## 2026-12-12 | Disclose Turnstile processing before contact-form activation

- Scope: Contact-form Cloudflare Turnstile configuration and localized public privacy policy, retaining existing server validation and CSP.
- Root cause: Public anti-spam notice discussed local pseudonymous events but did not explicitly name Cloudflare Turnstile's separate browser-side data processing.
- Owner: `app/_components/public/PrivacyPolicyContent.tsx` maintains the legal-information section; `components/forms/ContactTurnstile.tsx` and `lib/contact-turnstile.ts` retain the existing token workflow.
- Tests: All legal locales reviewed; GitHub CI and real production challenge/send smoke tests required after configuring matched widget credentials.
- Failure path: Partial credentials cause form verification to reject submissions; a mismatch must be corrected without bypassing server-side verification.
- Docs updated: Changelog, QA checklist, quality journal and localized privacy information.
- Residual risk: Cloudflare account-specific DPA, international transfer assessment and contract applicability require controller verification; publication alone does not certify GDPR compliance.

## 2026-12-21 | Require admin MFA at login and reuse verified browser assurance
- Scope: Admin native login, protected navigation/layout, MFA bootstrap, privileged browser actions, sync API authorization and AI content review.
- Root cause: Only a registry of selected pages initiated MFA, and AAL1 without an enrolled factor could pass the former shared policy.
- Owner: Shared MFA predicate in lib/admin-mfa-policy.ts; native login and proxy preserve same-origin return paths, and the isolated MFA page owns enrollment.
- Tests: Added policy, redirect, route and action regression coverage including unenrolled/stale sessions, repeated access and MFA failure. Local Node assertions for the canonical policy and safe return target passed; full Vitest, typecheck, lint and authenticated production smoke tests remain required.
- Failure path: Missing factor, failed assurance, incorrect role and stale session fail closed. Explicit MCP approvals, review transactions and finance authorization remain unchanged.
- Docs updated: Agent security and architecture guidance, QA, changelog, MCP setup and integration documentation.
- Residual risk: Existing administrators without a verified TOTP factor must enroll. Browser-based login/refresh and real OAuth/approval tests are required before production deployment; underlying database policies are not changed.

## 2026-12-21 | Verify live Auth factors during admin MFA review
- Scope: Shared MFA predicate, all browser and API guards, standalone verification and proxy redirects; patch dev-only transitive semver 6.3.1 to 6.3.2 to resolve GHSA-rfgr-cjwv-66j6.
- Root cause: Auth JS 2.120.1 initializes nextLevel from the JWT currentLevel even when no verified factor remains. Redirects also cloned internal middleware request override headers.
- Owner: lib/admin-mfa-policy.ts validates current/next AAL2 and fresh Auth user or factor data. Proxy forwards only cookie and auth cache metadata on redirects.
- Tests: Add regression cases for stale AAL2 with missing/unverified factors in policy, layout, proxy, browser actions/API, and MFA verification. First CI passed lint, typecheck, unit tests and docs; semver patch cleared the audit on the intermediate commit. Full CI on this change pending.
- Failure path: Factor revocation or unavailable Auth state denies privileged operations; no redirect exposes middleware request override headers. npm registry verified the compatible semver patch and integrity.
- Docs updated: Architecture ADR, security/admin agent guidance, lessons and QA assertions.
- Residual risk: Live authenticated enrollment, factor revocation, OAuth and repeated approvals still require real browser confirmation; no test claims this occurred.
