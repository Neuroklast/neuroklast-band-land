import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

const ORIGIN = 'https://neuroklast.net'
const KEY = 'c1d73f09b62e4a95ad083b57fa624e91'
const KEY_LOCATION = ORIGIN + '/' + KEY + '.txt'
const ENDPOINT = 'https://api.indexnow.org/indexnow'

/** Only public known route shapes can be submitted. Query strings, redirects
 * to other origins, internal/private paths and arbitrary hosts are excluded. */
export function changedUrls(args) {
  if (!args.length || args.length > 10000) throw new Error('Provide 1–10000 changed public paths or URLs')
  const result = args.map(value => {
    const url = new URL(value, ORIGIN)
    if (url.origin !== ORIGIN || url.username || url.password || url.search || url.hash) throw new Error('Invalid public URL: ' + value)
    const p = url.pathname
    if (!/^(?:\/|\/(?:releases|gigs|news|plugins|soundpacks|media|booking)(?:\/[a-zA-Z0-9][a-zA-Z0-9-]*)?)$/.test(p)) throw new Error('Not an allowed public content path: ' + value)
    return url.href
  })
  return [...new Set(result)]
}

export async function submitIndexNow(urls, fetchImpl = fetch) {
  const urlList = changedUrls(urls)
  const localKey = readFileSync(new URL('../public/' + KEY + '.txt', import.meta.url), 'utf8').trim()
  if (localKey !== KEY) throw new Error('Local IndexNow public key file mismatch')
  const proof = await fetchImpl(KEY_LOCATION, { redirect: 'error', signal: AbortSignal.timeout(10000) })
  if (!proof.ok || (await proof.text()).trim() !== KEY) throw new Error('IndexNow ownership file not verified in production; deploy first')
  const response = await fetchImpl(ENDPOINT, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ host: new URL(ORIGIN).hostname, key: KEY, keyLocation: KEY_LOCATION, urlList }),
    redirect: 'error', signal: AbortSignal.timeout(15000),
  })
  if (![200, 202].includes(response.status)) throw new Error('IndexNow rejected request: HTTP ' + response.status)
  return { status: response.status, acceptedForProcessing: urlList.length, indexed: 'unknown' }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const args = process.argv.slice(2)
    const submit = args.includes('--submit')
    const urls = changedUrls(args.filter(x => x !== '--submit'))
    console.log(JSON.stringify(submit ? await submitIndexNow(urls) : { dryRun: true, urls }, null, 2))
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error))
    process.exitCode = 1
  }
}
