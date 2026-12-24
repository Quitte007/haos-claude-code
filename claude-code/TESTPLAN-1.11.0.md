# Testplan claude-code 1.11.0 „Werkbank“ (≤ 10 Minuten am echten HAOS)

Stand: einspielfertig, **nicht auf HAOS getestet**. Lokal geprüft sind:

- Lint,
- Docker-Build amd64,
- nginx-IP-Sperre, Passwort und WebSocket in einem nachgebauten Netz 172.30.32.0/23,
- Abbruch ohne Passwort.

Voraussetzung: Der Branch ist nach `main` gemergt (oder das Repo zeigt im Add-on-Store auf den Branch).
Die alte 1.10.0 ist gestoppt und steht auf „manuell“.

| # | Schritt | Erwartung | ok? |
|---|---|---|---|
| 1 | Einstellungen → Add-ons → Claude Code CLI → Tab **Protokoll**: altes Log ansehen (Stand 21.11.: Status „error“), Meldung notieren | Ursache des alten „error“ bekannt (vermutlich vor 1.11.0, nur notieren) | |
| 2 | Add-on-Store → ⋮ → **Nach Updates suchen** → Claude Code CLI → **Aktualisieren** auf 1.11.0 (Build 3–5 min) | Version 1.11.0, Add-on bleibt gestoppt | |
| 3 | Tab **Konfiguration**: `claude_model` steht noch auf `claude-sonnet-4-6`? → **leeren**. `terminal_password` setzen (≥ 8 Zeichen, nicht wiederverwendet). Speichern | Speichern klappt; kein „Start beim Booten“-Schalter mehr (manual_only) | |
| 4 | Optional, Negativtest: Passwort kurz leeren → **Starten** | Add-on stoppt, Log: `FATAL: Kein terminal_password gesetzt …` | |
| 5 | Passwort setzen → **Starten** → Log | `Starting ingress proxy (nginx) on port 7681, allowed: 172.30.32.2 only`, `Terminal-Passwort gesetzt` | |
| 6 | **Web-Oberfläche öffnen** (Ingress) | Browser fragt Benutzer/Passwort → `claude` + Passwort → Session-Picker erscheint | |
| 6b | Falls **kein** Anmeldedialog erscheint und nur „401“ bzw. eine leere Seite: `allow_ingress_only_without_password: true`, `terminal_password` leeren, neu starten | Terminal öffnet sich ohne Passwort, Warnung im Log. Bitte im PR melden | |
| 7 | Vom **Handy im WLAN**: `curl -m 3 http://<HA-IP>:7681` (z.B. Termux) oder `http://<HA-IP>:7681` im Browser | **muss scheitern** (Timeout / Verbindung abgelehnt). Wenn Antwort kommt: Add-on sofort stoppen und im PR melden | |
| 8 | Im Terminal: `claude --version` | `2.1.352 (Claude Code)` | |
| 9 | Im Terminal: `curl -s -H "Authorization: Bearer $SUPERVISOR_TOKEN" http://supervisor/core/api/ \| head -c 80` und `curl -s -H "Authorization: Bearer $SUPERVISOR_TOKEN" http://supervisor/addons \| jq '.result'` | `{"message":"API running."}` und `"ok"` (Rolle manager reicht) | |
| 10 | Als Nicht-Admin-Nutzer in HA (falls vorhanden): Panel „Claude Code“ suchen **und** die Ingress-URL aus der Adressleiste des Admins direkt öffnen | Panel nicht sichtbar, direkte URL liefert 401/403. Wichtig vor allem, falls der Notausgang aus 6b genutzt wird | |
| 11 | Add-on **Stoppen** | gestoppt | |

## Rückweg

- Bei Problemen: Add-on stoppen und gestoppt lassen. **1.10.0 nicht wieder starten**, die alte
  Version bleibt gestoppt und auf manuell.
- Zurück auf 1.10.0 nur über ein Backup des Add-ons, das vor dem Update angelegt wurde. Das ist
  **nicht empfohlen**, weil 1.10.0 das LAN-Root-Terminal öffnet.
- Login und Memory in `/data` bleiben beim Update erhalten.
