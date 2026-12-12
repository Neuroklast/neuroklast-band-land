# Security Center: Datenschutzbewertung und Freigabeprotokoll

Status: **Technische Schutzmaßnahmen umgesetzt; externe IPinfo-Abfrage nicht freigegeben.** Diese Vorlage ersetzt weder eine anwaltliche Prüfung noch unterschriebene Verträge. Die im Folgenden offenen Punkte dürfen nicht als geprüft oder abgeschlossen dargestellt werden.

Stand: 12. Dezember 2026.

## 1. Verantwortlichkeit und Zwecke

Verantwortlicher: Betreiber von neuroklast.net, wie im aktuell veröffentlichten Impressum ausgewiesen. Diese Vorlage erzeugt keine neue juristische Person.

Zweck A: Schutz der Kontaktaufnahme vor automatisierten Eingaben, Spam, Belästigung, Missbrauch und übermäßiger Nutzung.
Zweck B: Administratorische Prüfung und Nachvollziehbarkeit auffälliger Kontaktanfragen.
Zweck C (optional): Überprüfung von technischen Netzwerkeigenschaften durch einen spezialisierten externen Anbieter. Dieser Zweck benötigt eine gesonderte Freigabe.

Keine Zwecke: Werbung, Website-weites Tracking, Nutzerprofilbildung über Websites hinweg, Ermittlung einer realen Person hinter VPN/Proxy/Tor oder automatische nachteilige Entscheidungen allein aufgrund eines Netzwerksignals.

## 2. Tatsächlicher Datenumfang

Nur beim Absenden des Kontaktformulars, serverseitig:

- Zeitpunkt und interne Anfrage-/Ereignis-ID.
- Technischer Verarbeitungsausgang (angenommen, Honeypot, Rate Limit, Blockregel, Botprüfung, Zustellfehler).
- Grobe Browserfamilie und technische Obfuskationssignale aus dem eingereichten Text, ohne diesen Text in der Sicherheitstabelle zu wiederholen.
- Land (ISO-2) und ASN aus Plattform-Headern, soweit verfügbar.
- Pro UTC-Tag wechselnde, mittels HMAC-SHA-256 und serverseitigem Geheimnis erzeugte Pseudonyme für IP-basierte Quelle und begrenzte Kombination aus Quelle, User-Agent und bevorzugter Sprache; keine Klartext-IP oder vollständige Browserkennung in der Sicherheitsdatenbank.
- Optionale externe Klassifizierung: vpn, proxy, tor, relay, hosting, none oder unknown. Der Typ ist eine ungenaue technische Aussage, kein Personenbeweis.
- Protokoll einer manuellen Prüfung mit interner Admin-ID, Aktion, Zeit und Begründung.

Die bestehende Tabelle der Kontaktanfragen enthält unabhängig davon Name, E-Mail, Betreff und Nachricht der absendenden Person; deren eigene Aufbewahrung und Rechte bleiben unverändert.

Nicht erfasst: installierte Schriftarten, Canvas, WebGL, Hardware-IDs, Speicherzugriff, Standortkoordinaten, versteckte übergreifende Browser-Fingerprints oder automatische Auflösung auf reale Identitäten.

## 3. Interessenabwägung, Art. 6 Abs. 1 lit. f DSGVO

**Berechtigtes Interesse:** Verfügbarkeit des öffentlichen Kontaktangebots, Abwehr wiederholter missbräuchlicher Formularanfragen und nachvollziehbare Bearbeitung eines sicherheitsrelevanten Vorfalls. Erwägungsgrund 49 DSGVO nennt Netzwerk- und Informationssicherheit als mögliches berechtigtes Interesse.

**Erforderlichkeit:** Rate Limits, Honeypot, Inhaltssperrregeln und optional ein Netzwerkklassifikator helfen bei der Bekämpfung von Angriffen. Die kurze, serverseitige Pseudonymisierung ist weniger eingriffsintensiv als dauerhaftes Fingerprinting oder vollständige IP-Speicherung. Unbekannte oder nicht geprüfte Netzwerke werden nicht als sauber bewertet. Die Klassifikation allein sperrt niemanden.

**Betroffeneninteressen:** Auch pseudonymisierte Kennungen und IP-Adressen können personenbezogene Daten sein. Betroffene rechnen bei einem Kontaktformular mit technisch notwendiger Missbrauchsabwehr, aber nicht mit verdeckter, dauerhafter Profilbildung. Deshalb: keine seitenweite Nachverfolgung, keine automatische Identitätszuschreibung, nur Serverdaten beim Senden, kurzfristige Löschung, Zugriffsschutz, transparente Hinweise und keine nachteiligen Entscheidungen allein auf Basis des Risikoscores.

**Vorläufige Schlussfolgerung:** Die lokale, minimierte Sicherheitsprotokollierung ist im beschriebenen Umfang unter Art. 6 Abs. 1 lit. f vertretbar, vorbehaltlich der Prüfung der tatsächlichen Konfiguration und einer verantwortlichen Stelle. Diese Einschätzung erstreckt sich **nicht automatisch** auf die externe IPinfo-Abfrage.

## 4. Externer Empfänger: IPinfo

Ein API-Aufruf übermittelt die öffentliche Quell-IP des Formularsenders an IPinfo zur Klassifikation. Das ist eine eigene Datenübermittlung an einen Dritten. Kein API-Aufruf erfolgt ohne ALLE folgenden Serverbedingungen:

