import { beforeEach, describe, expect, it, vi } from 'vitest'

const { getUser, single, maybeSingle, assurance } = vi.hoisted(() => ({
  getUser: vi.fn(), single: vi.fn(), maybeSingle: vi.fn(), assurance: vi.fn(),
}))
vi.mock('next/headers', () => ({ cookies: async () => ({ getAll: () => [], set: vi.fn() }) }))
vi.mock('@supabase/ssr', () => ({
  createServerClient: () => ({
    auth: { getUser, mfa: { getAuthenticatorAssuranceLevel: assurance } },
    from: () => ({ select: () => ({ eq: () => ({ single, maybeSingle }) }) }),
  }),
}))

import { requireAdmin, requireAdminIdentity } from '@/app/admin/_actions/auth'
import { isAdminSession } from '@/lib/api-admin-auth'

describe('admin browser session assurance', () => {
  beforeEach(() => {
    vi.clearAllMocks()
    process.env.NEXT_PUBLIC_SUPABASE_URL = 'https://example.supabase.co'
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY = 'test'
    getUser.mockResolvedValue({ data: { user: { id: 'test-admin', factors: [{ status: 'verified' }] } }, error: null })
    single.mockResolvedValue({ data: { role: 'admin' }, error: null })
    maybeSingle.mockResolvedValue({ data: { role: 'admin' }, error: null })
  })
  it.each([['aal1', 'aal1'], ['aal1', 'aal2'], ['aal2', 'aal1']])('denies privileged actions for %s/%s but permits MFA setup', async (currentLevel, nextLevel) => {
    assurance.mockResolvedValue({ data: { currentLevel, nextLevel }, error: null })
    await expect(requireAdmin()).rejects.toThrow('MFA required')
    await expect(isAdminSession()).resolves.toBe(false)
    await expect(requireAdminIdentity()).resolves.toBeUndefined()
  })
  it('allows repeated privileged actions in the same verified session without a new challenge', async () => {
    assurance.mockResolvedValue({ data: { currentLevel: 'aal2', nextLevel: 'aal2' }, error: null })
    await expect(requireAdmin()).resolves.toBeUndefined()
    await expect(requireAdmin()).resolves.toBeUndefined()
    await expect(isAdminSession()).resolves.toBe(true)
  })
  it('denies stale AAL2 without a verified factor', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'test-admin', factors: [] } }, error: null })
    assurance.mockResolvedValue({ data: { currentLevel: 'aal2', nextLevel: 'aal2' }, error: null })
    await expect(requireAdmin()).rejects.toThrow('MFA required')
    await expect(isAdminSession()).resolves.toBe(false)
    await expect(requireAdminIdentity()).resolves.toBeUndefined()
  })
  it('rejects a non-admin even at AAL2', async () => {
    single.mockResolvedValue({ data: { role: 'user' }, error: null })
    maybeSingle.mockResolvedValue({ data: { role: 'user' }, error: null })
    assurance.mockResolvedValue({ data: { currentLevel: 'aal2', nextLevel: 'aal2' }, error: null })
    await expect(requireAdmin()).rejects.toThrow('does not have admin access')
    await expect(requireAdminIdentity()).rejects.toThrow('does not have admin access')
    await expect(isAdminSession()).resolves.toBe(false)
    expect(assurance).not.toHaveBeenCalled()
  })
  it('fails closed on unavailable assurance', async () => {
    assurance.mockResolvedValue({ data: null, error: new Error('unavailable') })
    await expect(requireAdmin()).rejects.toThrow('MFA required')
    await expect(isAdminSession()).resolves.toBe(false)
  })
})
