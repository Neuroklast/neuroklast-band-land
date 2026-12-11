import { beforeEach, describe, expect, it, vi } from 'vitest'

const state = vi.hoisted(() => ({
  rules: [] as { kind: string; value: string }[],
  error: false,
  rpc: vi.fn(async (_name: string, _args: unknown) => ({ error: null as unknown })),
}))
vi.mock('server-only', () => ({}))
vi.mock('@/lib/neurokore/server', () => ({
  db: () => ({
    from: () => ({
      select: () => ({
        eq: (_key: string, kind: string) => ({
          eq: (_key: string, value: string) => ({
            limit: async () => ({ data: state.error ? null : state.rules.filter(rule => rule.kind === kind && rule.value === value), error: state.error ? new Error('offline') : null }),
          }),
        }),
      }),
    }),
    rpc: state.rpc,
  }),
}))
import { isContactSenderBlocked, setContactSenderBlock } from '@/lib/contact-sender-blocklist-server'

describe('contact sender enforcement', () => {
  beforeEach(() => {
    state.rules = [{ kind: 'email', value: 'spam@example.com' }, { kind: 'domain', value: 'blocked.example.com' }]
    state.error = false
    state.rpc.mockReset().mockResolvedValue({ error: null })
  })
  it('matches exact case-normalized emails and domains only', async () => {
    expect(await isContactSenderBlocked('SPAM@EXAMPLE.COM')).toBe(true)
    expect(await isContactSenderBlocked('other@example.com')).toBe(false)
    expect(await isContactSenderBlocked('someone@BLOCKED.EXAMPLE.COM')).toBe(true)
    expect(await isContactSenderBlocked('someone@sub.blocked.example.com')).toBe(false)
    expect(await isContactSenderBlocked('someone@notblocked.example.com')).toBe(false)
  })
  it('rejects lookup failure instead of allowing delivery', async () => {
    state.error = true
    await expect(isContactSenderBlocked('other@example.com')).rejects.toThrow()
  })
  it('does not report successful mutation if the transaction fails', async () => {
    state.rpc.mockResolvedValue({ error: new Error('audit failed') })
    await expect(setContactSenderBlock('actor', 'domain', 'case', true)).rejects.toThrow()
  })
})
