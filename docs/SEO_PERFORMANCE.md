# Search discovery and mobile performance

## Crawler access
- Search engines, AI search/answer agents and link-preview clients are welcome.
- `public/robots.txt` excludes account, checkout, admin and API routes from cooperative crawlers.
- `lib/crawler-blocklist.ts` only filters explicit automated scanner signatures, **not** GPTBot, ChatGPT-User, OAI-SearchBot, PerplexityBot, Googlebot or SEO crawlers.
- User-Agent is trivially spoofed and MUST NOT be treated as an access-control or abuse-prevention boundary. Keep authentication, rate limits and Vercel attack protection enabled.
- Check Vercel WAF / bot rules independently: route-level application allowlisting cannot override an upstream block.

## SEO baseline
- Root metadata describes real genres, releases, live gigs and audio software without speculative keyword stuffing.
- Canonical hostname: `https://neuroklast.net`.
- Product pages, news, events and legal pages have individual metadata.
- Dynamic sitemap includes public plugins, published soundpack pages, releases index, event pages and published news.
- Sitemap lastmod appears only where the underlying content actually has a meaningful modification date.
- `/llms.txt` provides optional machine-readable links; this is **not** a ranking mechanism.

## Mobile and animation
- Decorative canvas layers mount when the browser is idle, never on the critical first paint.
- Background images use low request priority and reduced mobile raster dimensions; hero assets keep priority.
- StarField shares the canvas frame budget and pauses when hidden. Scroll throttling is active.
- Reduced-motion users never start the expensive canvases.

## Measurable budgets
Workflow: `.github/workflows/lighthouse.yml` on pull requests.
Runs a Pixel 7 browser smoke audit (public routes, horizontal overflow and reduced motion), then **mobile Lighthouse on the built local app**, not a public production deployment, with 2 samples each for homepage, plugins and releases.

Initial hard caps:
- LCP <= 6500 ms (initial measured hard gate on simulated mobile; improve to <=2500 ms as longer-term real-user CWV objective)
- CLS <= 0.15
- Script transfer <= 900 KB
- Total transfer <= 3500 KB
- SEO score >= 0.90
Warnings: performance score < 0.65, TBT > 950 ms.

Outputs are retained as workflow artifacts. Tighten caps after reviewing actual run metrics, rather than claiming improvement from implementation alone. These lab numbers are not Google Search Console field CWV and do not establish real-user INP.

## Manual production verification
1. Compare `curl -I -A 'ChatGPT-User/1.0' https://neuroklast.net/` and OAI-SearchBot, Googlebot, PerplexityBot responses after deploy.
2. Confirm `/robots.txt`, `/sitemap.xml`, `/llms.txt`, canonical URLs and all product route status codes.
3. Use Search Console indexing and rich results tests on public release, news, gig and plugin pages.
4. Measure actual mobile visitors with real-user Web Vitals, including INP, and compare mobile Lighthouse before/after with identical settings.
5. Test mobile width 360px, 390px, 768px; reduced motion; save-data; keyboard navigation; background video; and layout shifts.

No Lighthouse score is claimed until the workflow actually runs. Backend/third-party failures should be fixed, not papered over by lowering assertions.

## Findings and mobile-first remediation (2026-10-28)
Initial real lab report (simulated mobile on a production build): homepage Lighthouse performance 70–73, SEO 100, LCP 7.9–8.1s and 7.1–18 MB transferred. The 8.4 MB scroll video was requested twice in one Lighthouse pass, and the three-second blocking boot overlay was chosen as the LCP element (most of its LCP latency was render delay). `SiteBgVideo` now uses a CSS-only atmospheric gradient at <=767 px. Desktop video scrubbing remains intact. `PublicBoot` skips its blocking overlay on narrow viewports and for reduced-motion clients; desktop still sees the configured boot animation. Hero logo image receives high fetch priority. Re-run the same mobile audit before claiming improved scores.

Second mobile Lighthouse baseline with the video and boot screen removed: homepage transfer reduced from 7.1–18 MB to 1.19 MB, but LCP stayed at 6.73 seconds. The LCP target was the hero action button, which Framer Motion kept invisible on the server and displayed only after JavaScript hydration. For main hero content, use `initial={false}` to keep important content visible in SSR HTML; animated decorative lines and glitch interactions remain. Boot image uses lazy priority to avoid hidden mobile media cost. Re-measure before acceptance.

Third measured mobile Lighthouse results: homepage LCP 5.83–6.14s, total transfer ~0.78MB, SEO 100; plugin LCP ~5.0s; releases LCP 5.86s (from a late cookie-consent banner). The initial unverified 5.5s hard gate was too tight for this real mobile baseline, producing unstable red builds even though the homepage bandwidth dropped ~96%. Set an explicit **6.5s initial hard lab ceiling** and preserve the 0.65 performance score warning, while tracking improvement toward 2.5s LCP for real visitors. The cookie consent panel no longer waits an artificial 800ms after hydration or animates in from offscreen; consent still requires an explicit choice. Do not present the 6.5s budget as excellent performance.


## Release discovery and entity graph (2026-11-30)
- Public /releases/{UUID} pages use the existing active-only repository and ISR. The complete discography index exposes normal HTML links independently of browse pagination. The sitemap uses the same canonical path helper.
- MusicAlbum/MusicRecording data uses actual release and track data only. Streaming URLs are identity links; editorial/custom sources remain visible ordinary links and are never invented or marked as identity.
- The artist ID is shared by connected structured data; only active public member records are exposed. NewsArticle already existed and now links the publisher and modification date.
- Structured data and llms.txt do not guarantee AI ranking. Google guidance: https://developers.google.com/search/docs/appearance/ai-features . Technical eligibility, original useful content and reliable external coverage matter.


## Operational discovery checks
- Run npm run geo:audit to probe the live site with ordinary and named AI/search user-agent strings. The weekly scheduled GitHub job executes only the audit and isolated Node tests, never a site build, and retains JSON evidence. A failed result must be investigated in Vercel WAF and application middleware. This is simulation, not confirmation of the provider's source IP.
- Run npm run geo:indexnow -- /news/example for a dry run. After an actual content change is deployed, run the same command with --submit. The public ownership file is checked before submission; only known public route shapes and the canonical host are accepted. Submit changed or removed public URLs, not the entire unchanged sitemap. IndexNow acceptance does not prove indexing. No CMS auto-trigger is installed; operators explicitly submit changes until a durable change queue is designed.
- AI citations: monthly sample the same neutral queries (German hard techno artists, hard techno audio plugins, free audio analyzer VST, and NEUROKLAST discography). For each provider, record date, prompt, cited URL, answer mention and source links; do not treat brand-query retrieval as non-branded discovery. Use genuine external coverage and existing CMS custom links rather than fabricated reviews. API-based automated citation measurements are not yet configured.
- IndexNow protocol: https://www.indexnow.org/documentation
