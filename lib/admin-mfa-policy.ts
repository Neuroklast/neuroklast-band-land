/**
 * Mandatory MFA for every admin page, with only the sign-in / challenge
 * and standalone route handlers excluded from navigation redirects.
 * Sensitive handlers and actions enforce assurance independently.
 */
const NON_PAGE_ADMIN_ROUTES = new Set([
  '/admin/login',
  '/admin/login/submit',
  '/admin/logout',
  '/admin/mfa',
  '/admin/data/export',
  '/admin/privacy/export',
  '/admin/privacy/complete',
])

export function requiresAdminMfaPage(pathname: string, method: string): boolean {
  if (method !== 'GET' && method !== 'HEAD') return false
  const normalized = pathname.replace(/\/+$/, '') || '/'
  return (normalized === '/admin' || normalized.startsWith('/admin/')) &&
    !NON_PAGE_ADMIN_ROUTES.has(normalized)
}

/** Use factors from a fresh Auth getUser/listFactors response, not the cached JWT/session.
 * Auth JS can report nextLevel === currentLevel after the last factor is removed.
 */
export function requiresAdminMfaChallenge(
  assurance: { currentLevel: string | null; nextLevel: string | null } | null | undefined,
  error: unknown,
  factors: readonly { status: string }[] | null | undefined,
): boolean {
  return Boolean(error || assurance?.currentLevel !== 'aal2' || assurance.nextLevel !== 'aal2' ||
    !factors?.some(factor => factor.status === 'verified'))
}
