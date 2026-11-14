#!/usr/bin/with-contenv bashio
# Rippt die CD in $1 mit abcde (nicht-interaktiv).
set -o pipefail

DEV="$1"
OUT=$(bashio::config 'output_dir')
FORMAT=$(bashio::config 'format')
CDDB_URL=$(bashio::config 'cddb_url')

mkdir -p "${OUT}"
WORK=$(mktemp -d /tmp/abcde.XXXXXX)

cat > /tmp/abcde.conf <<CONF
CDROM=${DEV}
OUTPUTDIR="${OUT}"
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
exit ${RC}
