import { z } from 'zod'

export const senderBlockKind = z.enum(['email', 'domain'])
export type SenderBlockKind = z.infer<typeof senderBlockKind>

export function senderBlockTargets(email: string): { email: string; domain: string } {
  const normalized = z.string().trim().email().max(254).parse(email).toLowerCase()
  return { email: normalized, domain: normalized.slice(normalized.lastIndexOf('@') + 1) }
}
