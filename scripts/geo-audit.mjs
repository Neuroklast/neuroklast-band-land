import { pathToFileURL } from 'node:url'

const ORIGIN = 'https://neuroklast.net'
const AGENTS = ['Mozilla/5.0', 'OAI-SearchBot/1.0', 'ChatGPT-User/1.0', 'PerplexityBot/1.0', 'Claude-SearchBot/1.0', 'Googlebot/2.1', 'bingbot/2.0']
export function sitemapReleasePaths(xml) {
  return [...new Set([...xml.matchAll(/<loc>https:\/\/neuroklast\.net(\/releases\/[a-f0-9-]{36})<\/loc>/gi)].map(match => match[1]))]
}
export function canonicalMatches(body, expected) {
  return [...body.matchAll(/<link\b[^>]*>/gi)].some(([tag]) => {
    const rel = /\brel=["']([^"']+)["']/i.exec(tag)?.[1]
    const href = /\bhref=["']([^"']+)["']/i.exec(tag)?.[1]
    if (rel?.toLowerCase() !== 'canonical' || !href) return false
    try { return new URL(href).href === new URL(expected).href } catch { return false }
  })
}
export async function audit(fetchImpl = fetch) {
  const results = []
  const checkedAt = new Date().toISOString()
  async function check(path, agent, verify) {
    const start = Date.now()
    try {
      const response = await fetchImpl(ORIGIN + path, { headers: { 'User-Agent': agent }, redirect: 'error', signal: AbortSignal.timeout(15000) })
      const body = await response.text()
      const reason = !response.ok ? 'HTTP ' + response.status : response.headers.get('x-robots-tag')?.match(/noindex/i) ? 'X-Robots-Tag noindex' : verify(body, response.headers)
      results.push({ path, agent, status: response.status, ms: Date.now() - start, ok: !reason, ...(reason ? { reason } : {}) })
      return reason ? null : body
    } catch (error) {
      results.push({ path, agent, ms: Date.now() - start, ok: false, reason: String(error) })
      return null
    }
  }
  const ordinary = AGENTS[0]
  const xml = await check('/sitemap.xml', ordinary, (body, headers) => !headers.get('content-type')?.includes('xml') || !body.includes('<urlset') ? 'Not a sitemap' : !sitemapReleasePaths(body).length ? 'No release detail URLs' : null)
  const detail = xml ? sitemapReleasePaths(xml)[0] : null
  const verifyHtml = (body, headers, path = '/') => !headers.get('content-type')?.includes('text/html') || !/<script[^>]+type=["']application\/ld\+json["']/i.test(body) ? 'Missing HTML or JSON-LD' : /<meta[^>]+name=["']robots["'][^>]+content=["'][^"']*noindex/i.test(body) ? 'HTML noindex' : !canonicalMatches(body, ORIGIN + path) ? 'Missing or wrong canonical' : null
  for (const agent of AGENTS) {
    await check('/robots.txt', agent, body => !body.includes('Sitemap: https://neuroklast.net/sitemap.xml') || /^Disallow:\s*\/\s*$/im.test(body) ? 'Missing sitemap or global block' : null)
    await check('/llms.txt', agent, body => !body.includes('# NEUROKLAST') || /^\s*<!doctype html/i.test(body) ? 'Missing machine-readable guide' : null)
    await check('/', agent, verifyHtml)
    if (detail) await check(detail, agent, (body, headers) => verifyHtml(body, headers, detail) || !/Music(?:Album|Recording)/.test(body) ? 'Missing release HTML/JSON-LD' : null)
  }
  return { checkedAt, limitation: 'User-agent simulation, not verification of authentic bot IP, indexing or AI recommendations', results, ok: results.every(row => row.ok) }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const report = await audit()
  console.log(JSON.stringify(report, null, 2))
  if (!report.ok) process.exitCode = 1
}
