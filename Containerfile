# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="OpenLDAP" \
        org.opencontainers.image.description="Directory Server" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/openldap" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-openldap/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-openldap.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

ARG OPENLDAP_VERSION="2.6.16" \
    OPENLDAP_REPO_URL="https://github.com/openldap/openldap" \
    CRACKLIB_VERSION="2.10.3" \
    CRACKLIB_REPO_URL="https://github.com/cracklib/cracklib" \
    LDAP_TOOLS_VERSION="develop" \
    LDAP_TOOLS_REPO_URL="https://github.com/nfrastack/ldap-tools" \
    GOLANG_VERSION=1.27.5 \
    GIT_SHA

COPY CHANGELOG.md LICENSE README.md build-rules /usr/src/container/

EXPOSE 389 636

ENV \
    IMAGE_NAME="nfrastack/openldap" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-openldap/"

RUN echo "" && \
    set -a && \
    eval "$(nfx info)" && \
    BUILD_ENV=" \
                container/CONTAINER_ENABLE_SCHEDULING=TRUE \
                container/CONTAINER_ENABLE_LOGROTATE=TRUE \
            " \
            && \
    nfx build log image && \
    OPENLDAP_BUILD_DEPS_ALPINE=" \
                                    alpine-sdk \
                                    curl \
                                    wget \
                                    autoconf \
                                    automake \
                                    build-base \
                                    bzip2-dev \
                                    cracklib-dev \
                                    cyrus-sasl-dev \
                                    db-dev \
                                    git \
                                    groff \
                                    heimdal-dev \
                                    libarchive-dev \
                                    libevent-dev \
                                    libsodium-dev \
                                    libtool \
                                    m4 \
                                    mosquitto-dev \
                                    openssl-dev \
                                    unixodbc-dev \
                                    util-linux-dev \
                                    xz-dev \
                               " \
                               && \
    OPENLDAP_RUN_DEPS_ALPINE=" \
                                bzip2 \
                                ca-certificates \
                                cyrus-sasl \
                                coreutils \
                                cracklib \
                                iptables \
                                libevent \
                                libltdl \
                                libuuid \
                                libintl \
                                libsasl \
                                libsodium \
                                libuuid \
                                openssl \
                                perl \
                                pigz \
                                pixz \
                                sed \
                                tar \
                                unixodbc \
                                xz \
                                zstd \
                             " \
                             && \
    \


    nfx user add --uid 389 --gid 389 --group ldap --home /var/lib/openldap --shell /sbin/nologin ldap && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        OPENLDAP_BUILD_DEPS \
                        OPENLDAP_RUN_DEPS \
                        && \
    \
    mkdir -p /usr/src/pbzip2 && \
    curl -ssL https://deb.debian.org/debian/pool/main/p/pbzip2/pbzip2_1.1.13.orig.tar.gz | tar xfz - --strip=1 -C /usr/src/pbzip2 && \
    cd /usr/src/pbzip2 && \
    make -j$(( $nproc -1 )) && \
    make install && \
    nfx build log add "PBZip2" "1.1.13" "launchpad.net/pbzip2" && \
    \
    #mkdir -p /usr/src/openldap/ && \
    if [[ "${OPENLDAP_VERSION}" =~ ^[0-9]\.[0-9]\.[0-9]+$ ]] ; then ol_version="OPENLDAP_REL_ENG_${OPENLDAP_VERSION//./_}" ; else ol_version="${OPENLDAP_VERSION}" ; fi && \
    nfx build repo clone "${OPENLDAP_REPO_URL}" "${ol_version}" /usr/src/openldap && \
    cd /usr/src/openldap && \
    git clone --depth 1  git://git.alpinelinux.org/aports.git /usr/src/openldap/alpine && \
    # TODO: ppolicy-check-password upstream 404 - mkdir -p contrib/slapd-modules/ppolicy-check-password && \
    # mkdir -p contrib/slapd-modules/ppolicy-check-password && \
    # TODO: ppolicy-check-password upstream 404 - git clone https://github.com/cedric-dufour/ppolicy-check-password /usr/src/openldap/contrib/slapd-modules/ppolicy-check-password && \
    # git clone https://github.com/cedric-dufour/ppolicy-check-password /usr/src/openldap/contrib/slapd-modules/ppolicy-check-password && \
    rm -rf /usr/src/openldap/contrib/slapd-modules/ppm && \
    git clone https://github.com/ltb-project/ppm /usr/src/openldap/contrib/slapd-modules/ppm && \
    cd /usr/src/openldap/alpine && \
    git filter-branch --prune-empty --subdirectory-filter main/openldap HEAD && \
    \
    cd /usr/src/openldap/ && \
    rm -rf ./alpine/tests-make-add-missing-dependency.patch && \
    for patch in ./alpine/*.patch; do echo "** Applying $patch"; patch -p1 --forward < $patch || echo "WARN: $patch did not apply cleanly (review if production code)"; done && \
    cd /usr/src/openldap/ && \
    sed -i '/^STRIP/s,-s,,g' build/top.mk && \
    \
    AUTOMAKE=/bin/true autoreconf -fi && \
    ./configure \
                --build=$CBUILD \
                --host=$CHOST \
                --prefix=/usr \
                --libexecdir=/usr/lib \
                --sysconfdir=/etc \
                --mandir=/usr/share/man \
                --localstatedir=/run/openldap \
                --enable-argon2 \
                --enable-asyncmeta=mod \
                --enable-auditlog=mod \
                --enable-balancer=yes \
                --enable-constraint=mod \
                --enable-crypt \
                --enable-deref=mod \
                --enable-dnssrv=mod \
                --enable-dyngroup=mod \
                --enable-dynlist=mod \
                --enable-dynamic \
                --enable-ldap=mod \
                --enable-lload=mod \
                --enable-mdb=mod \
                --enable-meta=mod \
                --enable-modules \
                --enable-monitor=yes \
                --enable-nestgroup=mod \
                --enable-null=mod \
                --enable-overlays=mod \
                --enable-proxycache=mod \
                --enable-passwd=mod \
                --enable-relay=mod \
                --enable-spasswd \
                --enable-slapd \
                --enable-sock=mod \
                --enable-sql=mod \
                --enable-syslog \
                --enable-valsort=mod \
                --with-cyrus-sasl \
                --with-systemd=no \
                --with-tls=openssl \
                && \
    make \
            -j $(( $(nproc) > 1 ? $(nproc) - 1 : 1 )) \
            DESTDIR="" \
            install \
            && \
    \
    nfx build log add "OpenLDAP" "${OPENLDAP_VERSION}" "openldap.org" && \
    cd /usr/src/openldap/ && \
    for module in autogroup lastbind mqtt passwd/pbkdf2 passwd/sha2 smbk5pwd; do \
        make \
                -j $(( $(nproc) > 1 ? $(nproc) - 1 : 1 )) \
                DESTDIR="" \
                prefix=/usr \
                libexecdir=/usr/lib \
                -C contrib/slapd-modules/${module} \
                install \
                ; \
    done && \
    for module in ppm; do \
        make \
                -j $(( $(nproc) > 1 ? $(nproc) - 1 : 1 )) \
                prefix=/usr \
                libexecdir=/usr/lib \
                -C contrib/slapd-modules/${module} \
                LDAP_INC_PATH=/usr/src/openldap \
                ; \
        cp /usr/src/openldap/contrib/slapd-modules/${module}/*.so /usr/lib/openldap ; \
    done && \
    ln -s /usr/lib/slapd /usr/sbin && \
    mkdir -p /usr/share/doc/openldap && \
    mv /etc/openldap/*.default /usr/share/doc/openldap && \
    rm -rf /etc/openldap/* && \
    mkdir -p /etc/openldap/sasl2 && \
    echo "mech_list: plain external" > /etc/openldap/sasl2/slapd.conf && \
    mkdir -p /etc/openldap/schema && \
    cp -R /usr/src/openldap/servers/slapd/schema/*.schema /etc/openldap/schema && \
    mkdir -p /run/openldap && \
    chown -R ldap:ldap /run/openldap && \
    chgrp -R 0 /run/openldap && \
    chmod -R g+w /run/openldap && \
    \
    nfx package build go ${GOLANG_VERSION} buildtime && \
    git clone ${LDAP_TOOLS_REPO_URL} /usr/src/ldap-tools && \
    cd /usr/src/ldap-tools && git checkout ${LDAP_TOOLS_VERSION} && \
    CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /usr/local/bin/ldap-tools ./cmd/ldap-tools && \
    ln -sf /usr/local/bin/ldap-tools /usr/local/bin/schema2ldif && \
    cd / && rm -rf /usr/src/ldap-tools && \
    nfx build log add "LDAP Tools" "${LDAP_TOOLS_VERSION}" "${LDAP_TOOLS_REPO_URL}" && \
    rm -rf /usr/Changelog && \
    rm -rf /usr/LICENSE && \
    \
    curl -sSL https://raw.githubusercontent.com/perl-ldap/perl-ldap/refs/heads/master/contrib/ldifsort.pl -o /usr/local/bin/ldifsort.pl && \
    chmod +x /usr/local/bin/ldifsort.pl && \
    \
    mkdir -p /usr/share/dict && \
    cd /usr/share/dict && \
    wget ${CRACKLIB_REPO_URL%/}/releases/download/v${CRACKLIB_VERSION}/cracklib-words-${CRACKLIB_VERSION}.gz && \
    create-cracklib-dict -o pw_dict cracklib-words-${CRACKLIB_VERSION}.gz && \
    rm -rf cracklib-words-${CRACKLIB_VERSION}.gz && \
    nfx build log add "Cracklib Words" "${CRACKLIB_VERSION}" "${CRACKLIB_REPO_URL}" && \
    rm -rf /nfrastack && \
    nfx package remove \
                    OPENLDAP_BUILD_DEPS \
                    && \
    \
    nfx package cleanup && \
    nfx build sbom snapshot

COPY rootfs /

