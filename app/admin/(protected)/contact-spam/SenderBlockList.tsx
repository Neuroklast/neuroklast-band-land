import Link from 'next/link'
import { db } from '@/lib/neurokore/server'
import { senderBlockKind } from '@/lib/contact-sender-blocklist'
import { SenderBlockButton } from '../contact-inbox/SenderBlockButton'

export async function SenderBlockList({ page }: { page: number }) {
  const size = 50
  const { data, error } = await db().from('contact_sender_blocks')
    .select('id,kind,value').order('kind').order('value').range(page * size, page * size + size)
  if (error || !data) return <p role="alert">Sender blocks could not be loaded.</p>
  return (
    <section className="space-y-3 border border-zinc-800 bg-zinc-950 p-5">
      <h2 className="text-lg font-semibold">Blocked senders and domains</h2>
      <p className="text-sm text-zinc-300">These rules apply independently of the word filter. Domains match exactly.</p>
      {!data.length && <p className="text-sm">No blocks on this page.</p>}
      {data.slice(0, size).map(rule => (
        <div key={rule.id} className="flex flex-wrap items-center justify-between gap-3 border-t border-zinc-800 py-3">
          <span className="break-all text-sm">{rule.kind === 'email' ? 'Email: ' : 'Domain: '}{rule.value}</span>
          <SenderBlockButton id={rule.id} kind={senderBlockKind.parse(rule.kind)} value={rule.value} blocked />
        </div>
      ))}
      <nav className="flex gap-4 text-sm">
        {page > 0 && <Link href={'?blocks=' + (page - 1)} className="underline">Previous</Link>}
        {data.length > size && <Link href={'?blocks=' + (page + 1)} className="underline">Next</Link>}
      </nav>
    </section>
  )
}
