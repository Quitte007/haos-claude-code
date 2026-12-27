# CD Ripper

CD einlegen - fertig. Das Add-on erkennt Audio-CDs im Laufwerk `/dev/sr0`,
rippt sie mit **cdparanoia** (fehlerkorrigierend) ueber **abcde**, holt
Kuenstler/Album/Titel per CDDB (Standard: gnudb.org), schreibt getaggte
Dateien nach `/media/musik/cds/<Kuenstler>/<Album>/` und wirft die CD aus.

Gerippt wird zuerst in einen Wartebereich (`inbox_dir`), ein Ordner pro CD
mit Disc-ID und Zeitstempel. Erkannte CDs wandern danach automatisch in die
Bibliothek. Unbekannte CDs (z.B. private Aufnahmen) bleiben dort liegen, bis
sie benannt sind - es wird nie etwas ueberschrieben.

Music Assistant: Unter Einstellungen > Music Assistant > Provider einen
"Filesystem (lokal)"-Provider mit Pfad `/media/musik/cds` anlegen.

## Optionen
| Option | Standard | Bedeutung |
|---|---|---|
| `output_dir` | `/media/musik/cds` | Bibliothek (muss unter /media liegen) |
| `inbox_dir` | `/media/musik/inbox` | Wartebereich, gleiche Platte wie die Bibliothek |
| `require_mount` | `/media/musik` | Dieser Pfad muss ein eingebundener Netzwerkspeicher sein, sonst wird nicht gerippt. Leer = keine Pruefung |
| `format` | `flac` | flac, mp3 (V0), ogg (q6) oder wav |
| `cddb_url` | gnudb | CDDB-Server fuer Metadaten |
| `paranoia` | `true` | Volle Fehlerkorrektur (langsamer, bei Kratzern wichtig) |
| `eject_when_done` | `true` | CD nach dem Rip auswerfen |
| `poll_seconds` | `10` | Wie oft auf eine neue CD geprueft wird |

## Hinweise
- Unbekannte CDs bleiben im Wartebereich unter `<Disc-ID>_<Zeit>/Unknown Artist/` - von Hand benennen oder z.B. mit MusicBrainz Picard taggen und in die Bibliothek verschieben.
- Ist der Netzwerkspeicher nicht eingebunden, lehnt das Add-on den Rip ab und laesst die CD im Laufwerk. Das Add-on prueft den Mount bei jeder erkannten CD erneut: Nach dem Einbinden die CD einfach neu einlegen (kein Neustart noetig).
- Eine Spur dauert mit Paranoia ca. 1-3 min, je nach Laufwerk und Zustand.
- Das Log zeigt Fortschritt und Fehler (Add-on > Protokoll).
