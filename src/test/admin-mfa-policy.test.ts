import { describe, expect, it } from 'vitest'
import { requiresAdminMfaChallenge, requiresAdminMfaPage } from '@/lib/admin-mfa-policy'

describe('mandatory admin MFA policy', () => {
  it.each(['/admin', '/admin/ai-content', '/admin/releases', '/admin/security', '/admin/integrations',
    '/admin/soundpacks/new', '/admin/billing', '/admin/billing/invoices/123', '/admin/oauth/consent',
    '/admin/future-page'])('requires MFA for %s', (route) => {
    expect(requiresAdminMfaPage(route, 'GET')).toBe(true)
    expect(requiresAdminMfaPage(route + '/', 'HEAD')).toBe(true)
  })

  it.each(['/admin/mfa', '/admin/login', '/admin/login/submit', '/admin/logout',
    '/admin/data/export', '/admin/privacy/export', '/admin/privacy/complete',
    '/api/admin/contact-inbox/status', '/administrator', '/'])('does not MFA-redirect %s', route => {
    expect(requiresAdminMfaPage(route, 'GET')).toBe(false)
  })

  it('does not redirect action methods to HTML', () => {
    expect(requiresAdminMfaPage('/admin/ai-content', 'POST')).toBe(false)
  })

  const verified = [{ status: 'verified' }]

  it('only accepts a currently verified and still enrolled MFA session', () => {
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal1', nextLevel: 'aal1' }, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal1', nextLevel: 'aal2' }, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal2', nextLevel: 'aal1' }, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal2', nextLevel: 'aal2' }, null, verified)).toBe(false)
    expect(requiresAdminMfaChallenge(null, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: null, nextLevel: 'aal2' }, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal2', nextLevel: null }, null, verified)).toBe(true)
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal2', nextLevel: 'aal2' }, new Error('auth unavailable'), verified)).toBe(true)
  })

  it.each([{ factors: [] }, { factors: [{ status: 'unverified' }] }, { factors: undefined }])('denies a stale AAL2 JWT without a live verified factor', ({ factors }) => {
    expect(requiresAdminMfaChallenge({ currentLevel: 'aal2', nextLevel: 'aal2' }, null, factors)).toBe(true)
  })
})