1. \`SECURITY_IP_INTELLIGENCE_ENABLED=1\`.
2. \`SECURITY_IPINFO_COMPLIANCE_APPROVED=1\`.
3. Ein korrekt gesichertes \`IPINFO_TOKEN\`.
4. Ein zu dem bezogenen Tarif passendes \`IPINFO_API_MODE\` (plus/max/core/custom).

Ohne Freigabe bleiben Netzwerktypen \`unknown\`; das Security Center benennt den Konfigurationsstatus. Die API-Adresse ist im Code fest hinterlegt, das Token wird nur serverseitig über HTTPS im Authorization-Header übertragen; keine Weitergabe von Namen, E-Mail-Adressen oder Nachrichtenkörpern. Antworten werden auf benötigte Booleans reduziert, Quell-IP wird nicht in der Sicherheitstabelle gespeichert.

**Vor Aktivierung zwingend durch den Verantwortlichen zu dokumentieren:**

- [ ] Die konkret geltenden Bedingungen und die Rolle von IPinfo (Auftragsverarbeiter oder eigenständiger Verantwortlicher) für die API-Request-IP sind geprüft.
- [ ] Sofern Auftragsverarbeitung vorliegt: Vertrag nach Art. 28 DSGVO wirksam vereinbart und Unterauftragsverarbeiter geprüft.
- [ ] Ort der Datenverarbeitung und etwaige Übermittlungen außerhalb des EWR sind geprüft; geeignete Garantien bzw. ein einschlägiger Angemessenheitsbeschluss liegen vor, soweit erforderlich (Art. 44 ff DSGVO).
- [ ] Externer Abgleich gegenüber rein interner Abwehr erforderlich und verhältnismäßig; dokumentierte Entscheidung einschließlich Risikoabwägung.
- [ ] Aufbewahrung und Protokollierung der an IPinfo übertragenen Abfragen beim Anbieter überprüft.
- [ ] Datenschutzerklärung ist auf Anbieter, Zweck, Datenkategorien, Rechtsgrundlage, Empfänger, Auslandstransfer und Betroffenenrechte angepasst.
- [ ] Tarif, Kontingent, Testantworten und Fehlerverhalten des tatsächlichen IPinfo-Tokens verifiziert.
- [ ] Freigabe dokumentiert mit verantwortlicher Person, Datum und Vertragsnachweis, bevor der Schalter aktiv wird.

Eine bloße Existenz eines öffentlich auffindbaren DPA-Textes ist **kein Nachweis** für eine wirksame Vereinbarung für das konkrete Konto.

## 5. Endgeräteschutz (§ 25 TDDDG)

Die Implementierung nutzt keine zusätzliche Abfrage oder Speicherung auf dem Endgerät für ein hochentropisches Geräteprofil. Sie wertet nur zur Anfrage bereits übertragene HTTP-Header und das eingereichte Formular aus. Wird später aktiv Canvas, WebGL, Schriftarten-, Sensor- oder anderes Fingerprinting eingeführt, ist die gesonderte Prüfung von § 25 TDDDG und gegebenenfalls Einwilligung **vor** dessen Aktivierung erforderlich. Die gegenwärtige Freigabe deckt solche Funktionen nicht ab.

## 6. Speicherbegrenzung und Zugriffsrechte

- Sicherheitsereignisse: 30 Tage nach Erstellung.
- Admin-Audit: 90 Tage.
- Kontaktpostfach: separate bestehende Fristen, bei konkreter beweisrelevanter Belästigung ein gesondert dokumentierter Prozess statt pauschal längerer Speicherung.
- Supabase-Tabelle: RLS aktiv; keine SELECT-Berechtigungen für \`anon\` und \`authenticated\`, nur service_role.
- Adminoberfläche und MCP: bestehender verifizierter Administratorzugriff, MFA, OAuth-Client-Prüfung und protokollierte Mutationen.
- Löschung im täglichen CRON_SECRET-gesicherten Job. Bei Ausfall des Jobs ist eine operative Fehlermeldung zu prüfen.

## 7. Transparenz und Betroffenenrechte

Die Datenschutzerklärung enthält einen zusätzlichen Abschnitt in den acht unterstützten Sprachen. Neben dem Absenden des Formulars wird auf die technische Sicherheitsauswertung hingewiesen. Auskunft, Löschung und Widerspruch müssen entlang der tatsächlich gespeicherten Daten und gesetzlichen Ausnahmen bearbeitet werden. Eine täglich wechselnde Kennung ist keine verlässliche Identitätsfeststellung und darf nicht als solche für Auskünfte verwendet werden.

## 8. Sicherheitsprüfung und verbleibende Schritte

Technisch überprüft: CI, Lint, Typecheck, Tests, Datenbank-SQL/RLS, MFA-gesteuerte MCP-Verträge, Einmaligkeit von Prüfeinträgen, minimaler Datensatz und externe API-Deaktivierung ohne Freigabe.

Vor Aktivierung der externen Abfrage fehlen derzeit: produktiver IPinfo-API-Zugang, freigegebene Vertrags- und Drittlandprüfung und ein echter Test des API-Tarifs. Der Merge des standardmäßig abgeschalteten Codes aktiviert keinen externen Datenfluss.

Rechtsgrundlagen und Referenzquellen:
- https://eur-lex.europa.eu/eli/reg/2016/679/oj/eng (insbesondere Art. 5, 6, 13, 28, 32, 44 ff, Erwägungsgrund 49)
- https://www.gesetze-im-internet.de/ttdsg/__25.html
- https://ipinfo.io/developers/ip-privacy-detection-api-data
- https://www.bfdi.bund.de/SharedDocs/Downloads/DE/DSK/Orientierungshilfen/OH_Digitale-Dienste.pdf?__blob=publicationFile&v=1
