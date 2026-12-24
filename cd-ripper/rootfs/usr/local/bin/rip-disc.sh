#!/usr/bin/with-contenv bashio
# Rippt die CD in $1 mit abcde (nicht-interaktiv) in einen Wartebereich.
# Erkannte CDs wandern danach in die Bibliothek, unbekannte bleiben im
# Wartebereich unter ihrer Disc-ID liegen (nie ueberschreiben).
set -o pipefail

# shellcheck source=cd-ripper/rootfs/usr/local/lib/cd-ripper/common.sh
. "${CD_RIPPER_LIB:-/usr/local/lib/cd-ripper}/common.sh"

DEV="$1"
DISC_ID="$2"
OUT=$(bashio::config 'output_dir')
INBOX=$(bashio::config 'inbox_dir')
FORMAT=$(bashio::config 'format')
CDDB_URL=$(bashio::config 'cddb_url')

# Nur ein Rip gleichzeitig (Schutz gegen Doppelstart)
LOCK="${CD_RIPPER_LOCK:-/tmp/cd-ripper.lock}"
exec 9>"${LOCK}"
if ! flock -n 9; then
    bashio::log.warning "Es laeuft bereits ein Rip - Abbruch"
    exit 75
fi

# Ziele nur unterhalb von /media/ (Schutz vor Schreiben auf die Systempartition)
for DIR in "${OUT}" "${INBOX}"; do
    if ! valid_media_dir "${DIR}"; then
        bashio::log.error "Ziel ${DIR} liegt nicht unterhalb von /media/ - Rip abgelehnt"
        exit 1
    fi
done

STAGE="${INBOX}/${DISC_ID}_$(date +%Y%m%d-%H%M%S)"
mkdir -p "${OUT}" "${STAGE}" || exit 1
WORK=$(mktemp -d /tmp/abcde.XXXXXX)
CONF_FILE=$(mktemp /tmp/abcde-conf.XXXXXX)
# shellcheck disable=SC2329  # wird ueber trap aufgerufen
cleanup() {
    rm -rf "${WORK}" "${CONF_FILE}"
}
trap cleanup EXIT

cat > "${CONF_FILE}" <<CONF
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
    echo 'CDPARANOIAOPTS="--never-skip=40"' >> "${CONF_FILE}"
else
    echo 'CDPARANOIAOPTS="-Z"' >> "${CONF_FILE}"
fi
if bashio::config.true 'eject_when_done'; then
    echo 'EJECTCD=y' >> "${CONF_FILE}"
fi

# -N = nicht-interaktiv, erster CDDB-Treffer gewinnt
abcde -N -c "${CONF_FILE}"
RC=$?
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
