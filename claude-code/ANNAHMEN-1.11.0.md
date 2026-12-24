# Annahmen und Entscheidungen – claude-code 1.11.0 „Werkbank“

Wo die Lage unklar war, gilt die vorsichtigere Annahme. Jede Annahme steht hier mit Begründung.
Quellen: HA-Entwicklerdoku (jetzt unter contributors.home-assistant.io/apps/…, die alten
developers.home-assistant.io/docs/add-ons/…-Links leiten dorthin um) und der Quellcode von
home-assistant/supervisor.

## A1/A2 – Netzwerk und Login

**ANNAHME: Ohne `host_network` und ohne `ports` ist Port 7681 aus dem LAN nicht erreichbar.**
Begründung: Ohne `host_network` hängt der Container im internen Supervisor-Netz (hassio-Bridge,
172.30.32.0/23). Ein Port wird am Host nur veröffentlicht, wenn er unter `ports:` steht
(Doku configuration: „Ports to expose on the host“). Die Doku zum Security-Rating gibt
„no host network and no port mapped to the host“ Bonuspunkte, setzt die Abschottung also voraus.
Einen Satz „das Bridge-Netz ist aus dem LAN nicht routbar“ gibt es in der Doku nicht. Deshalb wird
das in TESTPLAN-1.11.0.md am echten HAOS geprüft (`curl` vom Handy auf Port 7681 muss scheitern).

**ANNAHME: Andere Add-ons im internen Netz könnten Port 7681 erreichen.**
Ingress verbindet sich mit der Container-IP des Add-ons (supervisor/api/ingress.py), ttyd muss also
auf dem Container-Interface erreichbar sein. Damit wäre es auch für jedes andere Add-on im
hassio-Netz erreichbar. Die Doku sagt dazu: „Only accept connections from 172.30.32.2. Deny
everything else.“ Umsetzung: nginx lauscht auf 7681 mit `allow 172.30.32.2; deny all;`, ttyd selbst
lauscht nur auf dem Unix-Socket `/var/run/ttyd.sock`, Besitzer `nginx:nginx` (`--socket-owner`).
Lokal in einem nachgebauten Docker-Netz 172.30.32.0/23 geprüft:

- 403 von 172.30.32.50,
- 401 von 172.30.32.2 ohne oder mit falschem Passwort,
- 200 mit Passwort,
- 101 beim WebSocket-Upgrade.

Das ist ein Test auf dem Entwicklerrechner, **nicht auf HAOS**.

**ANNAHME: Basic Auth (`ttyd --credential`) hinter HA-Ingress ist möglich, aber nicht bewiesen.**
Laut Quellcode filtern weder der Core- noch der Supervisor-Ingress-Proxy den
`Authorization`-Header oder den `WWW-Authenticate`-Header der Antwort. Ob der Browser den
Anmeldedialog im Ingress-iframe zuverlässig zeigt, ist nicht belegt; ein Issue dazu wurde nicht
gefunden. Die HA-Doku empfiehlt sogar: „Do not ask for a login. The user is already logged in to
Home Assistant.“ Das Community-Add-on „Advanced SSH & Web Terminal“ verlässt sich allein auf Ingress.

Entscheidung, da zweifelhaft:

- Standard ist die vorsichtigere Variante: **ohne `terminal_password` startet das Terminal nicht**
  (`bashio::exit.nok` mit klarer Log-Meldung). Mit gesetztem Passwort startet ttyd mit
  `--credential claude:<passwort>`. Unter 8 Zeichen gibt es ebenfalls Abbruch.
- Ausweg, falls der Anmeldedialog hinter Ingress auf HAOS nicht funktioniert: die Option
  `allow_ingress_only_without_password: true`. Dann schützen allein der HA-Login und die
  Ingress-Sitzung. Seit 1.11.0 gilt außerdem `panel_admin: true`: Der Supervisor lässt laut
  supervisor/api/ingress.py nur HA-Administratoren durch, Nicht-Admins bekommen 403. Dazu kommt die
  IP-Sperre in nginx. Das wird mit einer Warnung im Log quittiert.
  Grenze des Notausgangs (Security-Review): Alles, was beim Supervisor eine Ingress-Sitzung
  anlegen kann, kommt über 172.30.32.2 an nginx vorbei. Das sind HA-Core und vermutlich Add-ons mit
  `hassio_role: admin`. Der Notausgang ist deshalb nur vorübergehend gedacht.
- Benutzername fest `claude`, damit das Feld nicht zum zweiten Geheimnis wird.

**ANNAHME: Das Passwort steht in der Prozessliste im Container.**
ttyd nimmt das Credential nur als Argument an, ein Prozess im Container sieht es also per `ps`.
Wer im Container ist, hat aber ohnehin root und das Terminal. Außerhalb des Containers gelten die
Rechte von `docker_api`/`full_access` (siehe RECHTE-1.11.0.md). Das Passwort wird nicht geloggt.

**ANNAHME: Der ttyd-Token ist das Base64 des Credentials (ttyd-Design).** Über die Leitung geht es
nur zwischen Browser, HA-Ingress (bei HTTPS verschlüsselt) und dem internen Netz. Ohne HTTPS am
HA-Frontend ist auch der HA-Login im Klartext. Das ist kein neues Risiko von 1.11.0.

**Netzdienste ohne host_network (A1)**, belegt mit contributors.home-assistant.io/apps/guides/communication/:

