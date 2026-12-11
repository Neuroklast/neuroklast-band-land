import { beforeEach, describe, expect, it, vi } from 'vitest'

const state = vi.hoisted(() => ({
  admin: vi.fn(async () => 'actor'),
  sameOrigin: vi.fn((_request: Request) => undefined),
  limit: vi.fn(async () => undefined),
  mutate: vi.fn(async () => undefined),
}))
vi.mock('@/lib/neurokore/server', () => ({
  admin: state.admin,
  sameOrigin: state.sameOrigin,
  limit: state.limit,
  body: (request: Request) => request.json(),
  json: (value: unknown, status = 200) => Response.json(value, { status }),
}))
vi.mock('@/lib/contact-sender-blocklist-server', () => ({ setContactSenderBlock: state.mutate }))
import { POST } from '@/app/api/admin/contact-inbox/sender-block/route'

const id = '00000000-0000-4000-8000-000000000001'
const request = (payload: unknown) => new Request('https://example.com/api/admin/contact-inbox/sender-block', {
  method: 'POST', body: JSON.stringify(payload),
})

describe('contact sender block authorization and validation', () => {
  beforeEach(() => {
    state.admin.mockReset().mockResolvedValue('actor')
    state.sameOrigin.mockReset()
    state.limit.mockReset().mockResolvedValue(undefined)
    state.mutate.mockReset().mockResolvedValue(undefined)
  })
  it('passes validated intent and authenticated actor to the mutation', async () => {
    expect((await POST(request({ id, kind: 'domain', blocked: true }))).status).toBe(200)
    expect(state.mutate).toHaveBeenCalledWith('actor', 'domain', id, true)
  })
  it('rejects unauthorized and MFA-required sessions', async () => {
    state.admin.mockRejectedValue(new Error('MFA required'))
    expect((await POST(request({ id, kind: 'email', blocked: true }))).status).toBe(403)
    expect(state.mutate).not.toHaveBeenCalled()
  })
  it('rejects cross-origin calls', async () => {
    state.sameOrigin.mockImplementation(() => { throw new Error('Invalid origin') })
    expect((await POST(request({ id, kind: 'email', blocked: true }))).status).toBe(403)
    expect(state.mutate).not.toHaveBeenCalled()
  })
  it('rejects client supplied sender data', async () => {
    expect((await POST(request({ id, kind: 'email', blocked: true, value: 'victim@example.com' }))).status).toBe(400)
    expect(state.mutate).not.toHaveBeenCalled()
  })
  it('does not acknowledge failed persistence', async () => {
    state.mutate.mockRejectedValue(new Error('transaction failed'))
    expect((await POST(request({ id, kind: 'email', blocked: true }))).status).toBe(403)
  })
})
