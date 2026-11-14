# CD Ripper

CD einlegen - fertig. Das Add-on erkennt Audio-CDs im Laufwerk `/dev/sr0`,
rippt sie mit **cdparanoia** (fehlerkorrigierend) ueber **abcde**, holt
Kuenstler/Album/Titel per CDDB (Standard: gnudb.org), schreibt getaggte
Dateien nach `/media/cds/<Kuenstler>/<Album>/` und wirft die CD aus.

Music Assistant: Unter Einstellungen > Music Assistant > Provider einen
"Filesystem (lokal)"-Provider mit Pfad `/media/cds` anlegen.

## Optionen
| Option | Standard | Bedeutung |
|---|---|---|
| `output_dir` | `/media/cds` | Zielordner (muss unter /media liegen) |
| `format` | `flac` | flac, mp3 (V0), ogg (q6) oder wav |
| `cddb_url` | gnudb | CDDB-Server fuer Metadaten |
| `paranoia` | `true` | Volle Fehlerkorrektur (langsamer, bei Kratzern wichtig) |
| `eject_when_done` | `true` | CD nach dem Rip auswerfen |
| `poll_seconds` | `10` | Wie oft auf eine neue CD geprueft wird |

## Hinweise
- Unbekannte CDs landen unter "Unknown Artist" - nachtaggen z.B. mit MusicBrainz Picard.
- Eine Spur dauert mit Paranoia ca. 1-3 min, je nach Laufwerk und Zustand.
- Das Log zeigt Fortschritt und Fehler (Add-on > Protokoll).
