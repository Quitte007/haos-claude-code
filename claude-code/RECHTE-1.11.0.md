# Rechte des Add-ons claude-code – Stand 1.11.0

Mit 1.11.0 wurden **nur** die Netz-, Start- und Rollenrechte verändert (`host_network` und `ports`
weg, `hassio_role` admin → manager, `boot` manual → manual_only, `panel_admin` false → true).
Die Hardware- und Systemrechte bleiben unverändert. Sie wurden in v1.6 bis v1.10 bewusst eingeführt;
ein Entzug ändert Funktionen und gehört in einen eigenen PR, der auf HAOS getestet wird.

Quelle für „eingeführt in“: Git-Historie (`git log -- claude-code/config.yaml`).

- 2dfd6d7 v1.6.0 „Privileged mode + hardware access“
- 00bfc08 v1.7.0 „Full hardware access — SambaNAS-level privileges“
- c2385ae v1.8.0 „/dev/sg* SCSI generic devices for smartctl“
- 53a50a4 v1.10.0 „full supervisor visibility for diagnostics“ (Anlass: Ein CIFS-Mount war unbemerkt
  getrennt, weil das Add-on Mounts und Host-Logs nicht sehen konnte.)

Security-Rating laut HA-Doku (contributors.home-assistant.io/apps/reference/security-rating/):
`docker_api` oder `full_access` setzen das Rating fest auf **1**, egal was sonst gilt. Daran ändert
1.11.0 nichts. Das Rating bleibt 1, solange diese beiden Rechte bleiben.

## Übersicht

| Recht | eingeführt | Funktion | Folge beim Entzug | Empfehlung (Folge-PR) |
|---|---|---|---|---|
| `full_access: true` | v1.7.0 | Container sieht alle Host-Geräte (wie das SambaNAS-Add-on): Platten mounten, `fdisk`, `blkid`, `lsblk` über alle Geräte | Kein Zugriff auf Geräte außerhalb der `devices`-Liste; Mounten fremder Datenträger fällt weg | Prüfen, ob die `devices`-Liste plus `udev` genügt. Rating bleibt sonst 1. Hoher Gewinn, mittlerer Aufwand |
| `docker_api: true` | v1.10.0 | Mounts und Zustand anderer Add-on-Container per Docker-API ansehen (Diagnose) | Keine Container-Inspektion mehr; Diagnose von Mount-Problemen nur noch über journald und Supervisor-API | **Entfernen erwägen**: Docker-API = root auf dem Host. Ersatz: `/mounts`, `/addons/<slug>/info` der Supervisor-API. Höchste Priorität |
| `privileged: SYS_ADMIN` | v1.7.0 | `mount`/`umount`, Namespaces, Dateisystem-Operationen | Kein Mounten im Container (ntfs-3g, exfat, btrfs …) | Nur behalten, wenn Mounten aus dem Add-on wirklich gebraucht wird; sonst entfernen |
| `privileged: SYS_RAWIO` | v1.6.0 | Rohzugriff auf Blockgeräte, `hdparm`, `smartctl` (ATA pass-through) | SMART-Werte und `hdparm` fallen weg | Behalten, solange SMART-Diagnose gewünscht ist |
| `privileged: SYS_RESOURCE` | v1.7.0 | Ressourcen-Limits überschreiben (aus dem SambaNAS-Stack übernommen) | Unklar, vermutlich kein sichtbarer Effekt | Entfernen und testen |
| `privileged: SYS_MODULE` + `kernel_modules: true` | v1.7.0 | Kernel-Module laden (z.B. Dateisystem-Treiber) | `modprobe` im Add-on geht nicht mehr | Entfernen: Module laden ist Host-Sache; HAOS bringt die gängigen Treiber mit |
| `privileged: NET_ADMIN` | v1.6.0 | `ip`, Routing, Interfaces ändern | Mit 1.11.0 ohne host_network wirkt es ohnehin nur noch auf das Container-Netz | Entfernen. Nur mit host_network sinnvoll, das ist bewusst weg |
| `privileged: SYS_PTRACE` | v1.6.0 | `strace`/Debugger auf Prozesse | Kein Prozess-Debugging | Entfernen, falls nicht genutzt (es ist kein strace im Image) |
| `udev: true` | v1.7.0 | Geräte-Ereignisse/Hotplug, Gerätenamen | Neu angesteckte Platten tauchen ohne Neustart nicht auf | Behalten, falls Hardware-Diagnose bleibt |
| `host_dbus: true` | v1.7.0 | udisks2 und Host-Dienste über D-Bus | `udisksctl` geht nicht mehr | Prüfen, ob genutzt; sonst entfernen |
| `host_ipc: true` | v1.7.0 | Shared Memory des Hosts (SambaNAS-Stack) | Vermutlich keine | Entfernen und testen |
| `journald: true` | v1.10.0 | Host-Logs lesen (CIFS-, Mount-, USB-Fehler) | Diagnose von Host-Problemen fällt weg | Behalten (nur lesend, hoher Diagnosewert) |
| `devices` `/dev/sda…sdc`, `mmcblk0`, `nvme0` | v1.6.0 | `smartctl`, `fdisk`, `lsblk` auf diesen Platten | Kein Zugriff auf diese Platten | Behalten, solange SMART-Diagnose bleibt (bei `full_access` ohnehin redundant) |
| `devices` `/dev/sg0…sg3` | v1.8.0 | SCSI-generic für `smartctl` bei USB-/SATA-Brücken | SMART über USB-Gehäuse fällt weg | wie oben |
| `map: config:rw` | v1.0.0 | Kernfunktion: HA-Konfiguration bearbeiten (im Container `/config`) | Add-on nutzlos | Behalten |
| `map: backup:rw` | v1.0.0 | Backups lesen/anlegen | Keine Backup-Verwaltung aus dem Terminal | Auf `ro` prüfen (Backups legt die Supervisor-API an) |
| `map: all_addon_configs:rw` | v1.7.0 (ro), v1.10.0 (rw) | Konfiguration anderer Add-ons direkt bearbeiten | Nur noch lesend bzw. gar nicht | Auf `ro` zurück, Schreiben über die Supervisor-API (`/addons/<slug>/options`) |
| `map: addons:ro` | v1.7.0 | Lokale Add-on-Quellen lesen | – | Behalten (nur lesend) |
| `map: share, media (rw); ssl (ro)` | v1.0.0 | Datenaustausch, Medien | – | Behalten. `addon_config` ist ab 1.11.1 entfernt (kollidierte mit `config`; eigene Konfiguration bleibt über `/addon_configs` erreichbar) |
| `hassio_role` | admin seit v1.10.0, **manager ab 1.11.0** | Supervisor-API: Add-ons, Core, Backups, Host, OS | Mit manager entfallen nur Protection Mode, Datadisk-Wipe, Host-SSH-Keys und `/mounts` (siehe ANNAHMEN-1.11.0.md) | Bei Bedarf `/mounts` (Lesen) eigens begründen. Kein Weg zurück zu admin ohne Begründung |
| `homeassistant_api`, `hassio_api` | v1.0.0 | Core-REST-API und Supervisor-API über `http://supervisor` | Add-on kann HA nicht mehr steuern | Behalten |
| `host_network` | v1.7.0, **entfernt in 1.11.0** | Hatte nur den Nebeneffekt, Host-Interfaces mit `ip` zu sehen; öffnete Port 7681 im LAN | `ip addr` zeigt nur noch das Container-Netz | Nicht wieder einführen |

