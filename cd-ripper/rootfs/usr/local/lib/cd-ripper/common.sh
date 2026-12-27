#!/bin/bash
# Gemeinsame Hilfsfunktionen fuer cd-ripper (wird per "." eingebunden).

# valid_media_dir PFAD -> 0, wenn PFAD absolut unter /media/ liegt und kein ".." enthaelt
valid_media_dir() {
    local dir="$1"
    local root="${CD_RIPPER_MEDIA_ROOT:-/media}"
    case "${dir}" in
        "${root}"/?*) ;;
        *) return 1 ;;
    esac
    case "/${dir}/" in
        */../*|*/./*) return 1 ;;
    esac
    return 0
}