| Aufruf im Code/Template | Weg | Funktioniert ohne host_network? |
|---|---|---|
| `bashio::config …` (ttyd/run, Wrapper) | `http://supervisor/addons/self/options/config` | ja, „Every app reaches the others by host name“, `supervisor` = 172.30.32.2 |
| `http://supervisor/core/api/states`, `/services`, `/core/api/services/<d>/<s>` (Template) | Core-REST-API über den Supervisor-Proxy | ja, „`http://supervisor/core/api/` maps to the REST API“ (`homeassistant_api: true`) |
| `http://supervisor/addons`, `/addons/<slug>/restart`, `/core/restart`, `/core/logs`, `/core/check`, `/core/info`, `/info` (Template) | Supervisor-API | ja, gleicher Hostname `supervisor`; Rolle siehe A3 |
| `ws://supervisor/core/websocket` (falls Claude es nutzt) | WebSocket-API | ja, laut Doku |
| `ha_url` = `http://homeassistant:8123` (Option) | Core direkt im internen Netz | ja, Hostname `homeassistant` (braucht dort aber ein Nutzer-Token) |
| Claude Code → Anthropic-API, npm, GitHub | ausgehend über Docker-NAT | ja, ausgehende Verbindungen gehen weiter |
| `/login` (Abo-Anmeldung) | Link öffnen, Code einfügen, kein eingehender Port | ja |
| `ip`, `ss` im Terminal | zeigen nur noch das Container-Netz statt der Host-Interfaces | eingeschränkt, siehe RECHTE-1.11.0.md |

Es gibt im Code keinen Aufruf der `ha`-CLI (nicht im Image installiert).

## A3 – Rolle und Start

**ANNAHME: `hassio_role: manager` reicht für alles, was das Add-on dokumentiert.**
Laut Rollen-Tabelle darf manager „Most of the API: apps, the store, backups, Core, the host, the OS,
and the plugins. Not the security settings of apps, wiping the data disk, or the SSH keys of the
host“. Code (supervisor/api/middleware/security.py): nur `/addons/*/security`, `/os/datadisk/wipe`,
`/os/ssh/authorized_keys` und nicht gelistete Pfade brauchen admin.

| Funktion (Template/README/Commit-Historie) | Endpunkt | manager? |
|---|---|---|
| Add-ons auflisten, neu starten | `/addons`, `/addons/<slug>/restart` | ja |
| Core neu starten, Logs, Config-Check, Info | `/core/*` | ja |
| Supervisor-/System-Info | `/info`, `/supervisor/info`, `/host/info` | ja |
| Backups anlegen | `/backups/*` | ja |
| Mounts sehen (Grund für admin in 1.10.0) | `/mounts` | **ANNAHME: nein**, `/mounts` steht nicht in der Manager-Liste des Codes (Stand supervisor@main). Lesen geht weiter über `findmnt`/`/proc/mounts` im Container (full_access) und `journald`. |
| Protection Mode anderer Add-ons ändern | `/addons/<slug>/security` | nein, das soll das Add-on auch nicht |

Wird `/mounts` gebraucht, ist das ein bewusster Folge-PR (siehe RECHTE-1.11.0.md).

**`boot: manual_only`** – laut Doku gültig: „`manual_only` turns it off and does not let the user turn
it on.“ Die Supervisor-Version, ab der es das gibt, war nicht zu ermitteln.
ANNAHME: Ein aktueller HAOS (Dez. 2026) kennt den Wert. Ein sehr alter Supervisor würde die
config.yaml ablehnen, das Add-on erschiene dann nicht im Store; dann auf `manual` zurückgehen.

## A4/A5 – Version von Claude Code und Modelle

**Gepinnt: 2.1.352.** npm-dist-tags am 24.12.2026:

- `stable` = 2.1.352 (17.12.2026)
- `latest` = `next` = 2.1.358 (24.12.2026, beim Pinnen wenige Stunden alt)
- baustein5 nutzte 2.1.302 (16.10.2026)

ANNAHME: Der `stable`-Kanal ist für ein Add-on, das als root ohne Rückfragen läuft, die vorsichtigere
Wahl als eine Version vom selben Tag.

Folge: Laut Claude-Code-Doku (code.claude.com/docs/en/model-config) brauchen `claude-opus-5-6` und
`claude-sonnet-5-6` mindestens 2.1.354. Im Paket 2.1.352 kommen die IDs `claude-opus-5-5`,
`claude-sonnet-5-5`, `claude-fable-5-2`, `claude-haiku-5-5` und `claude-sonnet-4-6` vor, die 5.6-IDs
nicht (per grep im gebauten Image geprüft).

**ANNAHME: `claude_model` leer lassen ist sicherer als ein fester Standard.** Der alte Standard
`claude-sonnet-4-6` ist laut Claude-Code-Doku seit 17.12.2026 nicht mehr in den Pro/Max-Plänen. Leer
heißt: Claude Code wählt das Standardmodell, das die gepinnte Version für das Konto kennt. Achtung:
HA übernimmt beim Update gespeicherte Optionen. Wer `claude-sonnet-4-6` gespeichert hat, muss das
Feld leeren (steht in CHANGELOG, DOCS und TESTPLAN).

Empfehlung: auf eine Version ≥ 2.1.354 gehen, sobald der `stable`-Tag dort steht. Das ist ein
eigener Patch-Release, nur `ARG CLAUDE_CODE_VERSION` ändern.
