# Sicherheit / Security

## Bekannte Lücke: claude-code ≤ 1.10.0

Das Add-on **Claude Code CLI** bis einschließlich **1.10.0** startet ein Web-Terminal (ttyd) mit
`host_network` auf `0.0.0.0:7681` **ohne Login**. Im Terminal läuft Claude Code als root mit
`--dangerously-skip-permissions`, dazu kommen weitreichende Add-on-Rechte (`full_access`,
`docker_api`, `hassio_role: admin`). Wer das Add-on gestartet hat, hat damit jedem Gerät im LAN
ein Root-Terminal auf dem Home-Assistant-Host geöffnet.

**Was tun:** Add-on stoppen und gestoppt lassen, auf **1.11.0** aktualisieren, sobald veröffentlicht.
Ab 1.11.0 gibt es keinen LAN-Port mehr, Zugriff nur über HA-Ingress mit Passwort
(Details: `claude-code/DOCS.md`, Abschnitt *Security*). Wer 1.10.0 im LAN laufen hatte, sollte
das HA-Log und die Konfiguration auf unerwartete Änderungen prüfen und Zugangsdaten erneuern
(HA-Langzeit-Tokens, Claude-Login).

English: claude-code ≤ 1.10.0 exposes an unauthenticated root web terminal on port 7681 to the
LAN. Stop it and update to 1.11.0 once released.

## Unterstützte Versionen

| Add-on | unterstützt |
|---|---|
| claude-code | ≥ 1.11.0 (nach Veröffentlichung) |
| airconnect | jeweils neueste Version |
| cd-ripper | jeweils neueste Version |

## Sicherheitslücke melden

Bitte **nicht** als öffentliches Issue. Stattdessen über GitHub:
**Security → Report a vulnerability** (Private Vulnerability Reporting) in diesem Repository.
Bitte angeben: betroffenes Add-on und Version, Schritte zum Nachvollziehen, mögliche Auswirkung.
Antwort in der Regel innerhalb von 14 Tagen.

Please do not open a public issue; use *Security → Report a vulnerability* in this repository.
