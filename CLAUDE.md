# CLAUDE.md — haos-claude-code

Öffentliches Home-Assistant-Addon-Repository (HAOS / Supervised) von Quitte007.
HA-Nutzer fügen `https://github.com/Quitte007/haos-claude-code` im Addon-Store hinzu.

> Diese Datei ist für die Entwicklung **an diesem Repo**. Sie landet nicht im Addon-Image
> (Build-Kontext ist der jeweilige Addon-Ordner). Die Anleitung, die Claude *im* Addon
> auf dem HA-System bekommt, ist `claude-code/rootfs/opt/claude-ha-template.md`.
>
> Grundlage: Commit 822584c (Branch `claude/code-git-workflow-setup-a0b8id`), neu geschrieben
> und um cd-ripper, CI/Lint und die Netzwerk-Regeln ab claude-code 1.11.0 ergänzt.

## Aufbau

```
repository.yaml          Metadaten des Addon-Repos (Name, Maintainer)
README.md                Übersicht + ausführliche Doku zum Claude-Code-Addon
SECURITY.md              Meldeweg für Sicherheitslücken
renovate.json            Renovate-Konfiguration (Versions-ARGs, Base-Image)
.github/workflows/       CI: Lint + Build-Test je Addon
.hadolint.yaml .yamllint Lint-Konfiguration (auch für lokale Prüfung)
claude-code/             Addon "Claude Code CLI" (slug: claude_code)
  config.yaml            Addon-Manifest: version, options/schema, Rechte, Mounts
  build.yaml             Base-Images pro Architektur
  Dockerfile             Alpine (hassio-addons/base), Node, ttyd, tmux, claude-code (gepinnt)
  DOCS.md                Doku-Tab im HA-Addon-Store (Sicherheitsabschnitt ganz oben)
  CHANGELOG.md           Änderungen je Version
  RECHTE-*.md ANNAHMEN-*.md TESTPLAN-*.md   Begleitdokumente zu einem Release
  rootfs/                Wird 1:1 ins Image kopiert (COPY rootfs /)
    etc/services.d/ttyd/ s6-Service (run/finish) für das Web-Terminal
    usr/local/bin/claude-ha-wrapper.sh   Setup + tmux-Session-Picker + Start von Claude
    opt/claude-ha-template.md            -> /data/CLAUDE.md beim ersten Start
    opt/tmux.conf                        -> /data/.tmux.conf beim ersten Start
airconnect/              Addon "AirConnect" (slug: airconnect), braucht host_network (mDNS/SSDP)
cd-ripper/               Addon "CD Ripper" (slug: cd_ripper), nur amd64
  rootfs/etc/services.d/cd-ripper/run    Poll-Schleife: wartet auf Audio-CD
  rootfs/usr/local/bin/rip-disc.sh       abcde-Lauf, verschiebt erkannte Alben nach output_dir
  rootfs/usr/local/lib/cd-ripper/common.sh  Hilfsfunktionen (Pfadpruefung /media/)
  tests/                 bats-Tests mit Mocks (abcde, bashio)
```

Sprache: Doku, Kommentare und Commit-Messages überwiegend **Deutsch** (DOCS.md vom
claude-code-Addon ist Englisch). Stil der jeweiligen Datei beibehalten.

## Regeln für Änderungen

- **Versionsbump ist Pflicht**: HA erkennt Updates nur über `version` in `config.yaml`.
  Jede Änderung an einem Addon → Version dort erhöhen (SemVer: Fix = Patch, Feature = Minor)
  und Eintrag in `<addon>/CHANGELOG.md`.
- **Commit-Messages** im bestehenden Format:
  - claude-code: `v1.11.0: <kurze Beschreibung>`
  - andere Addons: `airconnect 1.0.2: <kurze Beschreibung>`
- **Nutzerdaten nie überschreiben**: Dateien in `/data` werden nur angelegt, wenn sie fehlen
  (`if [ ! -f ... ]`). Dieses Muster beibehalten — Updates dürfen Login, Memory und
  persönliche Notizen nicht zerstören.
- **Zeilenenden**: Shell-Skripte und s6-`run`/`finish` müssen LF haben (siehe `.gitattributes`).
  Neue Addons mit s6-Services dort eintragen. Ausführbar machen im Dockerfile (`chmod a+x`).
  Kein UTF-8-BOM in YAML-Dateien.
- **Options-Namen**: nicht `log_level` verwenden — reserviert vom hassio-addons-Base-Image
  (siehe airconnect 1.0.1).
- **Neue Option** → in `options` *und* `schema` eintragen und in README/DOCS dokumentieren.
  Passwörter mit Schema-Typ `password`, nie im Log ausgeben.
- **Neues Addon** → eigener Ordner mit `config.yaml`, `build.yaml`, `Dockerfile`, `DOCS.md`,
  `CHANGELOG.md`, `rootfs/`; in der Tabelle oben in `README.md` und in der CI-Matrix ergänzen.
- **Base-Image** (`ghcr.io/hassio-addons/base`) in `build.yaml` *und* `ARG BUILD_FROM` im
  Dockerfile synchron halten.
- **Versionen pinnen**: Downloads und npm-Pakete über `ARG <NAME>_VERSION` im Dockerfile,
  nie `@latest` (claude-code: `CLAUDE_CODE_VERSION`, airconnect: `AIRCONNECT_VERSION`).

## Sicherheit (öffentliches Repo!)

- Keine Tokens, API-Keys, Passwörter, IPs/Hostnamen des eigenen Netzes, persönliche Daten.
- Keine privaten Skills oder MCP-Konfigurationen hier ablegen — die gehören in das private
  Config-Repo.
- **claude-code: Web-Terminal nie ins LAN.** ttyd läuft als root mit
  `claude --dangerously-skip-permissions`. Darum gilt:
  - kein `host_network: true` im claude-code-Addon,
  - kein `ports:`-Eintrag (auch nicht `7681/tcp: null` als „Vorschlag“),
  - ttyd nie mit `--interface 0.0.0.0` zusammen mit host_network,
  - Zugriff nur über HA-Ingress (`ingress: true`), zusätzlich Passwort (`terminal_password`).
  Wer das ändern will, braucht einen eigenen PR mit Begründung und Test auf HAOS.
- Rechte (`privileged`, `full_access`, `docker_api`, Geräte, `hassio_role`) nur mit Begründung
  erweitern; Stand und Zweck siehe `claude-code/RECHTE-1.11.0.md`.

## Prüfen vor dem Push

Die CI (`.github/workflows/lint.yaml`) läuft bei jedem Push und PR: shellcheck, hadolint,
yamllint, `frenck/action-addon-linter` je Addon und ein Test-Build (amd64, ohne Push) mit
`home-assistant/builder`. Lokal dasselbe:

```bash
python3 -m venv .venv && .venv/bin/pip install shellcheck-py hadolint-py yamllint
git ls-files '*.sh' '*/run' '*/finish' | xargs .venv/bin/shellcheck -x -s bash
for d in */Dockerfile; do .venv/bin/hadolint "$d"; done
.venv/bin/yamllint --strict .
npm install -g bats && bats cd-ripper/tests   # cd-ripper: Tests mit gemocktem abcde/bashio
```

Ein echter Test geht nur auf einer HAOS-Instanz (Addon neu bauen/aktualisieren). Aus einer
Cloud-Session heraus ist die HA-Instanz nicht erreichbar — Änderungen daher klein halten und
im Commit/PR beschreiben, was der Nutzer auf HA testen soll (Vorlage: `claude-code/TESTPLAN-*.md`).
Nichts als „auf HAOS getestet“ melden, was nicht dort getestet wurde.
