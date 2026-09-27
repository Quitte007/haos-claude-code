# CLAUDE.md — haos-claude-code

Öffentliches Home-Assistant-Addon-Repository (HAOS / Supervised) von Quitte007.
HA-Nutzer fügen `https://github.com/Quitte007/haos-claude-code` im Addon-Store hinzu.

> Diese Datei ist für die Entwicklung **an diesem Repo**. Sie landet nicht im Addon-Image
> (Build-Kontext ist der jeweilige Addon-Ordner). Die Anleitung, die Claude *im* Addon
> auf dem HA-System bekommt, ist `claude-code/rootfs/opt/claude-ha-template.md`.

## Aufbau

```
repository.yaml          Metadaten des Addon-Repos (Name, Maintainer)
README.md                Übersicht + ausführliche Doku zum Claude-Code-Addon
claude-code/             Addon "Claude Code CLI" (slug: claude_code)
  config.yaml            Addon-Manifest: version, options/schema, Rechte, Mounts
  build.yaml             Base-Images pro Architektur
  Dockerfile             Alpine (hassio-addons/base), Node, ttyd, tmux, claude-code
  DOCS.md                Doku-Tab im HA-Addon-Store
  rootfs/                Wird 1:1 ins Image kopiert (COPY rootfs /)
    etc/services.d/ttyd/ s6-Service (run/finish) für das Web-Terminal
    usr/local/bin/claude-ha-wrapper.sh   Setup + tmux-Session-Picker + Start von Claude
    opt/claude-ha-template.md            -> /data/CLAUDE.md beim ersten Start
    opt/tmux.conf                        -> /data/.tmux.conf beim ersten Start
airconnect/              Addon "AirConnect" (slug: airconnect), gleiches Schema
```

Sprache: Doku, Kommentare und Commit-Messages überwiegend **Deutsch** (DOCS.md vom
claude-code-Addon ist Englisch). Stil der jeweiligen Datei beibehalten.

## Regeln für Änderungen

- **Versionsbump ist Pflicht**: HA erkennt Updates nur über `version` in `config.yaml`.
  Jede Änderung an einem Addon → Version dort erhöhen (SemVer: Fix = Patch, Feature = Minor).
- **Commit-Messages** im bestehenden Format:
  - claude-code: `v1.11.0: <kurze Beschreibung>`
  - andere Addons: `airconnect 1.0.2: <kurze Beschreibung>`
- **Nutzerdaten nie überschreiben**: Dateien in `/data` werden nur angelegt, wenn sie fehlen
  (`if [ ! -f ... ]`). Dieses Muster beibehalten — Updates dürfen Login, Memory und
  persönliche Notizen nicht zerstören.
- **Zeilenenden**: Shell-Skripte und s6-`run`/`finish` müssen LF haben (siehe `.gitattributes`).
  Neue Addons mit s6-Services dort eintragen. Ausführbar machen im Dockerfile (`chmod a+x`).
- **Options-Namen**: nicht `log_level` verwenden — reserviert vom hassio-addons-Base-Image
  (siehe airconnect 1.0.1).
- **Neue Option** → in `options` *und* `schema` eintragen und in README/DOCS dokumentieren.
- **Neues Addon** → eigener Ordner mit `config.yaml`, `build.yaml`, `Dockerfile`, `DOCS.md`,
  `rootfs/`; in der Tabelle oben in `README.md` ergänzen.
- **Base-Image** (`ghcr.io/hassio-addons/base`) in `build.yaml` *und* `ARG BUILD_FROM` im
  Dockerfile synchron halten.

## Sicherheit (öffentliches Repo!)

- Keine Tokens, API-Keys, Passwörter, IPs/Hostnamen des eigenen Netzes, persönliche Daten.
- Keine privaten Skills oder MCP-Konfigurationen hier ablegen — die gehören in das private
  Config-Repo.

## Prüfen vor dem Push

Es gibt keine Tests/CI. Mindestens:

```bash
# YAML parsebar?
python3 -c "import yaml,sys; [yaml.safe_load(open(f)) for f in sys.argv[1:]]" \
  repository.yaml */config.yaml */build.yaml
# Shell-Syntax
bash -n claude-code/rootfs/usr/local/bin/claude-ha-wrapper.sh
for f in */rootfs/etc/services.d/*/run */rootfs/etc/services.d/*/finish; do bash -n "$f"; done
```

Ein echter Test geht nur auf einer HAOS-Instanz (Addon neu bauen/aktualisieren). Aus einer
Cloud-Session heraus ist die HA-Instanz nicht erreichbar — Änderungen daher klein halten und
im Commit/PR beschreiben, was der Nutzer auf HA testen soll.
