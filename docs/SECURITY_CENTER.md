# Security Center: Kontaktformular, Missbrauchsabwehr und MCP

## Umfang

- Adminoberfläche: /admin/security-center mit Übersicht, Risikofiltern, Ereignissen und prüfbaren, begründeten Statusänderungen.
- MFA ist für den Adminbereich verpflichtend (admin(), zentrale MFA-Routen-Policy).
- MCP ist nur mit verifiziertem Supabase-Admin, zugelassenem OAuth-Client und serverseitig bestätigter MFA-Berechtigung verfügbar.
- MCP: security_center_overview, security_events_list, security_event_get, security_event_review.
- Der Kontaktformularpfad protokolliert minimale technische Ereignisse zu Annahme, Ablehnung, Honeypot, Rate Limit, Turnstile und Zustellfehlern. Er verändert die bestehende Resend-Zustellung nicht.
- Automatisches Sperren allein anhand eines VPNs, einer Geolokation, einer Tageskennung oder eines Risikoscores ist ausdrücklich ausgeschlossen.

## Datenminimierung

contact_security_events enthält keine Klartext-IP, keinen vollständigen User-Agent, keine Namen, E-Mail-Adressen oder Nachrichtenkörper. Die Verknüpfung zu einer akzeptierten Kontaktanfrage erfolgt nur über eine interne UUID. Browserfamilie, Länder- und ASN-Informationen sind ungenaue, optionale Netzwerksignale. Der Risikoscore ist ein technischer Hinweis und kein Persönlichkeitsprofil.

HMAC-SHA-256 auf Basis von RATE_LIMIT_SALT erzeugt pro UTC-Tag wechselnde, zweckgebundene Kennungen für IP-Quelle und eine begrenzte Kombination aus Quelle, User-Agent und primärer Sprachkennung. Keine Client-Fingerprints durch Canvas, WebGL, installierte Schriften oder Browser-Speicher. Wenn vertrauenswürdige Plattformheader fehlen, bleibt die Quelle unbekannt. Die Kennungen können innerhalb desselben Tages wiederkehrende Anfragen anzeigen, identifizieren aber keine Person und sind über Tage nicht zuverlässig verknüpfbar.

Erkennbare Unicode-Formatierungszeichen und automatisierte User-Agents sind lediglich Risikosignale. Sie sind kein Nachweis für Täterschaft oder Fehlverhalten.

## Freiwillige Netzwerkerkennung

IPinfo-Privacy-Lookup unterstützt VPN, Proxy, Tor, Relay und Hosting-Kategorien.
Die Funktion ist ausdrücklich standardmäßig ausgeschaltet:
- SECURITY_IP_INTELLIGENCE_ENABLED=1
- SECURITY_IPINFO_COMPLIANCE_APPROVED=1 (erst nach abgeschlossener und dokumentierter Interessenabwägung, Vertragssichtung und Prüfung internationaler Übermittlungen)
- IPINFO_TOKEN muss vorhanden sein.
- IPINFO_API_MODE=plus (Standard), max, core oder custom. Plus/Max liefern einzelne VPN-, Proxy-, Tor- und Relay-Signale, Core nur allgemeine Anonymitäts-/Hosting-Indikatoren, Custom nutzt den separaten Legacy-Endpunkt. Ein unvollständiges Ergebnis bleibt unbekannt. Die aktuell gebuchten IPinfo-Daten müssen zum Modus passen.

Vor dem Einschalten: Auftragsverarbeitung und Drittlandübermittlung prüfen, Verzeichnis der Verarbeitungstätigkeiten und Datenschutzerklärung vervollständigen und Erforderlichkeit dokumentieren. Eine Anfrage überträgt die aktuelle IP kurzzeitig an IPinfo. Keine Speicherung der IP als Klartext in unserer Ereignistabelle. Bei Ausfall oder Mehrdeutigkeit bleibt network_state=unknown, niemals automatisch none. Ergebnisse nicht zur Identifizierung von Personen verwenden.

## Speicher- und Zugriffsschutz

- contact_security_events: 30 Tage, automatische Löschung durch /api/cron/privacy-retention.
- contact_security_audit: 90 Tage, automatische Löschung durch denselben Job.
- Die dazu verknüpften Kontaktanfragen folgen der separaten geltenden Aufbewahrungsregel (abgeschlossene 180 Tage, alle anderen maximal 365 Tage).
- Tabellen haben RLS aktiviert, PUBLIC/anon/authenticated haben keine Rechte, nur der serverseitige service_role. Der MCP-Endpunkt und die Adminoberfläche prüfen Adminrolle und MFA.
- Eine manuelle Prüfung wird in einem atomaren RPC samt actor_id, optionalem OAuth client und Begründung protokolliert. Keine unüberprüfbaren Statusänderungen.
- Protokolle enthalten keine Sicherheits-Tokens, Klartext-IP oder Betreff/Nachricht. Keine Debug-Logs mit personenbezogenen Daten.

## Auslieferungsreihenfolge

1. SQL-Migration aus supabase/security-center.sql auf dem richtigen Supabase-Projekt anwenden (vor Anwendungscode).
2. In einem sicheren Staging-Datensatz RLS, Service-Role-Zugriff, RPC und Löschroutine testen.
3. Deploy mit vorhandenem RATE_LIMIT_SALT; optionalen IPinfo-Lookup auslassen, bis rechtliche Voraussetzungen verifiziert sind.
4. Eine erlaubte Kontaktanfrage und abgewiesene Bot-Anfrage testen. Resend-Zustellung und Admin-Ereignis ohne Inhaltsleak überprüfen.
5. MFA-freie Anfragen an /admin/security-center und /api/mcp müssen 401/403 erhalten. Geprüfter Admin muss lesen können; unberechtigte Nutzer weder Ereignisse noch Audit einsehen.
6. review/dismiss mit Begründung durch Admin/MCP testen. Audit muss nachweisbar sein; kein blockierender Seiteneffekt.
7. Cron einmal autorisiert ausführen, Löschgrenzen verifizieren. Löschung darf niemals Kontaktpostfach-Belege irrtümlich löschen.
8. Datenschutzhinweise über alle angebotenen Sprachversionen prüfen und rechtlich freigeben. Spezielle Beweissicherung bei konkreten Drohungen erfordert gesonderten dokumentierten Prozess.

## Rechtlicher Hinweis

Technische Umsetzung ist keine anwaltliche Datenschutz-Zertifizierung. Für die endgültige Inbetriebnahme sind Interessenabwägung (Art. 6 Abs. 1 lit. f DSGVO), Information nach Art. 13 DSGVO, Zweckbindung, Löschfristen, Auftragsverarbeitung, mögliche internationale Übermittlungen sowie die Anwendung von § 25 TDDDG auf etwaige spätere aktive Fingerprinting-Verfahren anhand der tatsächlichen Konfiguration zu prüfen. Fingerprinting über zusätzliche Browser-Entropie oder auf anderen Seiten wird nicht eingeführt.
