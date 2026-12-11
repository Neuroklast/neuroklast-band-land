import { test } from 'node:test'
import assert from 'node:assert/strict'
import { changedUrls, submitIndexNow } from './indexnow.mjs'
import { audit, sitemapReleasePaths, canonicalMatches } from './geo-audit.mjs'
test('IndexNow canonicalizes and deduplicates changed public URLs', () => {
  assert.deepEqual(changedUrls(['/news/hello', 'https://neuroklast.net/news/hello']), ['https://neuroklast.net/news/hello'])
  for (const path of ['/admin', '/api/sitemap', 'https://other.example/news/a', '/news/a?x=1', '/news/a#fragment', '/plugins/a/checkout']) {
    assert.throws(() => changedUrls([path]))
  }
})
test('IndexNow refuses to submit when production ownership proof fails', async () => {
  let calls = 0
  await assert.rejects(submitIndexNow(['/news/hello'], async () => { calls++; return new Response('incorrect', { status: 200 }) }), /ownership/)
  assert.equal(calls, 1)
})
test('IndexNow reports acceptance, not indexing', async () => {
  const calls = []
  const result = await submitIndexNow(['/news/hello'], async (url, opts) => {
    calls.push([url, opts])
    return calls.length === 1 ? new Response('c1d73f09b62e4a95ad083b57fa624e91') : new Response(null, { status: 202 })
  })
  assert.equal(result.indexed, 'unknown')
  assert.equal(result.acceptedForProcessing, 1)
  assert.equal(calls[1][1].method, 'POST')
})
test('production audit fails on blocked bots and fake sitemap', async () => {
  const report = await audit(async () => new Response('Blocked', { status: 403 }))
  assert.equal(report.ok, false)
  assert.ok(report.results.every(row => !row.ok))
  assert.deepEqual(sitemapReleasePaths('<loc>https://other.example/releases/12345678-1234-1234-1234-123456789abc</loc>'), [])
})

test('audit checks absolute canonical URLs rather than just status 200', () => {
  assert.equal(canonicalMatches('<link href="https://neuroklast.net/releases" rel="canonical"/>', 'https://neuroklast.net/releases'), true)
  assert.equal(canonicalMatches('<link href="https://other.example/" rel="canonical"/>', 'https://neuroklast.net/'), false)
  assert.equal(canonicalMatches('<link href="/" rel="canonical"/>', 'https://neuroklast.net/'), false)
})
