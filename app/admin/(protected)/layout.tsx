import { redirect } from 'next/navigation'
import { createActionClient } from '@/lib/supabaseServer'
import { requiresAdminMfaChallenge } from '@/lib/admin-mfa-policy'
import { AdminShell } from '@/app/admin/_components/AdminShell'
import { AdminHelpPalette } from '@/app/admin/_components/AdminHelpPalette'
import '@/app/admin/admin.css'

export default async function ProtectedAdminLayout({
  children,
}: {
  children: React.ReactNode
}) {
  try {
    const supabase = await createActionClient()
    const { data: { user }, error: authError } = await supabase.auth.getUser()
    if (authError || !user) {
      redirect('/admin/login')
    }
    const { data: profile, error } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single()
    if (error || (profile as { role?: string } | null)?.role !== 'admin') {
      redirect('/admin/login?error=forbidden')
    }
    const { data: assurance, error: assuranceError } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel()
    if (requiresAdminMfaChallenge(assurance, assuranceError, user.factors)) redirect('/admin/mfa')
  } catch (error) {
    if (error instanceof Error && error.message.includes('NEXT_REDIRECT')) {
      throw error // rethrow Next.js redirect
    }
    // E.g. Missing required Supabase environment variables
    redirect('/admin/login?error=config')
  }

  return (
    <div className="flex h-dvh min-h-0 flex-col overflow-hidden bg-zinc-950 text-zinc-100" data-admin-ui="true" data-lenis-prevent="">
      {/* Admin shell uses custom dark container (different from public PageLayout).
          Documented exception per AGENTS §6. All public pages use PageLayout. */}
      <AdminShell>{children}</AdminShell>
      <AdminHelpPalette />
    </div>
  )
}
