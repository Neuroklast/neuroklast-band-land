'use client'

import { useState } from 'react'
import { useRouter } from 'next/navigation'
import type { SenderBlockKind } from '@/lib/contact-sender-blocklist'

export function SenderBlockButton({ id, kind, value, blocked = false, alreadyBlocked = false }: {
  id: string; kind: SenderBlockKind; value: string; blocked?: boolean; alreadyBlocked?: boolean
}) {
  const router = useRouter()
  const [busy, setBusy] = useState(false)
  const [message, setMessage] = useState('')
  const [error, setError] = useState(false)

  async function update() {
    if (busy || alreadyBlocked) return
    if (!blocked && kind === 'domain' && !window.confirm('Block all contact-form senders from ' + value + '?')) return
    setBusy(true)
    setMessage('')
    setError(false)
    try {
      const response = await fetch('/api/admin/contact-inbox/sender-block', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id, kind, blocked: !blocked }),
      })
      if (!response.ok) throw new Error('Unable to update sender block.')
      const result = await response.json()
      if (result.ok !== true) throw new Error('Unable to confirm sender block.')
      setMessage(blocked ? 'Block removed.' : 'Blocked.')
      router.refresh()
    } catch {
      setError(true)
      setMessage('Unable to update sender block. Please retry.')
    } finally { setBusy(false) }
  }

  return (
    <span className="inline-flex flex-wrap items-center gap-2">
      <button type="button" disabled={busy || alreadyBlocked || (!blocked && message === 'Blocked.')} onClick={() => void update()}
        className="min-h-10 border border-red-700 px-3 py-2 text-xs hover:bg-red-900/30 disabled:opacity-40">
        {busy ? 'Saving…' : alreadyBlocked ? (kind === 'email' ? 'Sender blocked' : 'Domain blocked (' + value + ')') : blocked ? 'Unblock ' + value : kind === 'email' ? 'Block sender' : 'Block domain (' + value + ')'}
      </button>
      {message && <span role={error ? 'alert' : 'status'} className={error ? 'text-xs text-red-300' : 'text-xs text-zinc-300'}>{message}</span>}
    </span>
  )
}
