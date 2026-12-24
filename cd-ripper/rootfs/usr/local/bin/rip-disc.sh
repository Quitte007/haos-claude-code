#!/usr/bin/with-contenv bashio
# Rippt die CD in $1 mit abcde (nicht-interaktiv) in einen Wartebereich.
# Erkannte CDs wandern danach in die Bibliothek, unbekannte bleiben im
# Wartebereich unter ihrer Disc-ID liegen (nie ueberschreiben).
set -o pipefail

DEV="$1"
DISC_ID="$2"
OUT=$(bashio::config 'output_dir')
INBOX=$(bashio::config 'inbox_dir')
FORMAT=$(bashio::config 'format')
CDDB_URL=$(bashio::config 'cddb_url')

STAGE="${INBOX}/${DISC_ID}_$(date +%Y%m%d-%H%M%S)"
mkdir -p "${OUT}" "${STAGE}" || exit 1
WORK=$(mktemp -d /tmp/abcde.XXXXXX)

cat > /tmp/abcde.conf <<CONF
CDROM=${DEV}
OUTPUTDIR="${STAGE}"
WAVOUTPUTDIR="${WORK}"
OUTPUTTYPE=${FORMAT}
CDDBMETHOD=cddb
CDDBURL="${CDDB_URL}"
HELLOINFO="abcde@homeassistant"
CDDBPROTO=6
HTTPGET=curl
HTTPGETOPTS="-f -s -L"
FLACOPTS="-8 --verify"
LAMEOPTS="-V 0"
OGGENCOPTS="-q 6"
ACTIONS=cddb,read,encode,tag,move,clean
INTERACTIVE=n
PADTRACKS=y
MAXPROCS=2
# Kuenstler/Album - 01 - Titel.flac ; Sampler unter "Various Artists"
OUTPUTFORMAT='\${ARTISTFILE}/\${ALBUMFILE}/\${TRACKNUM} - \${TRACKFILE}'
VAOUTPUTFORMAT='Various Artists/\${ALBUMFILE}/\${TRACKNUM} - \${ARTISTFILE} - \${TRACKFILE}'
mungefilename () { echo "\$@" | sed -e 's/^\.*//' -e 's/[\/:*?"<>|]/_/g' ; }
CONF

if bashio::config.true 'paranoia'; then
    echo 'CDPARANOIAOPTS="--never-skip=40"' >> /tmp/abcde.conf
else
    echo 'CDPARANOIAOPTS="-Z"' >> /tmp/abcde.conf
fi
if bashio::config.true 'eject_when_done'; then
    echo 'EJECTCD=y' >> /tmp/abcde.conf
fi

# -N = nicht-interaktiv, erster CDDB-Treffer gewinnt
abcde -N -c /tmp/abcde.conf
RC=$?
rm -rf "${WORK}"
if [ ${RC} -ne 0 ]; then
    bashio::log.error "abcde endete mit Fehler ${RC} - Teilergebnis bleibt in ${STAGE}"
    exit ${RC}
fi

if [ -d "${STAGE}/Unknown Artist" ]; then
    bashio::log.warning "CD ${DISC_ID} ist in keiner Datenbank - wartet auf Benennung in ${STAGE}"
    exit 0
fi

# Erkannte CD: jedes <Kuenstler>/<Album> in die Bibliothek verschieben
MOVED=0
KEPT=0
for ALBUM in "${STAGE}"/*/*/; do
    [ -d "${ALBUM}" ] || continue
    ARTIST=$(basename "$(dirname "${ALBUM}")")
    NAME=$(basename "${ALBUM}")
    if [ -e "${OUT}/${ARTIST}/${NAME}" ]; then
        bashio::log.warning "${ARTIST}/${NAME} gibt es schon in der Bibliothek - neue Kopie bleibt in ${STAGE}"
        KEPT=1
        continue
    fi
    if ! { mkdir -p "${OUT}/${ARTIST}" && mv "${ALBUM%/}" "${OUT}/${ARTIST}/"; }; then
        bashio::log.error "${ARTIST}/${NAME} konnte nicht verschoben werden - bleibt in ${STAGE}"
        KEPT=1
        continue
    fi
    bashio::log.info "In die Bibliothek: ${ARTIST}/${NAME}"
    MOVED=1
done
if [ ${KEPT} -eq 0 ] && [ ${MOVED} -eq 1 ]; then
    find "${STAGE}" -depth -type d -empty -delete
fi
exit 0
