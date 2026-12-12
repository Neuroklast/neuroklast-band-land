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

export type IpinfoPlan = 'plus' | 'max' | 'core' | 'custom'
export type IpinfoStatus = 'disabled' | 'compliance_pending' | 'missing_token' | 'invalid_plan' | 'ready'

/** Configuration is visible to an authenticated administrator, never the API token. */
export function ipinfoStatus(): { status: IpinfoStatus; plan: IpinfoPlan | null } {
  const raw = process.env.IPINFO_API_MODE ?? 'plus'
  const plan = ['plus', 'max', 'core', 'custom'].includes(raw) ? raw as IpinfoPlan : null
  if (process.env.SECURITY_IP_INTELLIGENCE_ENABLED !== '1') return { status: 'disabled', plan }
  if (process.env.SECURITY_IPINFO_COMPLIANCE_APPROVED !== '1') return { status: 'compliance_pending', plan }
  if (!plan) return { status: 'invalid_plan', plan: null }
  if (!process.env.IPINFO_TOKEN) return { status: 'missing_token', plan }
  return { status: 'ready', plan }
}

type Detection = { network: NetworkState; unclassifiedAnonymous: boolean }
const unavailable: Detection = { network: 'unknown', unclassifiedAnonymous: false }

/** IPinfo only. Never send visitor IP to an arbitrary or configurable URL. */
async function networkIntelligence(ip: string | null): Promise<Detection> {
  const status = ipinfoStatus()
  if (!ip || status.status !== 'ready' || !status.plan) return unavailable
  if (!isIP(ip)) return unavailable
  // Local and reserved ranges are not real internet endpoints and should not be sent.
  const unrouteableV4 = /^(?:0\.|10\.|127\.|169\.254\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.)/
  const unrouteableV6 = /^(?:::1$|fe[89ab][0-9a-f]:|fc[0-9a-f]{2}:|fd[0-9a-f]{2}:)/i
  if (unrouteableV4.test(ip) || unrouteableV6.test(ip)) return unavailable

  const token = process.env.IPINFO_TOKEN!
  const plan = status.plan
  const path = encodeURIComponent(ip)
  const url = plan === 'custom'
    ? 'https://ipinfo.io/' + path + '/privacy'
    : 'https://api.ipinfo.io/lookup/' + path + (plan === 'core' ? '' : '/anonymous')

  try {
    const response = await fetch(url, {
      headers: { Authorization: 'Bearer ' + token, Accept: 'application/json' },
      cache: 'no-store',
      signal: AbortSignal.timeout(1800),
    })
    if (!response.ok) return unavailable
    const raw: unknown = await response.json()
    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return unavailable
    const value = raw as Record<string, unknown>

    if (plan === 'core') {
      // Core can confirm hosting, but an anonymous IP cannot be classified
      // into VPN/Tor/proxy without higher-tier data. Never invent a subtype.
      if (value.is_hosting === true) return { network: 'hosting', unclassifiedAnonymous: value.is_anonymous === true }
      if (value.is_hosting === false && value.is_anonymous === false) return { network: 'none', unclassifiedAnonymous: false }
      return { network: 'unknown', unclassifiedAnonymous: value.is_anonymous === true }
    }
    const names = plan === 'custom'
      ? ['tor', 'vpn', 'proxy', 'relay', 'hosting'] as const
      : ['is_tor', 'is_vpn', 'is_proxy', 'is_relay', 'is_hosting'] as const
    if (value[names[0]] === true) return { network: 'tor', unclassifiedAnonymous: false }
    if (value[names[1]] === true) return { network: 'vpn', unclassifiedAnonymous: false }
    if (value[names[2]] === true) return { network: 'proxy', unclassifiedAnonymous: false }
    if (value[names[3]] === true) return { network: 'relay', unclassifiedAnonymous: false }
    if (value[names[4]] === true) return { network: 'hosting', unclassifiedAnonymous: false }
    if (names.slice(0, 4).every((key) => value[key] === false)) {
      return { network: 'none', unclassifiedAnonymous: false }
    }
    return unavailable
  } catch {
    return unavailable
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
    const detection = await networkIntelligence(ip)
    const network = detection.network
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
    if (detection.unclassifiedAnonymous) signals.add('anonymous_network_unclassified')
    let score = EVENT_WEIGHT[eventType]
    if (family === 'automated') score += 15
    if (signals.has('unicode_obfuscation')) score += 10
    if (network !== 'unknown' && network !== 'none') score += 10
    if (detection.unclassifiedAnonymous) score += 10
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
