import { createActionClient } from '@/lib/supabaseServer'
import { requireAdminIdentity } from '@/app/admin/_actions/auth'
import { safeAdminMfaReturnTo } from '@/lib/admin-login-redirect'
import { requiresAdminMfaChallenge } from '@/lib/admin-mfa-policy'
import AdminMfaPanel from './AdminMfaPanel'

export const dynamic = 'force-dynamic'

export default async function AdminMfaPage({
  searchParams,
}: {
  searchParams: Promise<{ returnTo?: string }>
}) {
  await requireAdminIdentity()
  const params = await searchParams
  const returnTo = safeAdminMfaReturnTo(params.returnTo ?? '/admin', 'https://neuroklast.net')
  const supabase = await createActionClient()
  const [assurance, factors] = await Promise.allSettled([
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
    supabase.auth.mfa.listFactors(),
  ])
  const assuranceResult = assurance.status === 'fulfilled' ? assurance.value : null
  const factorResult = factors.status === 'fulfilled' ? factors.value : null
  const unavailable = !assuranceResult?.data || !!assuranceResult.error || !factorResult?.data || !!factorResult.error

  return (
    <main className="min-h-screen bg-zinc-950 px-4 py-10 text-zinc-200">
      <div className="mx-auto max-w-xl">
        {unavailable ? (
          <p role="alert">Two-factor authentication is temporarily unavailable. Reload to try again.</p>
        ) : (
          <AdminMfaPanel
            verifiedFactorId={factorResult?.data?.totp?.[0]?.id ?? null}
            currentLevel={requiresAdminMfaChallenge(assuranceResult?.data, assuranceResult?.error, factorResult?.data?.all) ? 'aal1' : 'aal2'}
            returnTo={returnTo}
          />
        )}
        <form action="/admin/logout" method="POST" className="mt-4">
          <button type="submit" className="text-sm text-zinc-400 underline">Sign out</button>
        </form>
      </div>
    </main>
  )
}
