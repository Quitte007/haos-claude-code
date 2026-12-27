ARG BUILD_FROM=ghcr.io/hassio-addons/base:16.3.2
FROM ${BUILD_FROM}

# abcde = Rip-Workflow (CDDB-Lookup, Tagging, Dateinamen)
# cdparanoia = fehlerkorrigierendes Auslesen, cd-discid = Disc-ID fuer CDDB
RUN apk add --no-cache \
    abcde \
    cdparanoia \
    cd-discid \
    flac \
    lame \
    vorbis-tools \
    curl \
    util-linux

COPY rootfs /

RUN chmod a+x /etc/services.d/cd-ripper/run \
    && chmod a+x /usr/local/bin/rip-disc.sh \
    && chmod a+r /usr/local/lib/cd-ripper/common.sh
