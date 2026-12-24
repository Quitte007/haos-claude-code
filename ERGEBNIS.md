# Ergebnis – claude-code 1.11.0 „Werkbank“ + CI

**Status: einspielfertig, nicht auf HAOS getestet.** Draft-PR, nicht gemergt.

- PR: https://github.com/Quitte007/haos-claude-code/pull/1 (Draft, gegen `main`)
- Branch: `claude/werkbank-1.11.0`, von `origin/main` (f4842f1). `origin/baustein5` gab es nicht,
  daher Neuaufbau zum Vergleich mit dem lokalen baustein5.
- CI-Lauf zum Stand c4ebaa8: https://github.com/Quitte007/haos-claude-code/actions/runs/51688688107 (success)

## Akzeptanzkriterien

| Kriterium | Stand | Begründung |
|---|---|---|
| Draft-PR offen | erfüllt | PR #1, Draft, gegen main |
| kein `host_network` in 1.11.0 | erfüllt | aus `claude-code/config.yaml` entfernt |
| kein `ports`-Eintrag | erfüllt | Block `7681/tcp` entfernt |
| kein `--interface 0.0.0.0` | erfüllt | ttyd lauscht nur auf dem Unix-Socket `/var/run/ttyd.sock`. nginx auf 7681 lässt nur 172.30.32.2 (Supervisor-Ingress) durch |
| Passwortlogik | erfüllt | `terminal_password` (Typ `password?`): leer → `bashio::exit.nok`, Add-on hält an; unter 8 Zeichen → Abbruch; gesetzt → `ttyd --credential`. Basic Auth hinter Ingress ist unbelegt, deshalb gibt es den Notausgang `allow_ingress_only_without_password` (Standard false), begründet in `claude-code/ANNAHMEN-1.11.0.md` |
| Claude gepinnt | erfüllt | `ARG CLAUDE_CODE_VERSION=2.1.352` (npm-Tag `stable`), Begründung in ANNAHMEN |
| Lint lokal grün | erfüllt | shellcheck, hadolint, yamllint `--strict` und bats (8/8) ohne Befund |
| CI-Datei | erfüllt | `.github/workflows/lint.yaml`, Push mit dem vorhandenen Token ging durch |
| CHANGELOG, DOCS, RECHTE, TESTPLAN | erfüllt | `claude-code/CHANGELOG.md`, `DOCS.md` (Sicherheitsabschnitt oben), `RECHTE-1.11.0.md`, `TESTPLAN-1.11.0.md`, dazu `ANNAHMEN-1.11.0.md` |
| Build-Ergebnis dokumentiert | erfüllt | lokal und in der CI, siehe unten |
| CI-Status dokumentiert | erfüllt | siehe unten |
| nichts als „auf HAOS getestet“ gemeldet | erfüllt | alle Tests liefen lokal (Docker) bzw. in der CI |
| `hassio_role: manager`, `boot: manual_only` | erfüllt, mit Annahmen | `/mounts` braucht admin und entfällt. Ab welcher Supervisor-Version `manual_only` gilt, ist unklar (ANNAHMEN) |
| Hardware-Rechte nicht entfernt | erfüllt | unverändert, Bestandsaufnahme in RECHTE-1.11.0.md |
| Lint-Fixes, Versionen airconnect/cd-ripper | erfüllt | jeweils 1.0.2 mit CHANGELOG, `.gitattributes` um cd-ripper ergänzt, BOM entfernt |
| README, CLAUDE.md | erfüllt | Warnung zu ≤ 1.10.0, cd-ripper in der Tabelle, Modelle, Rechte. CLAUDE.md auf Basis von 822584c neu geschrieben (kein Merge, Branch unverändert) |
| ZUSATZLISTE a–d | erfüllt | cd-ripper robuster + bats-Tests, `renovate.json`, `SECURITY.md`, `claude-code/apparmor.txt.ENTWURF` (absichtlich inaktiv) |

## Build und CI

**Lokal** (Docker in der Cloud-Umgebung, amd64, `BUILD_FROM` aus build.yaml):

- **Alle drei Add-ons bauen erfolgreich.** Die Proxy-CA der Sandbox wurde nur in eine Kopie
  des Build-Kontexts eingefügt, das Repo selbst ist unverändert.
- **Ohne CA:** Der Image-Pull klappt. `apk` im Build scheitert an
  `certificate verify failed` (TLS-Proxy der Sandbox), also nicht am Dockerfile.
- **Image claude-code:** `claude --version` = `2.1.352 (Claude Code)`, ttyd 1.7.7, nginx 1.26.3,
  `nginx -t` ok.
- **Test in einem nachgebauten hassio-Netz 172.30.32.0/23** mit falschem Supervisor
  (liefert nur die Optionen), echtes `/init`:

