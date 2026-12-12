import { beforeEach, afterEach, describe, expect, it, vi } from 'vitest'

const mocks = vi.hoisted(() => ({
  currentHeaders: new Headers(),
  insert: vi.fn(async (_value: unknown) => ({ error: null })),
  limit: vi.fn(async () => ({ allowed: true })),
}))

vi.mock('server-only', () => ({}))
vi.mock('next/headers', () => ({
  headers: vi.fn(async () => mocks.currentHeaders),
}))
vi.mock('@/lib/rate-limit', () => ({ consumeRequestRateLimit: mocks.limit }))
vi.mock('@/lib/neurokore/server', () => ({
  db: () => ({ from: (table: string) => {
    if (table !== 'contact_security_events') throw new Error('Unexpected table')
    return { insert: mocks.insert }
  } }),
}))

import { recordContactSecurity } from '@/lib/contact-security'

const senderIp = '203.0.113.11'
const userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130.0.0.0 Safari/537.36'

describe('contact security collection', () => {
  beforeEach(() => {
    vi.unstubAllEnvs()
    vi.stubEnv('VERCEL', '1')
    vi.stubEnv('RATE_LIMIT_SALT', 'test-secret-do-not-use-in-production')
    vi.stubEnv('IPINFO_TOKEN', '')
    vi.stubEnv('SECURITY_IP_INTELLIGENCE_ENABLED', '0')
    mocks.insert.mockReset().mockResolvedValue({ error: null })
    mocks.limit.mockReset().mockResolvedValue({ allowed: true })
    mocks.currentHeaders = new Headers({
      'x-vercel-forwarded-for': senderIp,
      'x-vercel-ip-country': 'DE',
      'x-vercel-ip-as-number': '12345',
      'user-agent': userAgent,
      'accept-language': 'de-DE,de;q=0.8',
    })
  })

  afterEach(() => {
    vi.unstubAllEnvs()
    vi.unstubAllGlobals()
  })

  it('stores only short-lived pseudonymous identifiers without plaintext IP or user agent', async () => {
    await recordContactSecurity('submitted', { subject: 'Booking', message: 'We would like to book you.' })
    expect(mocks.insert).toHaveBeenCalledOnce()
    const value = mocks.insert.mock.calls[0][0] as Record<string, unknown>
    expect(value.event_type).toBe('submitted')
    expect(value.country_code).toBe('DE')
    expect(value.asn).toBe(12345)
    expect(value.browser_family).toBe('chrome')
    expect(value.ip_source_key).toMatch(/^[a-f0-9]{64}$/)
    expect(value.device_key).toMatch(/^[a-f0-9]{64}$/)
    expect(JSON.stringify(value)).not.toContain(senderIp)
    expect(JSON.stringify(value)).not.toContain(userAgent)
    expect(JSON.stringify(value)).not.toContain('We would like to book')
  })

  it('caps security-event writes independently of form submissions', async () => {
    mocks.limit.mockResolvedValue({ allowed: false })
    const fetch = vi.fn()
    vi.stubGlobal('fetch', fetch)
    vi.stubEnv('IPINFO_TOKEN', 'test-key')
    vi.stubEnv('SECURITY_IP_INTELLIGENCE_ENABLED', '1')
    await recordContactSecurity('rate_limited')
    expect(mocks.limit).toHaveBeenCalledWith({
      namespace: 'contact-security-events',
      limit: 30,
      windowSeconds: 3600,
      ip: senderIp,
    })
    expect(mocks.insert).not.toHaveBeenCalled()
    expect(fetch).not.toHaveBeenCalled()
  })

  it('does not contact an external service unless explicitly enabled', async () => {
    const fetch = vi.fn()
    vi.stubGlobal('fetch', fetch)
    vi.stubEnv('IPINFO_TOKEN', 'test-key')
    await recordContactSecurity('submitted')
    expect(fetch).not.toHaveBeenCalled()
    const value = mocks.insert.mock.calls[0][0] as Record<string, unknown>
    expect(value.network_state).toBe('unknown')
  })

  it('flags VPN provider information but does not reject the request', async () => {
    vi.stubEnv('IPINFO_TOKEN', 'test-key')
    vi.stubEnv('SECURITY_IP_INTELLIGENCE_ENABLED', '1')
    vi.stubGlobal('fetch', vi.fn(async () => ({
      ok: true, json: async () => ({ vpn: true, proxy: false, hosting: true }),
    })))
    await recordContactSecurity('submitted')
    const value = mocks.insert.mock.calls[0][0] as Record<string, unknown>
    expect(value.network_state).toBe('vpn')
    expect(value.risk_signals).toContain('anonymizing_or_hosting_network')
    expect(value.risk_score).toBe(10)
  })

  it('records suspicious Unicode without preserving the submitted text', async () => {
    await recordContactSecurity('blocked_content', {
      subject: 'Offer', message: 'Example\u200Bhidden\u202Etext',
    })
    const value = mocks.insert.mock.calls[0][0] as Record<string, unknown>
    expect(value.risk_signals).toContain('unicode_obfuscation')
    expect(JSON.stringify(value)).not.toContain('hidden')
  })

  it('does not trust address headers outside the hosting platform', async () => {
    vi.stubEnv('VERCEL', '')
    await recordContactSecurity('submitted')
    const value = mocks.insert.mock.calls[0][0] as Record<string, unknown>
    expect(value.ip_source_key).toBeNull()
    expect(value.device_key).toBeNull()
    expect(value.country_code).toBeNull()
  })
})
