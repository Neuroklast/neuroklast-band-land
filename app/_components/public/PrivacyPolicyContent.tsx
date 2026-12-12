'use client'

import type { LegalConfig } from '@/lib/legal-content'
import { PRIVACY_DOC_TITLE, PRIVACY_STREAM } from '@/lib/legal-i18n'
import { buildPrivacyPolicySections, resolveLegalLocale, usesCustomLegalCopy } from '@/lib/legal-templates'
import { useLocale } from '@/contexts/LocaleContext'
import { LegalDocumentContent } from './LegalDocumentContent'

interface PrivacyPolicyContentProps {
  config: LegalConfig
}

export function PrivacyPolicyContent({ config }: PrivacyPolicyContentProps) {
  const { locale, t } = useLocale()
  const legalLocale = resolveLegalLocale(locale)
  const sections = buildPrivacyPolicySections(config, legalLocale)

  const securitySections = {
    de: {
      title: 'Sicherheitsdaten bei Kontaktanfragen',
      paragraphs: [
        'Zum Schutz unseres Kontaktformulars gegen Spam, automatisierte Anfragen und Missbrauch erfassen wir beim Absenden Datum und Uhrzeit, Verarbeitungsentscheidung und technische Risikosignale. Dazu zählen die grobe Browserfamilie, sofern verfügbar ein Länder- und Netzwerkhinweis und täglich wechselnde pseudonyme Kennungen auf Basis von übermittelten Anfrageinformationen. Im Security Center werden keine Klartext-IP-Adressen, vollständigen User-Agent-Zeichenfolgen oder dauerhaften Canvas-, WebGL- oder Schriftarten-Fingerprints gespeichert. Die Zuordnung zu einer natürlichen Person ist anhand dieser Signale nicht zuverlässig möglich.',
        'Rechtsgrundlage ist unser berechtigtes Interesse an der Sicherung des Kontaktangebots und der Abwehr von Missbrauch (Art. 6 Abs. 1 lit. f DSGVO). Die Ereignisdaten werden nach 30 Tagen gelöscht, die Protokolle einer manuellen Prüfung nach 90 Tagen. Kontaktanfragen selbst haben eigene, in dieser Erklärung beschriebene Aufbewahrungsregeln. Zugriff erhalten nur autorisierte Administratoren mit Mehrfaktor-Authentifizierung und entsprechend freigegebene, MFA-gesicherte Verwaltungsintegrationen.',
        'Eine ergänzende Abfrage eines spezialisierten Netzwerkdienstes (IPinfo) zur Erkennung von VPN-, Proxy-, Tor-, Relay- und Hosting-Netzen findet nur statt, wenn diese Funktion ausdrücklich aktiviert wurde. Hierfür kann die IP-Adresse für die kurze Prüfung an den Dienst übermittelt werden. Netzwerkeinstufungen sind Hinweise, keine Beweise für Identität oder Fehlverhalten. Eine solche externe Prüfung erfordert vor Aktivierung die Prüfung von Auftragsverarbeitung, Drittlandtransfer und Informationspflichten.'
      ],
    },
    en: {
      title: 'Security data for contact enquiries',
      paragraphs: [
        'To protect the contact form against spam and automated abuse, we record submission time, processing outcomes and limited technical risk indicators. These may include broad browser family, approximate country and network information, and daily-rotating pseudonymous request identifiers derived from transmitted request information. The Security Center does not retain plaintext IP addresses, complete user-agent strings or persistent canvas, WebGL or font fingerprints. These indicators do not reliably identify an individual.',
        'The legal basis is our legitimate interest in securing the contact service and preventing abuse (GDPR Art. 6(1)(f)). Security events are removed after 30 days and manual-review audit records after 90 days. Contact messages follow separate retention terms. Access is restricted to authorised administrators with MFA and specifically approved MFA-protected administrative integrations.',
        'An optional external network intelligence service (IPinfo) may classify VPN, proxy, Tor, relay and hosting networks only when explicitly enabled. In that case the connecting IP address may be sent to the provider for the short lookup. Classification is a technical indicator, not proof of identity or wrongdoing. A processing agreement, international transfers and transparency obligations must be reviewed before enabling this lookup.'
      ],
    },
  }
  const security = securitySections[legalLocale === 'de' ? 'de' : 'en']

  const isCustom = usesCustomLegalCopy(config.privacyPolicyCustom, legalLocale)

  return (
    <LegalDocumentContent
      title={PRIVACY_DOC_TITLE[legalLocale]}
      streamLabel={PRIVACY_STREAM[legalLocale]}
      sections={[...sections, { id: 'contact-security', title: security.title,
        paragraphs: isCustom ? [security.title + '\n' + security.paragraphs.join('\n\n')] : security.paragraphs }]}
      isCustom={isCustom}
      backHref="/"
      backLabel={t('newsletter.backHome')}
    />
  )
}
