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
    uk: {
      title: 'Дані безпеки під час звернень через контактну форму',
      paragraphs: [
        'Для захисту контактної форми від спаму та зловживань під час надсилання повідомлення ми зберігаємо час запиту, результат перевірки й обмежені технічні ознаки ризику. Це можуть бути загальна категорія браузера, приблизна країна та мережеві ознаки, а також псевдонімні ідентифікатори, які змінюються щодня. Ми не зберігаємо IP-адреси у відкритому вигляді, повні заголовки браузера чи постійні відбитки пристроїв. За цими ознаками не можна надійно встановити особу.',
        'Правова підстава: законний інтерес у захисті сервісу та запобіганні зловживанням, стаття 6(1)(f) GDPR. Технічні події видаляються через 30 днів, записи ручної перевірки через 90 днів. Для самих звернень діють окремі строки зберігання. Доступ мають лише авторизовані адміністратори та інтеграції з багатофакторною автентифікацією.',
        'Додаткова перевірка VPN, проксі, Tor та хостинг-мереж через IPinfo вимкнена за замовчуванням. Якщо її увімкнути після правової перевірки, IP-адресу може бути передано цьому постачальнику для короткого запиту. Ознаки мережі не доводять особу чи неправомірні дії.'
      ],
    },
    it: {
      title: 'Dati di sicurezza delle richieste di contatto',
      paragraphs: [
        'Per proteggere il modulo di contatto da spam e abusi, alla sua trasmissione registriamo data e ora, esito dei controlli e segnali tecnici di rischio limitati. Possono comprendere il tipo generale di browser, il Paese approssimativo, alcune informazioni sulla rete e identificatori pseudonimi che cambiano ogni giorno. Non conserviamo indirizzi IP in chiaro, stringhe complete del browser o impronte permanenti del dispositivo. Questi segnali non consentono di identificare con certezza una persona.',
        'Base giuridica: legittimo interesse alla sicurezza del servizio e alla prevenzione degli abusi, articolo 6, paragrafo 1, lettera f), GDPR. Gli eventi di sicurezza sono eliminati dopo 30 giorni e i registri delle verifiche manuali dopo 90 giorni. Per le richieste di contatto valgono termini di conservazione separati. L’accesso è limitato agli amministratori e alle integrazioni autorizzate con autenticazione a più fattori.',
        'Il controllo aggiuntivo di VPN, proxy, Tor e servizi di hosting tramite IPinfo è disattivato per impostazione predefinita. Se attivato dopo una verifica legale, l’indirizzo IP può essere trasmesso al fornitore per la breve interrogazione. La classificazione della rete non prova l’identità né un comportamento illecito.'
      ],
    },
    es: {
      title: 'Datos de seguridad de las solicitudes de contacto',
      paragraphs: [
        'Para proteger el formulario de contacto contra el spam y los abusos, al enviarlo registramos la fecha, la hora, el resultado de las comprobaciones y señales técnicas de riesgo limitadas. Estas pueden incluir la categoría general del navegador, el país aproximado, información sobre la red e identificadores seudónimos que cambian cada día. No almacenamos direcciones IP en texto claro, identificadores completos del navegador ni huellas permanentes del dispositivo. Estas señales no permiten identificar con certeza a una persona.',
        'Base jurídica: interés legítimo en proteger el servicio y prevenir abusos, artículo 6.1.f del RGPD. Los eventos se eliminan a los 30 días y los registros de revisiones manuales a los 90 días. Las solicitudes de contacto tienen plazos de conservación propios. Solo pueden acceder administradores e integraciones autorizadas con autenticación multifactor.',
        'La comprobación adicional de VPN, proxies, Tor y redes de alojamiento mediante IPinfo está desactivada por defecto. Si se activa tras una revisión jurídica, la dirección IP podrá transmitirse al proveedor para una consulta breve. Las categorías de red no demuestran la identidad ni una conducta indebida.'
      ],
    },
    pt: {
      title: 'Dados de segurança dos pedidos de contacto',
      paragraphs: [
        'Para proteger o formulário de contacto contra spam e abusos, ao enviá-lo registamos a data, a hora, o resultado das verificações e sinais técnicos de risco limitados. Estes podem incluir a categoria geral do navegador, o país aproximado, informações sobre a rede e identificadores pseudónimos que mudam diariamente. Não guardamos endereços IP em texto simples, identificadores completos do navegador ou impressões digitais permanentes do dispositivo. Estes sinais não permitem identificar uma pessoa com segurança.',
        'Base jurídica: interesse legítimo na proteção do serviço e na prevenção de abusos, artigo 6.º, n.º 1, alínea f), do RGPD. Os eventos de segurança são eliminados após 30 dias e os registos de revisão manual após 90 dias. Os pedidos de contacto seguem prazos próprios. O acesso é limitado a administradores e integrações autorizadas com autenticação multifator.',
        'A verificação adicional de VPN, proxy, Tor e redes de alojamento através da IPinfo está desativada por predefinição. Se for ativada após análise jurídica, o endereço IP pode ser transmitido ao fornecedor para uma consulta breve. A classificação da rede não prova a identidade nem uma conduta indevida.'
      ],
    },
    ja: {
      title: 'お問い合わせ時のセキュリティ情報',
      paragraphs: [
        'お問い合わせフォームの迷惑送信や不正利用を防ぐため、送信時刻、確認結果、限定的な技術上のリスク情報を記録します。一般的なブラウザーの種類、おおよその国やネットワーク情報、毎日変わる仮名化識別子が含まれる場合があります。IPアドレスの平文、ブラウザー情報の全文、端末を継続的に識別するフィンガープリントは保存しません。これらの情報から個人を確実に特定することはできません。',
        '法的根拠は、サービスの保護と不正利用防止に関する正当な利益（GDPR第6条第1項(f)）です。セキュリティ記録は30日後、手動審査の監査記録は90日後に削除します。お問い合わせ本文には別の保存期間が適用されます。アクセスは多要素認証を備えた認可済み管理者と管理連携に限定されます。',
        'IPinfoを用いたVPN、プロキシ、Tor、ホスティングネットワークの追加照会は初期状態では無効です。法的確認後に有効化した場合、短時間の照会のためIPアドレスが事業者に送信されることがあります。ネットワーク判定は本人確認や不正行為の証拠ではありません。'
      ],
    },
    ko: {
      title: '문의 제출 시 보안 정보',
      paragraphs: [
        '문의 양식의 스팸과 악용을 방지하기 위해 제출 시간, 검사 결과, 제한적인 기술적 위험 신호를 기록합니다. 여기에는 일반적인 브라우저 유형, 대략적인 국가와 네트워크 정보, 매일 변경되는 가명 식별자가 포함될 수 있습니다. 원본 IP 주소, 전체 브라우저 식별 문자열 또는 지속적인 기기 지문은 저장하지 않습니다. 이러한 신호만으로 개인의 신원을 확실하게 확인할 수 없습니다.',
        '법적 근거는 서비스 보호와 악용 방지를 위한 정당한 이익(GDPR 제6조 제1항 (f))입니다. 보안 이벤트는 30일 후, 수동 검토 기록은 90일 후 삭제됩니다. 문의 내용에는 별도 보관 기간이 적용됩니다. 다중 인증을 갖춘 승인된 관리자와 관리 연동만 접근할 수 있습니다.',
        'IPinfo를 통한 VPN, 프록시, Tor 및 호스팅 네트워크 추가 확인은 기본적으로 비활성화되어 있습니다. 법적 검토 후 활성화할 경우 짧은 조회를 위해 IP 주소가 제공업체에 전송될 수 있습니다. 네트워크 분류는 신원이나 부정행위의 증거가 아닙니다.'
      ],
    },
  }
  const turnstileDisclosure = {
    de: 'Zum Schutz des Kontaktformulars verwenden wir Cloudflare Turnstile (Cloudflare, Inc.). Beim Öffnen des Kontaktformulars kann Cloudflare technische Sicherheitssignale wie IP-Adresse, Browserdaten und TLS-Merkmale verarbeiten, um automatisierte Eingaben zu erkennen. Die Verarbeitung dient der Missbrauchsabwehr auf Grundlage unseres berechtigten Interesses (Art. 6 Abs. 1 lit. f DSGVO). Für Angaben zu Cloudflares Datenverarbeitung und internationalen Übermittlungen siehe https://www.cloudflare.com/de-de/turnstile-privacy-policy/. Die Formularnachricht wird nicht zur Bot-Prüfung an Cloudflare übermittelt.',
    en: 'We use Cloudflare Turnstile (Cloudflare, Inc.) to protect the contact form against automated submissions. When the contact form is opened, Cloudflare may process technical security signals including IP address, browser information and TLS characteristics. The legal basis is our legitimate interest in preventing abuse (GDPR Art. 6(1)(f)). Cloudflare describes its data processing and international transfers at https://www.cloudflare.com/turnstile-privacy-policy/. The message text is not submitted to Cloudflare for bot detection.',
    uk: 'Для захисту контактної форми від ботів ми використовуємо Cloudflare Turnstile (Cloudflare, Inc.). Під час відкриття форми Cloudflare може обробляти IP-адресу, дані браузера та TLS для перевірки безпеки. Правова підстава: законний інтерес у запобіганні зловживанням, стаття 6(1)(f) GDPR. Докладніше: https://www.cloudflare.com/turnstile-privacy-policy/. Текст повідомлення не передається Cloudflare для перевірки ботів.',
    it: 'Per proteggere il modulo di contatto dagli invii automatizzati utilizziamo Cloudflare Turnstile (Cloudflare, Inc.). Quando si apre il modulo, Cloudflare può trattare segnali tecnici quali indirizzo IP, informazioni sul browser e caratteristiche TLS. La base giuridica è il nostro legittimo interesse nella prevenzione degli abusi (art. 6, par. 1, lett. f, GDPR). Informazioni sul trattamento e sui trasferimenti: https://www.cloudflare.com/turnstile-privacy-policy/. Il testo del messaggio non viene trasmesso a Cloudflare per la verifica.',
    es: 'Utilizamos Cloudflare Turnstile (Cloudflare, Inc.) para proteger el formulario de contacto contra envíos automatizados. Al abrir el formulario, Cloudflare puede procesar señales técnicas como la dirección IP, datos del navegador y características TLS. La base jurídica es nuestro interés legítimo en prevenir abusos (art. 6.1.f del RGPD). Información sobre el tratamiento y las transferencias: https://www.cloudflare.com/turnstile-privacy-policy/. El texto del mensaje no se envía a Cloudflare para esta comprobación.',
    pt: 'Utilizamos o Cloudflare Turnstile (Cloudflare, Inc.) para proteger o formulário de contacto contra submissões automáticas. Ao abrir o formulário, a Cloudflare pode tratar sinais técnicos como o endereço IP, informações do navegador e características TLS. A base jurídica é o nosso interesse legítimo em prevenir abusos (artigo 6.º, n.º 1, alínea f), do RGPD). Detalhes sobre tratamento e transferências: https://www.cloudflare.com/turnstile-privacy-policy/. O texto da mensagem não é enviado à Cloudflare para esta verificação.',
    ja: 'お問い合わせフォームの自動送信を防ぐため、Cloudflare Turnstile（Cloudflare, Inc.）を利用します。フォームを開く際に、CloudflareがIPアドレス、ブラウザー情報、TLSの特徴などの技術的なセキュリティ情報を処理する場合があります。法的根拠は不正利用防止の正当な利益（GDPR第6条第1項(f)）です。詳細は https://www.cloudflare.com/turnstile-privacy-policy/ をご覧ください。お問い合わせ本文はボット判定のためにCloudflareへ送信されません。',
    ko: '문의 양식의 자동 전송을 방지하기 위해 Cloudflare Turnstile(Cloudflare, Inc.)을 사용합니다. 양식을 열 때 Cloudflare가 IP 주소, 브라우저 정보 및 TLS 특성 등 기술적 보안 신호를 처리할 수 있습니다. 법적 근거는 악용 방지를 위한 정당한 이익(GDPR 제6조 제1항 (f))입니다. 처리 및 국제 이전에 관한 내용은 https://www.cloudflare.com/turnstile-privacy-policy/ 에서 확인할 수 있습니다. 문의 내용은 봇 확인을 위해 Cloudflare에 전송되지 않습니다.',
  } satisfies Record<typeof legalLocale, string>

  const security = securitySections[legalLocale]

  const isCustom = usesCustomLegalCopy(config.privacyPolicyCustom, legalLocale)

  return (
    <LegalDocumentContent
      title={PRIVACY_DOC_TITLE[legalLocale]}
      streamLabel={PRIVACY_STREAM[legalLocale]}
      sections={[...sections, { id: 'contact-security', title: security.title,
        paragraphs: isCustom ? [security.title + '\n' + [...security.paragraphs, turnstileDisclosure[legalLocale]].join('\n\n')] : [...security.paragraphs, turnstileDisclosure[legalLocale]] }]}
      isCustom={isCustom}
      backHref="/"
      backLabel={t('newsletter.backHome')}
    />
  )
}
