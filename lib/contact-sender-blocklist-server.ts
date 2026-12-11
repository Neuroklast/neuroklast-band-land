import 'server-only'
import { db } from '@/lib/neurokore/server'
import { senderBlockTargets, type SenderBlockKind } from './contact-sender-blocklist'

export async function isContactSenderBlocked(email: string): Promise<boolean> {
  const targets = senderBlockTargets(email)
  const client = db()
  const results = await Promise.all([
    client.from('contact_sender_blocks').select('id').eq('kind', 'email').eq('value', targets.email).limit(1),
    client.from('contact_sender_blocks').select('id').eq('kind', 'domain').eq('value', targets.domain).limit(1),
  ])
  if (results.some(result => result.error || !result.data)) throw new Error('Sender blocklist unavailable')
  return results.some(result => (result.data?.length ?? 0) > 0)
}

export async function setContactSenderBlock(actor: string, kind: SenderBlockKind, id: string, blocked: boolean) {
  const { error } = await db().rpc('set_contact_sender_block', {
    p_actor: actor, p_kind: kind, p_id: id, p_blocked: blocked,
  })
  if (error) throw new Error('Sender blocklist update failed')
}
