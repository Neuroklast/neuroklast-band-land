import { beforeEach, describe, expect, it, vi } from 'vitest'

const mocks = vi.hoisted(() => ({
  rpc: vi.fn(),
}))

vi.mock('server-only', () => ({}))
vi.mock('@/lib/neurokore/server', () => ({
  db: () => ({ rpc: mocks.rpc }),
}))

import { reviewSecurityEvent, securityListOptions } from '@/lib/security-center'

const uuid = '00000000-0000-4000-8000-000000000009'
const actorId = '00000000-0000-4000-8000-000000000001'

describe('Security Center service contracts', () => {
  beforeEach(() => {
    mocks.rpc.mockReset().mockResolvedValue({ data: true, error: null })
  })

  it('accepts bounded pagination and status filters', () => {
    expect(securityListOptions({})).toEqual({
      limit: 30, offset: 0, reviewState: 'all', minRisk: 0,
    })
    expect(securityListOptions({ limit: 50, offset: 200, reviewState: 'new', minRisk: 70 }))
      .toEqual({ limit: 50, offset: 200, reviewState: 'new', minRisk: 70 })
  })

  it('rejects invalid limits, status and risk values', () => {
    for (const bad of [
      { limit: 0 }, { limit: 51 }, { limit: 1.5 }, { offset: -1 },
      { minRisk: 101 }, { minRisk: -1 }, { reviewState: 'something-else' },
    ]) {
      expect(() => securityListOptions(bad as Parameters<typeof securityListOptions>[0])).toThrow()
    }
  })

  it('requires real event, actor, action and an explained decision', async () => {
    for (const input of [
      { id: 'invalid', actorId, action: 'reviewed', reason: 'Reviewed for abuse' },
      { id: uuid, actorId: 'invalid', action: 'reviewed', reason: 'Reviewed for abuse' },
      { id: uuid, actorId, action: 'delete', reason: 'Reviewed for abuse' },
      { id: uuid, actorId, action: 'dismissed', reason: '   ' },
    ]) {
      await expect(reviewSecurityEvent(input as Parameters<typeof reviewSecurityEvent>[0])).rejects.toThrow()
    }
    expect(mocks.rpc).not.toHaveBeenCalled()
  })

  it('uses the single transactional review-and-audit RPC', async () => {
    const result = await reviewSecurityEvent({
      id: uuid, actorId, action: 'reviewed',
      reason: '  Manually checked the reported event  ',
      clientId: 'test-mcp-client',
    })
    expect(mocks.rpc).toHaveBeenCalledOnce()
    expect(mocks.rpc).toHaveBeenCalledWith('review_contact_security_event', {
      p_event_id: uuid,
      p_actor: actorId,
      p_action: 'reviewed',
      p_reason: 'Manually checked the reported event',
      p_client: 'test-mcp-client',
    })
    expect(result).toEqual({ id: uuid, review_state: 'reviewed', audited: true })
  })

  it('does not claim audit success when RPC failed or the event was already reviewed', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: false, error: null })
    await expect(reviewSecurityEvent({
      id: uuid, actorId, action: 'reviewed', reason: 'Manually checked',
    })).rejects.toThrow()
    mocks.rpc.mockResolvedValueOnce({ data: null, error: { message: 'write unavailable' } })
    await expect(reviewSecurityEvent({
      id: uuid, actorId, action: 'dismissed', reason: 'Manually checked',
    })).rejects.toThrow()
  })
})
