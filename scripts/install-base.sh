#!/usr/bin/env bash
set -euo pipefail

echo "==> Installing base decentralization, mesh, and hardware packages"

# Enable EPEL when available on AlmaLinux 10
dnf -y install epel-release || true

dnf -y install \
    wireguard-tools \
    pcsc-lite \
    pcsc-lite-ccid \
    usbutils \
    minicom \
    tmux \
    jq \
    curl \
    git \
    sqlite \
    python3 \
    firewalld \
    openssh-server \
    ca-certificates

# Optional NFC tooling (available via EPEL depending on arch)
dnf -y install libnfc pcsc-tools || true

echo "==> Installing Lean 4 (elan / lake) system-wide for LexMesh contract verification"
export ELAN_HOME=/opt/elan
mkdir -p "${ELAN_HOME}"
curl -sSf https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh \
    | sh -s -- -y --no-modify-path --default-toolchain stable
chmod -R a+rX "${ELAN_HOME}"

echo "==> Enabling core services"
systemctl enable \
    sshd.service \
    firewalld.service \
    pcscd.socket \
    yggdrasil.service

echo "==> Cleaning package caches"
dnf clean all
rm -rf /var/cache/dnf /var/tmp/*
