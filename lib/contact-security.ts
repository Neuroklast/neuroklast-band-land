import 'server-only'
import { createHmac } from 'node:crypto'
import { isIP } from 'node:net'
import { headers } from 'next/headers'
import { db } from '@/lib/neurokore/server'
import { consumeRequestRateLimit } from '@/lib/rate-limit'

export type ContactSecurityEvent =
  | 'submitted' | 'honeypot' | 'invalid' | 'rate_limited'
  | 'blocked_sender' | 'blocked_content' | 'blocked_sales'
  | 'blocked_turnstile' | 'delivery_failed'

type NetworkState = 'unknown' | 'none' | 'vpn' | 'proxy' | 'tor' | 'relay' | 'hosting'
type BrowserFamily = 'unknown' | 'chrome' | 'firefox' | 'safari' | 'edge' | 'other' | 'automated'

const EVENT_WEIGHT: Record<ContactSecurityEvent, number> = {
  submitted: 0, honeypot: 75, invalid: 15, rate_limited: 75,
  blocked_sender: 55, blocked_content: 55, blocked_sales: 35,
  blocked_turnstile: 70, delivery_failed: 10,
}

/** A form-only, daily-rotating pseudonym. No canvas, fonts, WebGL or persistent browser identifier. */
function pseudonym(purpose: string, value: string): string | null {
  const secret = process.env.RATE_LIMIT_SALT
  if (!secret || !value) return null
  const day = new Date().toISOString().slice(0, 10)
  return createHmac('sha256', secret)
    .update('contact-security:v1:' + purpose + ':' + day + ':' + value).digest('hex')
}

function browserFamily(ua: string): BrowserFamily {
  if (!ua) return 'unknown'
  if (/(bot|crawler|spider|curl|wget|python-requests|headlesschrome)/i.test(ua)) return 'automated'
  if (/Edg\//i.test(ua)) return 'edge'
  if (/Firefox\//i.test(ua)) return 'firefox'
  if (/Chrome\//i.test(ua)) return 'chrome'
  if (/Safari\//i.test(ua)) return 'safari'
  return 'other'
}

function clientIp(h: Headers): string | null {
  // Only platform-supplied forwarding information on Vercel, never user-defined
  // form fields, arbitrary CF-Connecting-IP, or untrusted X-Forwarded-For.
  if (process.env.VERCEL !== '1') return null
  const ip = (h.get('x-vercel-forwarded-for') ?? '').split(',')[0].trim()
  return isIP(ip) ? ip : null
}

async function networkIntelligence(ip: string | null): Promise<NetworkState> {
  const token = process.env.IPINFO_TOKEN
  // Off by default. Enabling this transmits a request IP to a data processor.
  // Requires an updated transparency notice and an appropriate processor agreement.
  if (!ip || !token || process.env.SECURITY_IP_INTELLIGENCE_ENABLED !== '1') return 'unknown'
  try {
    const url = 'https://ipinfo.io/' + encodeURIComponent(ip) + '/privacy?token=' + encodeURIComponent(token)
    const result = await fetch(url, { cache: 'no-store', signal: AbortSignal.timeout(1800) })
    if (!result.ok) return 'unknown'
    const flags: unknown = await result.json()
    if (!flags || typeof flags !== 'object' || Array.isArray(flags)) return 'unknown'
    const data = flags as Record<string, unknown>
    if (data.tor === true) return 'tor'
    if (data.vpn === true) return 'vpn'
    if (data.proxy === true) return 'proxy'
    if (data.relay === true) return 'relay'
    if (data.hosting === true) return 'hosting'
    if (['tor','vpn','proxy','relay','hosting'].every((key) => data[key] === false)) return 'none'
    return 'unknown'
  } catch {
    return 'unknown'
  }
}

function containsObfuscation(text: string): boolean {
  // Metadata signal, NOT proof of hostile intent. Never reject based only on it.
  return /[\u200B-\u200F\u202A-\u202E\u2060-\u206F\uFEFF]/u.test(text)
}

/** The event table never stores plaintext IPs, raw UA, submitted names or message bodies. */
export async function recordContactSecurity(
  eventType: ContactSecurityEvent,
  options: { contactRequestId?: string | null; subject?: string; message?: string } = {},
): Promise<void> {
  try {
    const h = await headers()
    const ip = clientIp(h)
    // Limit expensive evidence writes and optional provider requests separately from
    // the public-form limit. This protects the ledger when a bot keeps submitting
    // after its form allowance has already been exhausted.
    if (ip) {
      const allowance = await consumeRequestRateLimit({
        namespace: 'contact-security-events', limit: 30, windowSeconds: 3600, ip,
      })
      if (!allowance.allowed) return
    }
    const ua = (h.get('user-agent') ?? '').slice(0, 180)
    const family = browserFamily(ua)
    const language = (h.get('accept-language') ?? '').slice(0, 20).split(',')[0]
    const network = await networkIntelligence(ip)
    const country = process.env.VERCEL === '1' ? h.get('x-vercel-ip-country') : null
    const code = country && /^[A-Z]{2}$/.test(country) ? country : null
    const number = process.env.VERCEL === '1' ? h.get('x-vercel-ip-as-number') : null
    const asn = number && /^\d{1,9}$/.test(number) && Number(number) > 0 ? Number(number) : null
    const text = (options.subject ?? '') + '\n' + (options.message ?? '')
    const signals = new Set<string>()
    if (eventType !== 'submitted') signals.add(eventType)
    if (family === 'automated') signals.add('automated_user_agent')
    if (containsObfuscation(text)) signals.add('unicode_obfuscation')
    if (['vpn', 'proxy', 'tor', 'relay', 'hosting'].includes(network)) signals.add('anonymizing_or_hosting_network')
    let score = EVENT_WEIGHT[eventType]
    if (family === 'automated') score += 15
    if (signals.has('unicode_obfuscation')) score += 10
    if (network !== 'unknown' && network !== 'none') score += 10
    const { error } = await db().from('contact_security_events').insert({
      contact_request_id: options.contactRequestId ?? null,
      event_type: eventType,
      risk_score: Math.min(score, 100),
      risk_signals: [...signals],
      network_state: network,
      ip_source_key: ip ? pseudonym('ip', ip) : null,
      device_key: ip ? pseudonym('form-request', ip + ':' + ua + ':' + language) : null,
      country_code: code,
      asn,
      browser_family: family,
    })
    if (error) throw error
  } catch {
    // The security center must not silently affect legitimate email delivery.
    // Log a fixed code only, never raw headers or contact fields.
    console.error('[contact-security] event storage unavailable')
  }
}
