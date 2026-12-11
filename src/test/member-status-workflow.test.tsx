import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { EditMemberForm } from '@/app/admin/(protected)/members/[id]/EditMemberForm'
import { updateMember } from '@/app/admin/_actions/members'

const mocks = vi.hoisted(() => {
  const write = vi.fn()
  const byId = vi.fn()
  const navigate = vi.fn()
  const refresh = vi.fn()
  return { write, byId, navigate, refresh }
})
vi.mock('@/lib/supabaseAdmin', () => ({
  createAdminClient: () => ({ from: () => ({ update: mocks.write }) }),
}))
vi.mock('@/app/admin/_actions/auth', () => ({
  runAdminAction: (action: () => unknown) => action(),
}))
vi.mock('@/app/admin/_actions/context', () => ({ validateAdminActionAsAdmin: () => ({ ok: true }) }))
vi.mock('@/app/admin/_components/MediaSourcePicker', () => ({ MediaSourcePicker: () => null }))
vi.mock('@/hooks/use-unsaved-changes', () => ({ useUnsavedChanges: () => undefined }))
vi.mock('next/cache', () => ({ revalidatePath: vi.fn() }))
vi.mock('next/navigation', () => ({ useRouter: () => ({ push: mocks.navigate, refresh: mocks.refresh }) }))

describe('member status editor', () => {
  beforeEach(() => {
    vi.clearAllMocks()
    mocks.write.mockReturnValue({ eq: mocks.byId })
    mocks.byId.mockResolvedValue({ error: null })
  })

  it('marks a hidden profile former without changing its external photo or showing it', async () => {
    render(<EditMemberForm resolvedPhotoUrl="https://example.test/artist.jpg" member={{
      id: 'existing-member', name: 'Artist', role: 'Vocals', bio: 'Biography',
      photo_storage_path: null, display_order: 2, active: false, membership_status: 'current',
    }} />)
    const visibility = screen.getByRole('checkbox', { name: 'Visible on site' })
    fireEvent.change(screen.getByRole('combobox', { name: 'Membership' }), { target: { value: 'former' } })
    expect(visibility).not.toBeChecked()
    fireEvent.click(screen.getByRole('button', { name: 'Save' }))
    await waitFor(() => expect(mocks.byId).toHaveBeenCalledWith('id', 'existing-member'))
    const payload = JSON.parse(JSON.stringify(mocks.write.mock.calls[0][0]))
    expect(payload).toEqual({ name: 'Artist', role: 'Vocals', bio: 'Biography', display_order: 2, active: false, membership_status: 'former' })
    await waitFor(() => expect(mocks.navigate).toHaveBeenCalledWith('/admin/members'))
  })

  it('rejects an invalid membership status without any write', async () => {
    const form = new FormData()
    form.set('name', 'Artist')
    form.set('membership_status', 'hidden')
    expect(await updateMember('existing-member', form)).toHaveProperty('error')
    expect(mocks.write).not.toHaveBeenCalled()
  })
})