## Empfohlene Reihenfolge für einen Folge-PR „1.12.0 Rechte“

1. `docker_api` entfernen (größter Hebel: Docker-API = root auf dem Host), Ersatz über die Supervisor-API.
2. `NET_ADMIN`, `SYS_MODULE`/`kernel_modules`, `SYS_PTRACE`, `SYS_RESOURCE`, `host_ipc` entfernen
   (ohne host_network kaum Nutzen).
3. `all_addon_configs` und `backup` auf `ro`.
4. Prüfen, ob `full_access` durch die `devices`-Liste ersetzt werden kann. Erst ohne `full_access`
   und ohne `docker_api` steigt das Security-Rating über 1.
5. Eigenes AppArmor-Profil (Entwurf: siehe `apparmor.txt`, falls vorhanden) bringt +1.

Jeder Schritt einzeln auf HAOS testen: `smartctl -a /dev/sda`, `lsblk`, `findmnt`,
`journalctl -n 20`, Add-on-Neustart per Supervisor-API.

## Befunde des Add-on-Linters (CI), bewusst offen

`frenck/action-addon-linter` meldet für claude-code folgende Befunde:

- ~~**`full_access` zusammen mit `devices`**~~: behoben. Die `devices`-Liste war neben `full_access`
  überflüssig und ist entfernt. Für Schritt 4 oben (falls `full_access` entfällt) steht sie in
  `claude-code/config.yaml` von 1.10.0 (`git show f4842f1:claude-code/config.yaml`).
- ~~**Architekturen `armhf`/`armv7`**~~: behoben, entfernt (von Home Assistant seit 2025.12 nicht mehr unterstützt).
- ~~**`config` und `addon_config` gleichzeitig gemappt**~~: behoben in 1.11.1, `addon_config` entfernt.
- **Warnung `config` → `homeassistant_config`** (kein Fehler): bewusst offen. Der Umstieg verschiebt
  die HA-Konfiguration nach `/homeassistant`, und `/config` würde zum eigenen Add-on-Ordner.
  Bestehende `/data/CLAUDE.md` (wird nie überschrieben) und Nutzergewohnheiten nennen `/config`;
  Claude könnte dann in den falschen Ordner schreiben. Nur mit Migrationsplan und HAOS-Test.
- **Warnung `full_access`** (kein Fehler): siehe Schritt 4 oben.

Der CI-Job für claude-code blockiert ab 1.11.1 wieder (kein `continue-on-error`).
