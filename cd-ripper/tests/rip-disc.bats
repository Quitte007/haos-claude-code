#!/usr/bin/env bats
# Tests fuer cd-ripper/rootfs/usr/local/bin/rip-disc.sh mit gemocktem
# abcde und bashio. Aufruf aus dem Repo-Wurzelverzeichnis: bats cd-ripper/tests

setup() {
    REPO="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
    SCRIPT="${REPO}/cd-ripper/rootfs/usr/local/bin/rip-disc.sh"
    export CD_RIPPER_LIB="${REPO}/cd-ripper/rootfs/usr/local/lib/cd-ripper"
    export CD_RIPPER_MEDIA_ROOT="${BATS_TEST_TMPDIR}/media"
    export CD_RIPPER_LOCK="${BATS_TEST_TMPDIR}/lock"
    export MOCK_STATE="${BATS_TEST_TMPDIR}/state"
    mkdir -p "${MOCK_STATE}" "${CD_RIPPER_MEDIA_ROOT}"
    export PATH="${REPO}/cd-ripper/tests/mocks:${PATH}"
    # shellcheck source=cd-ripper/tests/mocks/bashio.sh
    . "${REPO}/cd-ripper/tests/mocks/bashio.sh"
    export MOCK_OPT_output_dir="${CD_RIPPER_MEDIA_ROOT}/musik/cds"
    export MOCK_OPT_inbox_dir="${CD_RIPPER_MEDIA_ROOT}/musik/inbox"
    export MOCK_OPT_format=flac
    export MOCK_OPT_cddb_url="https://gnudb.gnudb.org/~cddb/cddb.cgi"
    export MOCK_OPT_paranoia=true
    export MOCK_OPT_eject_when_done=false
}

@test "valid_media_dir: erlaubt nur Pfade unterhalb von /media/" {
    unset CD_RIPPER_MEDIA_ROOT
    . "${CD_RIPPER_LIB}/common.sh"
    valid_media_dir /media/musik/cds
    ! valid_media_dir /media
    ! valid_media_dir /media/
    ! valid_media_dir /data/musik
    ! valid_media_dir /media/../etc
    ! valid_media_dir /media/musik/./x
    ! valid_media_dir relativ/media
}

@test "erkannte CD wandert in die Bibliothek, Wartebereich wird geleert" {
    MOCK_ABCDE_MODE=known run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 0 ]
    [ -f "${MOCK_OPT_output_dir}/Artist/Album/01 - Song.flac" ]
    [ -z "$(ls -A "${MOCK_OPT_inbox_dir}")" ]
}

@test "unbekannte CD bleibt im Eingangsordner" {
    MOCK_ABCDE_MODE=unknown run bash "${SCRIPT}" /dev/sr0 def456
    [ "${status}" -eq 0 ]
    ls "${MOCK_OPT_inbox_dir}"/def456_*/"Unknown Artist"
    [[ "${output}" == *"in keiner Datenbank"* ]]
}

@test "Konfig-Datei und WAV-Verzeichnis werden per trap aufgeraeumt (kein festes /tmp/abcde.conf)" {
    MOCK_ABCDE_MODE=known run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 0 ]
    conf="$(cat "${MOCK_STATE}/abcde_conf_path")"
    [ "${conf}" != "/tmp/abcde.conf" ]
    [ ! -e "${conf}" ]
    [ ! -e "$(cat "${MOCK_STATE}/wavdir")" ]
    grep -q 'CDDBURL="https://' "${MOCK_STATE}/abcde_conf_copy"
}

@test "abcde-Fehler: Exit-Code wird durchgereicht, Temp-Dateien weg" {
    MOCK_ABCDE_MODE=fail run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 3 ]
    [ ! -e "$(cat "${MOCK_STATE}/abcde_conf_path")" ]
}

@test "Ziel ausserhalb von /media/ wird abgelehnt, abcde laeuft nicht" {
    export MOCK_OPT_output_dir="/tmp/nicht-media"
    run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 1 ]
    [ ! -e "${MOCK_STATE}/abcde_conf_path" ]
}

@test "zweiter gleichzeitiger Rip wird per Lock abgelehnt" {
    exec 8>"${CD_RIPPER_LOCK}"
    flock -n 8
    run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 75 ]
    [ ! -e "${MOCK_STATE}/abcde_conf_path" ]
}

@test "vorhandenes Album wird nicht ueberschrieben, neue Kopie bleibt im Wartebereich" {
    mkdir -p "${MOCK_OPT_output_dir}/Artist/Album"
    MOCK_ABCDE_MODE=known run bash "${SCRIPT}" /dev/sr0 abc123
    [ "${status}" -eq 0 ]
    ls "${MOCK_OPT_inbox_dir}"/abc123_*/Artist/Album/"01 - Song.flac"
}
