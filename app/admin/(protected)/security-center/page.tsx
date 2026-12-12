import Link from 'next/link'
import { revalidatePath } from 'next/cache'
import { redirect } from 'next/navigation'
import { AdminPageHeader } from '@/app/admin/_components/AdminPageHeader'
import { admin } from '@/lib/neurokore/server'
import { listSecurityEvents, reviewSecurityEvent, securityOverview } from '@/lib/security-center'

export const dynamic = 'force-dynamic'

async function reviewAction(formData: FormData) {
  'use server'
  const actorId = await admin()
  const id = String(formData.get('id') ?? '')
  const action = String(formData.get('action') ?? '')
  const reason = String(formData.get('reason') ?? '')
  if (action !== 'reviewed' && action !== 'dismissed') throw new Error('Invalid review action')
  await reviewSecurityEvent({ id, action, reason, actorId })
  revalidatePath('/admin/security-center')
  redirect('/admin/security-center?updated=1')
}

function age(date: string): string {
  return new Date(date).toLocaleString('de-DE', { dateStyle: 'medium', timeStyle: 'short' })
}

function riskLabel(score: number): string {
  if (score >= 70) return 'Hoch'
  if (score >= 40) return 'Prüfen'
  return 'Niedrig'
}

export default async function SecurityCenterPage({
  searchParams,
}: {
  searchParams: Promise<{ level?: string; state?: string; offset?: string; updated?: string }>
}) {
  await admin()
  const params = await searchParams
  const level = ['0', '50', '70'].includes(params.level ?? '') ? Number(params.level) : 0
  const state = (['new','reviewed','dismissed','all'].includes(params.state ?? '')
    ? params.state : 'all') as 'new' | 'reviewed' | 'dismissed' | 'all'
  const parsedOffset = Number(params.offset ?? 0)
  const offset = Number.isSafeInteger(parsedOffset) && parsedOffset >= 0 && parsedOffset <= 5000
    ? parsedOffset : 0
  let summary: Awaited<ReturnType<typeof securityOverview>> | null = null
  let listing: Awaited<ReturnType<typeof listSecurityEvents>> | null = null
  try {
    ;[summary, listing] = await Promise.all([
      securityOverview(),
      listSecurityEvents({ limit: 30, offset, minRisk: level, reviewState: state }),
    ])
  } catch {
    // No false zeroes when the security table/migration is not available.
  }
  const linkFor = (nextOffset: number) =>
    '/admin/security-center?level=' + level + '&state=' + state + '&offset=' + nextOffset

  return (
    <main className="space-y-6">
      <AdminPageHeader title="Security Center"
        description="Kontaktversuche, Bot-Signale und technische Risiken. Signale sind keine Identitätsnachweise." />
      <div className="flex flex-wrap gap-3 text-sm">
        <Link className="rounded border border-zinc-700 px-4 py-2 text-zinc-200 hover:border-red-500" href="/admin/contact-inbox">Kontaktpostfach</Link>
        <Link className="rounded border border-zinc-700 px-4 py-2 text-zinc-200 hover:border-red-500" href="/admin/contact-spam">Sperrregeln</Link>
      </div>
      {params.updated === '1' && (
        <p role="status" className="border border-emerald-800 p-3 text-emerald-200">Prüfung protokolliert.</p>
      )}
      {!summary || !listing ? (
        <p role="alert" className="border border-red-800 bg-red-950/20 p-5 text-red-200">
          Sicherheitsdaten nicht verfügbar. Datenbankmigration und Berechtigungen prüfen. Es werden keine Nullwerte vorgetäuscht.
        </p>
      ) : (
        <>
          <section aria-label="Letzte 30 Tage" className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
            {[
              ['Kontakt-Ereignisse', summary.events],
              ['Hohe Risikowerte', summary.high_risk],
              ['Offen zur Prüfung', summary.needs_review],
              ['Netzwerkhinweise', summary.network_indicators],
            ].map(([label, count]) => (
              <div key={String(label)} className="min-w-0 rounded-lg border border-zinc-800 bg-zinc-900/80 p-5">
                <p className="text-sm text-zinc-400">{label}</p>
                <p className="mt-2 text-3xl font-semibold tabular-nums text-zinc-100">{count}</p>
              </div>
            ))}
          </section>
          <section aria-label="Externe Netzwerkprüfung" className="rounded-lg border border-zinc-800 bg-zinc-950/70 px-4 py-4">
            <h2 className="text-sm font-semibold text-zinc-100">Externe Netzwerkerkennung</h2>
            <p className="mt-1 text-sm text-zinc-300">
              {summary.external_detection.status === 'compliance_pending'
                ? 'Nicht aktiv: Datenschutz- und Vertragsprüfung des externen Dienstes noch nicht freigegeben.'
                : summary.external_detection.status === 'ready'
                ? 'IPinfo ist konfiguriert. Ob eine einzelne Anfrage geprüft wurde, steht im jeweiligen Ereignis.'
                : summary.external_detection.status === 'missing_token'
                  ? 'Nicht aktiv: IPinfo-Zugangsschlüssel fehlt.'
                  : summary.external_detection.status === 'invalid_plan'
                    ? 'Nicht aktiv: Nicht unterstützter IPinfo-API-Tarif.'
                    : 'Deaktiviert: Es werden keine IP-Adressen an IPinfo übertragen.'}
            </p>
            <p className="mt-2 text-xs text-zinc-500">
              API-Modus: {summary.external_detection.plan ?? 'Unbekannt'}.
              VPN-, Proxy- und Tor-Einstufungen sind technische Hinweise und keine Personenidentifikation.
              Fehlende Daten werden als unbekannt dargestellt.
            </p>
          </section>
          <form method="get" className="flex flex-wrap items-end gap-3 rounded-lg border border-zinc-800 bg-zinc-900 p-4">
            <label className="text-sm text-zinc-300">
              Risiko
              <select name="level" defaultValue={String(level)} className="mt-2 block min-h-11 rounded border border-zinc-700 bg-zinc-950 px-3 text-zinc-100">
                <option value="0">Alle</option><option value="50">Ab 50</option><option value="70">Ab 70</option>
              </select>
            </label>
            <label className="text-sm text-zinc-300">
              Prüfung
              <select name="state" defaultValue={state} className="mt-2 block min-h-11 rounded border border-zinc-700 bg-zinc-950 px-3 text-zinc-100">
                <option value="all">Alle</option><option value="new">Offen</option>
                <option value="reviewed">Geprüft</option><option value="dismissed">Unauffällig</option>
              </select>
            </label>
            <button type="submit" className="min-h-11 rounded border border-red-800 bg-red-950/30 px-5 text-sm font-medium hover:bg-red-900/40">Filtern</button>
          </form>
          <p className="text-sm text-zinc-400">{listing.total} Ereignisse. Technische Kennungen wechseln täglich. Nur die letzten 30 Tage werden aufbewahrt.</p>
          <div className="space-y-3">
            {listing.items.map((item) => (
              <article key={item.id} className="rounded-lg border border-zinc-800 bg-zinc-900/70 p-4 sm:p-5">
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div className="min-w-0 space-y-1">
                    <p className="font-semibold text-zinc-100">{item.event_type.replaceAll('_', ' ')}</p>
                    <p className="text-xs text-zinc-400">{age(item.created_at)} · {item.review_state}</p>
                  </div>
                  <span className={'rounded border px-3 py-1 text-sm font-medium ' +
                    (item.risk_score >= 70 ? 'border-red-800 text-red-300' :
                      item.risk_score >= 40 ? 'border-amber-800 text-amber-300' :
                        'border-zinc-700 text-zinc-300')}>
                    {riskLabel(item.risk_score)} · {item.risk_score}/100
                  </span>
                </div>
                <dl className="mt-4 grid grid-cols-1 gap-3 text-sm sm:grid-cols-2 lg:grid-cols-4">
                  <div><dt className="text-xs text-zinc-500">Netzwerk</dt><dd className="text-zinc-200">{item.network_state === 'unknown' ? 'Unbekannt' : item.network_state}</dd></div>
                  <div><dt className="text-xs text-zinc-500">Land / ASN</dt><dd className="text-zinc-200">{item.country_code ?? 'Unbekannt'} / {item.asn ?? 'Unbekannt'}</dd></div>
                  <div><dt className="text-xs text-zinc-500">Browsertyp</dt><dd className="text-zinc-200">{item.browser_family}</dd></div>
                  <div><dt className="text-xs text-zinc-500">Tageskennung</dt><dd className="font-mono text-xs text-zinc-300">{item.device_key?.slice(0, 12) ?? 'Nicht verfügbar'}</dd></div>
                </dl>
                {item.risk_signals?.length > 0 && (
                  <p className="mt-3 break-words text-xs text-zinc-400">Signale: {item.risk_signals.join(', ')}</p>
                )}
                {item.contact_request_id && (
                  <Link href="/admin/contact-inbox" className="mt-3 inline-block text-sm text-red-300 underline">Kontaktvorgänge ansehen</Link>
                )}
                {item.review_state === 'new' && (
                  <form action={reviewAction} className="mt-4 flex flex-wrap items-end gap-3 border-t border-zinc-800 pt-4">
                    <input type="hidden" name="id" value={item.id} />
                    <label className="min-w-56 flex-1 text-sm text-zinc-300">Begründung
                      <input name="reason" required minLength={5} maxLength={500}
                        placeholder="Prüfung und Feststellung dokumentieren"
                        className="mt-2 min-h-11 w-full rounded border border-zinc-700 bg-zinc-950 px-3 text-zinc-100" />
                    </label>
                    <button name="action" value="reviewed" className="min-h-11 rounded border border-zinc-600 px-4 text-sm hover:bg-zinc-800">Als geprüft markieren</button>
                    <button name="action" value="dismissed" className="min-h-11 rounded border border-zinc-600 px-4 text-sm hover:bg-zinc-800">Unauffällig</button>
                  </form>
                )}
              </article>
            ))}
            {!listing.items.length && <p className="rounded-lg border border-zinc-800 p-6 text-zinc-400">Keine Ereignisse für diese Filter.</p>}
          </div>
          <nav aria-label="Seiten" className="flex gap-4 text-sm">
            {offset > 0 && <Link href={linkFor(Math.max(0, offset - 30))} className="underline">Zurück</Link>}
            {listing.next_offset !== null && <Link href={linkFor(listing.next_offset)} className="underline">Weitere Ereignisse</Link>}
          </nav>
        </>
      )}
      <p className="border-t border-zinc-800 pt-4 text-xs leading-6 text-zinc-400">
        VPN-, Proxy- und Tor-Hinweise sind unverifizierte Netzwerkinformationen, keine Aussagen über Personen.
        IP- und Gerätekennungen werden nur pseudonymisiert und zeitlich begrenzt gespeichert.
        Eine Risikoanzeige sperrt keine legitime Kontaktanfrage automatisch.
      </p>
    </main>
  )
}
