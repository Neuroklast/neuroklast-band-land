import 'server-only'
import { db } from '@/lib/neurokore/server'
import { postgresUuid } from '@/lib/mcp/postgres-uuid'
import { ipinfoStatus } from '@/lib/contact-security'

const FIELDS = 'id,contact_request_id,created_at,expires_at,event_type,risk_score,risk_signals,network_state,ip_source_key,device_key,country_code,asn,browser_family,review_state,reviewed_at'

export type SecurityListFilters = {
  limit?: number
  offset?: number
  reviewState?: 'new' | 'reviewed' | 'dismissed' | 'all'
  minRisk?: number
}

export function securityListOptions(raw: SecurityListFilters): Required<SecurityListFilters> {
  const limit = raw.limit ?? 30
  const offset = raw.offset ?? 0
  const reviewState = raw.reviewState ?? 'all'
  const minRisk = raw.minRisk ?? 0
  if (!Number.isInteger(limit) || limit < 1 || limit > 50 ||
      !Number.isInteger(offset) || offset < 0 || offset > 5000 ||
      !['new', 'reviewed', 'dismissed', 'all'].includes(reviewState) ||
      !Number.isInteger(minRisk) || minRisk < 0 || minRisk > 100) {
    throw new Error('Invalid Security Center filters')
  }
  return { limit, offset, reviewState, minRisk }
}

export async function listSecurityEvents(raw: SecurityListFilters = {}) {
  const { limit, offset, reviewState, minRisk } = securityListOptions(raw)
  let query = db().from('contact_security_events').select(FIELDS, { count: 'exact' })
    .gte('risk_score', minRisk)
  if (reviewState !== 'all') query = query.eq('review_state', reviewState)
  const { data, error, count } = await query
    .order('created_at', { ascending: false }).range(offset, offset + limit - 1)
  if (error || !data) throw new Error('Security Center records unavailable')
  return { items: data, total: count ?? 0,
    next_offset: data.length === limit ? offset + limit : null }
}

export async function securityOverview() {
  const since = new Date(Date.now() - 30 * 86400000).toISOString()
  const client = db()
  const [all, suspicious, needsReview, anonymized] = await Promise.all([
    client.from('contact_security_events').select('id', { head: true, count: 'exact' }).gte('created_at', since),
    client.from('contact_security_events').select('id', { head: true, count: 'exact' }).gte('created_at', since).gte('risk_score', 70),
    client.from('contact_security_events').select('id', { head: true, count: 'exact' }).gte('created_at', since).eq('review_state', 'new').gte('risk_score', 50),
    client.from('contact_security_events').select('id', { head: true, count: 'exact' }).gte('created_at', since).in('network_state', ['vpn','proxy','tor','relay','hosting']),
  ])
  if ([all,suspicious,needsReview,anonymized].some((r) => r.error)) {
    throw new Error('Security Center summary unavailable')
  }
  return {
    period_days: 30,
    events: all.count ?? 0,
    high_risk: suspicious.count ?? 0,
    needs_review: needsReview.count ?? 0,
    network_indicators: anonymized.count ?? 0,
    external_detection: ipinfoStatus(),
    notice: 'Network classifications and request pseudonyms do not identify people.',
  }
}

export async function getSecurityEvent(id: string) {
  if (!postgresUuid.safeParse(id).success) throw new Error('Invalid event ID')
  const client = db()
  const [record, audit] = await Promise.all([
    client.from('contact_security_events').select(FIELDS).eq('id', id).maybeSingle(),
    client.from('contact_security_audit').select('action,reason,created_at')
      .eq('event_id', id).order('created_at', { ascending: false }).limit(20),
  ])
  if (record.error || audit.error) throw new Error('Security Center lookup unavailable')
  if (!record.data) throw new Error('Security event not found')
  return { event: record.data, audit: audit.data ?? [] }
}

export async function reviewSecurityEvent(input: {
  id: string; action: 'reviewed' | 'dismissed'; reason: string
  actorId: string; clientId?: string
}) {
  if (!postgresUuid.safeParse(input.id).success ||
      !postgresUuid.safeParse(input.actorId).success ||
      !['reviewed', 'dismissed'].includes(input.action) ||
      typeof input.reason !== 'string' || input.reason.trim().length < 5 ||
      input.reason.length > 500) throw new Error('Invalid review request')
  const { data, error } = await db().rpc('review_contact_security_event', {
    p_event_id: input.id, p_action: input.action,
    p_reason: input.reason.trim(), p_actor: input.actorId,
    p_client: input.clientId ?? null,
  })
  if (error) throw new Error('Security review unavailable')
  if (data !== true) throw new Error('Security event not found')
  return { id: input.id, review_state: input.action, audited: true }
}
