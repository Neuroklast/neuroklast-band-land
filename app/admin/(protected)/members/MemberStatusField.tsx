import { AdminField } from '@/app/admin/_components/AdminField'
import { DEFAULT_MEMBER_STATUS, MEMBER_STATUS_LABELS, MEMBER_STATUSES, type MemberStatus } from '@/lib/member-status'

export function MemberStatusField({
  id, inputClass, labelClass, status = DEFAULT_MEMBER_STATUS,
}: { id: string; inputClass: string; labelClass: string; status?: MemberStatus }) {
  return (
    <AdminField id={id} label="Membership" labelClassName={labelClass}>
      <select id={id} name="membership_status" defaultValue={status} className={inputClass}>
        {MEMBER_STATUSES.map(value => (
          <option key={value} value={value}>{MEMBER_STATUS_LABELS[value]}</option>
        ))}
      </select>
    </AdminField>
  )
}
