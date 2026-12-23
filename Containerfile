# syntax=docker/dockerfile:1.7
#
# DecentralOS — AlmaLinux bootc distribution for LexMesh, SynodSQL, and
# resilient mesh/off-grid decentralization tooling.
#
# Editions (selected via --build-arg EDITION=... and --build-arg BASE_IMAGE=...):
#   - server  : quay.io/almalinuxorg/almalinux-bootc:10
#   - rpi     : quay.io/almalinuxorg/almalinux-bootc-rpi:latest
#   - desktop : quay.io/almalinuxorg/atomic-desktop-kde:latest

ARG BASE_IMAGE=quay.io/almalinuxorg/almalinux-bootc:10
ARG BUILDER_IMAGE=quay.io/almalinuxorg/almalinux:10
ARG EDITION=server
ARG LEXMESH_REPO=https://github.com/Jeanlr10/LexMesh.git
ARG LEXMESH_REF=main
ARG SYNODSQL_REPO=https://github.com/Jeanlr10/SynodSQL.git
ARG SYNODSQL_REF=HEAD
ARG YGGDRASIL_VERSION=v0.5.12
ARG RUST_VERSION=1.88.0

# ---------------------------------------------------------------------------
# Stage 1: Build Rust decentralization stack on AlmaLinux 10 (ABI-matched)
# ---------------------------------------------------------------------------
FROM ${BUILDER_IMAGE} AS rust-builder

ARG LEXMESH_REPO
ARG LEXMESH_REF
ARG SYNODSQL_REPO
ARG SYNODSQL_REF
ARG RUST_VERSION

RUN dnf -y install \
        gcc \
        gcc-c++ \
        make \
        cmake \
        git \
        pkgconf-pkg-config \
        openssl-devel \
        sqlite-devel \
        curl \
        ca-certificates \
    && dnf clean all

ENV RUSTUP_HOME=/opt/rustup \
    CARGO_HOME=/opt/cargo \
    PATH=/opt/cargo/bin:${PATH}

RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
    | sh -s -- -y --default-toolchain "${RUST_VERSION}" --profile minimal

WORKDIR /src

# Build LexMesh (binary + Lean 4 formal contract templates)
RUN git clone --depth 1 "${LEXMESH_REPO}" lexmesh \
    && if [ "${LEXMESH_REF}" != "main" ] && [ "${LEXMESH_REF}" != "HEAD" ]; then \
         git -C lexmesh fetch --depth 1 origin "${LEXMESH_REF}" && git -C lexmesh checkout FETCH_HEAD; \
       fi \
    && cargo build --release --manifest-path lexmesh/Cargo.toml

# Build SynodSQL (synod CLI/daemon + C/C++ FFI shared library)
RUN git clone --depth 1 "${SYNODSQL_REPO}" synodsql \
    && if [ "${SYNODSQL_REF}" != "HEAD" ]; then \
         git -C synodsql fetch --depth 1 origin "${SYNODSQL_REF}" && git -C synodsql checkout FETCH_HEAD; \
       fi \
    && cargo build --release --manifest-path synodsql/Cargo.toml -p synod-cli -p synodsql-ffi

# Stage outputs into a clean prefix for copying
RUN mkdir -p /out/usr/local/bin /out/usr/local/lib64 /out/usr/local/include/synod /out/usr/share/lexmesh \
    && install -m 0755 /src/lexmesh/target/release/lexmesh /out/usr/local/bin/lexmesh \
    && cp -r /src/lexmesh/contracts /out/usr/share/lexmesh/contracts \
    && install -m 0755 /src/synodsql/target/release/synod /out/usr/local/bin/synod \
    && if [ -f /src/synodsql/target/release/libsynod.so ]; then \
         install -m 0755 /src/synodsql/target/release/libsynod.so /out/usr/local/lib64/libsynod.so; \
       fi \
    && find /src/synodsql/crates/synodsql-ffi -maxdepth 3 \( -name 'synod.h' -o -name 'synod.hpp' \) \
         -exec install -m 0644 {} /out/usr/local/include/synod/ \;

# ---------------------------------------------------------------------------
# Stage 2: Build Yggdrasil mesh router on AlmaLinux 10
# ---------------------------------------------------------------------------
FROM ${BUILDER_IMAGE} AS yggdrasil-builder

ARG YGGDRASIL_VERSION

RUN dnf -y install golang git ca-certificates && dnf clean all

WORKDIR /src
RUN git clone --depth 1 --branch "${YGGDRASIL_VERSION}" https://github.com/yggdrasil-network/yggdrasil-go.git yggdrasil \
    && cd yggdrasil \
    && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/usr/local/bin/yggdrasil ./cmd/yggdrasil \
    && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/usr/local/bin/yggdrasilctl ./cmd/yggdrasilctl

# ---------------------------------------------------------------------------
# Stage 3: Final bootc OS image (server | rpi | desktop)
# ---------------------------------------------------------------------------
FROM ${BASE_IMAGE}

ARG EDITION
LABEL org.opencontainers.image.title="DecentralOS (${EDITION})" \
      org.opencontainers.image.description="AlmaLinux bootc distro with LexMesh, SynodSQL, WireGuard, Yggdrasil, Lean 4, and LoRa/NFC support" \
      containers.bootc="1"

# Copy compiled decentralization binaries, libraries, headers, and contracts
COPY --from=rust-builder /out/ /
COPY --from=yggdrasil-builder /out/ /

# Copy system configuration overlay (systemd units, udev rules, firewalld, sysusers, tmpfiles)
COPY rootfs/ /

# Copy provisioning scripts & unified helper CLI
COPY scripts/decentral-ctl /usr/local/bin/decentral-ctl
COPY scripts/install-base.sh /tmp/install-base.sh
COPY scripts/install-edition.sh /tmp/install-edition.sh

RUN chmod 0755 /usr/local/bin/decentral-ctl /tmp/install-base.sh /tmp/install-edition.sh \
    && /tmp/install-base.sh \
    && /tmp/install-edition.sh "${EDITION}" \
    && rm -f /tmp/install-base.sh /tmp/install-edition.sh \
    && ldconfig \
    && bootc container lint
