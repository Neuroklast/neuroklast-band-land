import { z } from 'zod'
import { admin, body, json, limit, sameOrigin } from '@/lib/neurokore/server'
import { senderBlockKind } from '@/lib/contact-sender-blocklist'
import { setContactSenderBlock } from '@/lib/contact-sender-blocklist-server'

export const runtime = 'nodejs'

export async function POST(request: Request) {
  try {
    sameOrigin(request)
    await limit(request, 'admin-contact-sender-block', 30)
    const actor = await admin()
    const input = z.object({ id: z.uuid(), kind: senderBlockKind, blocked: z.boolean() }).strict().safeParse(await body(request))
    if (!input.success) return json({ error: 'Invalid sender block request' }, 400)
    await setContactSenderBlock(actor, input.data.kind, input.data.id, input.data.blocked)
    return json({ ok: true })
  } catch {
    return json({ error: 'Sender block could not be updated' }, 403)
  }
}
