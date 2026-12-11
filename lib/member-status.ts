import { z } from 'zod'

export const MEMBER_STATUSES = ['current', 'former'] as const
export const memberStatusSchema = z.enum(MEMBER_STATUSES)
export type MemberStatus = z.infer<typeof memberStatusSchema>
export const DEFAULT_MEMBER_STATUS: MemberStatus = 'current'

export const MEMBER_STATUS_LABELS: Record<MemberStatus, string> = {
  current: 'Current member',
  former: 'Former member',
}
