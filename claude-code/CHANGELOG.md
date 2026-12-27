# Changelog – Claude Code CLI

## 1.11.1

- `addon_config` aus `map` entfernt. Es kollidierte mit `config` (beide zielen auf `/config`);
  im Container lag dort ohnehin die HA-Konfiguration. Pfade bleiben unverändert:
  `/config` = HA-Konfiguration, `/addon_configs` = Konfiguration aller Add-ons (inkl. dieses).
- CI: Der Add-on-Linter für claude-code blockiert wieder (kein `continue-on-error` mehr).
- Bewusst offen: Umstieg `config` → `homeassistant_config` (Linter-Warnung). Er verschiebt die
  HA-Konfiguration nach `/homeassistant`; bestehende `/data/CLAUDE.md` nennen aber `/config`,
  und das Add-on überschreibt diese Datei nie. Das braucht einen eigenen Migrationsschritt.

## 1.11.0 „Werkbank“

**Sicherheitsupdate. Alle Nutzer von ≤ 1.10.0 sollten aktualisieren.**
In ≤ 1.10.0 war das Web-Terminal (root, `claude --dangerously-skip-permissions`)
über `host_network` auf Port 7681 im ganzen LAN ohne Login erreichbar.

Netz und Zugriff:

- `host_network` und der `ports`-Eintrag entfallen. Kein LAN-Port mehr, Zugriff nur über HA-Ingress.
- ttyd lauscht nur noch auf einem Unix-Socket. Davor sitzt nginx auf Port 7681, der nur den
  Supervisor-Ingress-Proxy (172.30.32.2) durchlässt.
- Neue Option `terminal_password` (Pflicht, mind. 8 Zeichen, Benutzer `claude`). Ohne Passwort
  startet das Terminal nicht und das Add-on hält mit einer klaren Log-Meldung an.
- Neue Option `allow_ingress_only_without_password` (Standard `false`). Sie ist der Ausweg,
  falls der Passwort-Dialog hinter Ingress nicht erscheint. Dann schützt nur der HA-Login.
  Nur vorübergehend gedacht: Jeder HA-Admin und alles, was eine Ingress-Sitzung öffnen kann,
  bekommt dann das Root-Terminal.
- `panel_admin` steht wieder auf dem Standard `true`: Das Panel ist nur für HA-Administratoren
  sichtbar (vorher `false` = alle HA-Nutzer). Laut Supervisor-Code wird das auch serverseitig
  durchgesetzt, auf HAOS noch nicht geprüft (TESTPLAN Schritt 10).

Rechte und Start:

- `hassio_role: admin` → `manager`. Details in RECHTE-1.11.0.md und ANNAHMEN-1.11.0.md.
- `boot: manual` → `manual_only`: Autostart ist aus und lässt sich nicht einschalten.
- Hardware- und Systemrechte unverändert, Bestandsaufnahme in RECHTE-1.11.0.md.
- Die `devices`-Liste entfällt: neben `full_access` war sie wirkungslos (Linter-Befund).
- Architekturen `armhf` und `armv7` entfallen (von Home Assistant seit 2025.12 nicht mehr unterstützt).

Build und Bedienung:

- Claude Code fest auf **2.1.352** gepinnt (`ARG CLAUDE_CODE_VERSION`, npm-Tag `stable`), statt `@latest`.
- `claude_model` ist jetzt optional, Standard leer: Claude Code nimmt das Standardmodell des Kontos.
  `claude-sonnet-4-6` war hier Standard, ist aber seit 17.12.2026 nicht mehr in den Pro/Max-Plänen.
  **Wer das Feld noch mit dem alten Wert gespeichert hat: leeren** (HA übernimmt gespeicherte Optionen).
- Lint-Fixes: `cd … || exit`, ein RUN-Layer, UTF-8-BOM aus config.yaml entfernt.
- DOCS.md: Sicherheitsabschnitt oben, Pfad `/config` statt `/homeassistant`, aktuelle Modell-IDs.

## 1.10.0

- Volle Supervisor-Sicht für Diagnose: `hassio_role: admin`, `docker_api`, `journald`, `all_addon_configs:rw`.

## 1.9.0 und älter

Siehe Git-Historie (`git log -- claude-code/`).
