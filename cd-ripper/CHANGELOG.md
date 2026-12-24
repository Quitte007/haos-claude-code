# Changelog – CD Ripper

## 1.0.2

- `boot: auto` aus config.yaml entfernt (ist der Standardwert, Add-on-Linter). Verhalten unverändert.
- `rip-disc.sh`: Verschieben ins Archiv als echtes `if`/`else` (shellcheck SC2015);
  schlägt das Verschieben fehl, steht das jetzt als Fehler im Log.
- Zeilenenden der Skripte über `.gitattributes` auf LF festgelegt.

## 1.0.1

- Rip auf Netzwerkspeicher, unbekannte CDs bleiben in einem Eingangsordner.

## 1.0.0

- Erste Version: Audio-CDs automatisch als FLAC nach /media rippen.
