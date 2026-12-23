#!/usr/bin/env bash
set -euo pipefail

EDITION="${1:-server}"
echo "==> Configuring edition: ${EDITION}"

case "${EDITION}" in
  server|rpi)
    dnf -y install \
        cockpit \
        cockpit-system \
        cockpit-networkmanager \
        cockpit-storaged \
        cockpit-podman
    systemctl enable cockpit.socket

    # Reduce SD card wear on Raspberry Pi / edge nodes by capping journald size
    if [ "${EDITION}" = "rpi" ]; then
      mkdir -p /etc/systemd/journald.conf.d
      cat > /etc/systemd/journald.conf.d/50-rpi-sdwear.conf <<'EOF'
[Journal]
Storage=volatile
RuntimeMaxUse=64M
EOF
    fi
    ;;

  desktop)
    # Base image (atomic-desktop-kde) already provides KDE Plasma.
    # Add extra developer & desktop utilities for interacting with local/remote nodes.
    dnf -y install \
        flatpak \
        htop \
        ripgrep \
        wireguard-tools
    ;;

  *)
    echo "Unknown EDITION: ${EDITION} (expected: server | rpi | desktop)" >&2
    exit 1
    ;;
esac

# Tag the edition in /etc/decentral-os-release for tooling and MOTD
cat > /etc/decentral-os-release <<EOF
DISTRO_NAME="DecentralOS"
EDITION="${EDITION}"
EOF

dnf clean all
rm -rf /var/cache/dnf /var/tmp/*
