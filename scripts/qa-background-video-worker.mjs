/** Local Chromium browser smoke with a synthetic source, never an R2 upload. */
import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { readFile } from 'node:fs/promises'
import { chromium } from 'playwright'
import config from '../next.config.mjs'
import { ADMIN_VIDEO_WORKER_PATH, buildContentSecurityPolicy } from '../security-headers.mjs'
import { buildScrubEncodingArgs } from '../lib/background-video-encoding-config.ts'

const input = process.argv[2]
assert.ok(input, 'Usage: node scripts/qa-background-video-worker.mjs ./tiny-synthetic.mp4')
const fixtures = await readFile(input)
assert.ok(fixtures.length > 0 && fixtures.length < 1024 * 1024, 'Use a tiny synthetic fixture')
const names = new Map([
  ['ffmpeg.js', 'application/javascript'],
  ['814.ffmpeg.js', 'application/javascript'],
  ['ffmpeg-core.js', 'application/javascript'],
  ['ffmpeg-core.wasm', 'application/wasm'],
])
const routes = await config.headers()
const assets = new Map(await Promise.all([...names.keys()].map(async name => [
  '/api/admin/ffmpeg/' + name,
  { bytes: await readFile(new URL('../.ffmpeg-admin-assets/' + name, import.meta.url)), type: names.get(name) },
])))
const publicCsp = buildContentSecurityPolicy()
let baseline = true
const args = buildScrubEncodingArgs('fixture.mp4', 'fixture.scrub.mp4', 'desktop')
const server = createServer((request, response) => {
  const path = new URL(request.url, 'http://127.0.0.1').pathname
  const headers = routes.filter(rule => rule.source === '/(.*)' || rule.source === path)
    .flatMap(rule => rule.headers)
  for (const { key, value } of headers) response.setHeader(key, value)
  if (baseline && path === ADMIN_VIDEO_WORKER_PATH) response.setHeader('Content-Security-Policy', publicCsp)
  if (path === '/fixture.mp4') {
    response.setHeader('Content-Type', 'video/mp4')
    response.end(fixtures)
  } else if (assets.has(path)) {
    const { type, bytes } = assets.get(path)
    response.setHeader('Content-Type', type)
    response.end(bytes)
  } else {
    response.setHeader('Content-Type', 'text/html')
    response.end('<!doctype html><body>starting</body><script src="/api/admin/ffmpeg/ffmpeg.js"></script><script>(async()=>{const f=new FFmpegWASM.FFmpeg();try{await f.load({coreURL:"/api/admin/ffmpeg/ffmpeg-core.js",wasmURL:"/api/admin/ffmpeg/ffmpeg-core.wasm"}); await f.writeFile("fixture.mp4",new Uint8Array(await(await fetch("/fixture.mp4")).arrayBuffer())); const exit=await f.exec(' + JSON.stringify(args) + '); const out=await f.readFile("fixture.scrub.mp4"); const valid=new TextDecoder().decode(out.slice(4,8))==="ftyp"; document.body.textContent=exit===0&&valid&&out.byteLength>0?"encoded":"invalid";}catch(e){document.body.textContent="error: "+String(e);}finally{f.terminate();}})()</script>')
  }
})
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
let browser
try {
  browser = await chromium.launch({ executablePath: process.env.BANDLAND_QA_CHROMIUM || undefined })
  const url = 'http://127.0.0.1:' + server.address().port
  const old = await browser.newPage()
  const logs = []
  old.on('console', message => logs.push(message.text()))
  await old.goto(url)
  await old.waitForFunction(() => document.body.textContent.startsWith('error:'))
  assert.match((await old.locator('body').innerText()) + '\n' + logs.join('\n'), /WebAssembly|Content Security Policy|wasm-unsafe-eval/i)
  await old.close()
  baseline = false
  const current = await browser.newPage()
  const response = await current.goto(url)
  assert.equal(response.headers()['content-security-policy'], publicCsp)
  await current.waitForFunction(() => ['encoded','invalid'].includes(document.body.textContent) || document.body.textContent.startsWith('error:'))
  assert.equal(await current.locator('body').innerText(), 'encoded')
  console.log('Chromium: old worker CSP blocks WASM; scoped policy encodes a valid MP4 container; main page CSP unchanged.')
} finally {
  await browser?.close()
  await new Promise(resolve => server.close(resolve))
}
