#!/bin/bash
# Minimaler bashio-Ersatz fuer Tests. Optionen kommen aus MOCK_OPT_<key>.
bashio::config() { local v="MOCK_OPT_$1"; printf '%s' "${!v}"; }
bashio::config.true() { local v="MOCK_OPT_$1"; [ "${!v}" = "true" ]; }
bashio::log.info() { echo "INFO: $*"; }
bashio::log.warning() { echo "WARN: $*"; }
bashio::log.error() { echo "ERROR: $*"; }
export -f bashio::config bashio::config.true bashio::log.info bashio::log.warning bashio::log.error