| Fall | von 172.30.32.2 (Ingress) | von 172.30.32.50 (anderes Add-on) |
|---|---|---|
| Passwort gesetzt, ohne/mit falschem Passwort | 401 | 403 |
| Passwort gesetzt, richtiges Passwort (auch mit Leerzeichen, `:`, `$`, `"`) | 200, WebSocket 101 | 403 |
| Notausgang aktiv | 200 + 3 Warnungen im Log | 403 |
| Passwort leer oder kürzer als 8 Zeichen | FATAL-Meldung, Add-on hält an | – |

Das Passwort taucht nicht im Log auf.

**CI** (GitHub Actions, Stand c4ebaa8):

- Grün: shellcheck, hadolint, yamllint, bats (cd-ripper), addon-linter (airconnect, cd-ripper)
  und build-test für alle drei Add-ons (home-assistant/builder 2026.02.1, `--test`, amd64,
  ohne Push). Gesamtergebnis: success.
- addon-linter (claude-code) ist rot, aber nicht blockierend (`continue-on-error`). Gemeldet
  werden `full_access` zusammen mit `devices` und `config` zusammen mit `addon_config`. Beides
  wurde bewusst nicht in 1.11.0 geändert (Rechte/Pfade nur mit HAOS-Test), siehe RECHTE-1.11.0.md.

## Hendrik muss tun

| Frage (j/n) | Minuten |
|---|---|
| Testplan `claude-code/TESTPLAN-1.11.0.md` am echten HAOS durchgehen (vorher Branch mergen oder Store auf den Branch zeigen lassen)? | 10 |
| Danach PR #1 reviewen, „Ready for review“ setzen und mergen? | 15 |
| Erscheint der Passwort-Dialog im Ingress-iframe (TESTPLAN 6)? Wenn nein: Notausgang nutzen und im PR melden? | 2 |
| Steht `claude_model` noch auf `claude-sonnet-4-6`? Feld leeren (sonst ein Modell, das nicht mehr im Abo ist)? | 1 |
| GitHub → Settings → Security → „Private vulnerability reporting“ einschalten (SECURITY.md verweist darauf)? | 2 |
| Lokalen Branch baustein5 mit diesem PR vergleichen und einen der beiden verwerfen? | 10 |
| Folge-PR „1.12.0 Rechte“ beauftragen (zuerst `docker_api` weg, siehe RECHTE-1.11.0.md)? | 1 |
| Claude Code auf ≥ 2.1.354 heben, sobald der npm-Tag `stable` dort steht (für Opus/Sonnet 5.6)? | 5 |
| Renovate-App fürs Repo installieren (`renovate.json` liegt bereit)? | 5 |
| Alten Branch `claude/code-git-workflow-setup-a0b8id` schließen (Inhalt ist in CLAUDE.md übernommen)? | 1 |

## Offene Risiken

- **Basic Auth hinter Ingress ist nicht auf HAOS bestätigt.** Laut Code wird der
  `Authorization`-Header nicht gefiltert, ob der Browser den Dialog im iframe zeigt, ist offen.
  Fallback ist der Notausgang (dann schützt nur der HA-Login).
- **LAN-Abschottung ohne host_network/ports** ist abgeleitet (Doku + Security-Rating), nicht auf
  HAOS gemessen. Deshalb der curl-Test vom Handy im TESTPLAN.
- **Admin-only (`panel_admin`)** wird laut Supervisor-Code serverseitig durchgesetzt, ungetestet.
  Alles, was eine Ingress-Sitzung öffnen kann, kommt an der IP-Sperre vorbei.
- **`hassio_role: manager`**: `/mounts` der Supervisor-API geht nicht mehr (war Anlass für admin in
  1.10.0). Ersatz ist `findmnt`/journald im Container.
- **`boot: manual_only`**: Die nötige Mindestversion des Supervisors ist unbekannt. Ein sehr alter
  Supervisor würde die config.yaml ablehnen, dann auf `manual` zurück.
- **Rating bleibt 1**, solange `full_access`/`docker_api` gesetzt sind. Die Docker-API heißt
  root auf dem Host. Das ist eine bewusst offene Folgeaufgabe.
- Das Terminal-Passwort ist im Container über `/proc/<pid>/cmdline` sichtbar (ttyd-Design),
  auch für Claude selbst. DOCS rät, es nirgends sonst zu verwenden.
- **CI:** Der Legacy-`home-assistant/builder` ist deprecated (gepinnt auf 2026.02.1),
  Migration auf `builder/actions/build-image` steht aus. `armhf`/`armv7` erzeugen
  Linter-Warnungen (von HA nicht mehr unterstützt).
- Neue Laufzeitabhängigkeit: nginx im claude-code-Image.
