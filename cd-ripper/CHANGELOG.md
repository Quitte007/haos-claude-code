# Changelog – CD Ripper

## 1.0.2

- Robuster: Rip-Konfiguration per `mktemp` statt festem `/tmp/abcde.conf`, Aufräumen per `trap`.
- `output_dir`/`inbox_dir` müssen unterhalb von `/media/` liegen (ohne `..`). Sonst wird
  der Rip abgelehnt, mit klarer Meldung im Log.
- Lock (`flock`) gegen zwei gleichzeitige Rips.
- Standard-`cddb_url` jetzt per HTTPS. Gespeicherte Optionen bleiben unverändert, wer will,
  stellt auf `https://gnudb.gnudb.org/~cddb/cddb.cgi` um.
- DOCS korrigiert: Der Mount wird bei jeder erkannten CD neu geprüft, ein Neustart ist nicht nötig.
- bats-Tests mit gemocktem abcde/bashio (`cd-ripper/tests`), laufen in der CI.
- `boot: auto` aus config.yaml entfernt (ist der Standardwert, Add-on-Linter). Verhalten unverändert.
- `rip-disc.sh`: Verschieben ins Archiv als echtes `if`/`else` (shellcheck SC2015);
  schlägt das Verschieben fehl, steht das jetzt als Fehler im Log.
- Zeilenenden der Skripte über `.gitattributes` auf LF festgelegt.

## 1.0.1

- Rip auf Netzwerkspeicher, unbekannte CDs bleiben in einem Eingangsordner.

## 1.0.0

- Erste Version: Audio-CDs automatisch als FLAC nach /media rippen.
