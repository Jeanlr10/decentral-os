# DecentralOS

An **AlmaLinux 10 `bootc` (Image Mode)** distribution designed as a unified, atomic platform for your decentralization stack—shipping both **Server / Raspberry Pi** and **KDE Plasma Desktop** editions from a single repository.

## Included Stack

| Component | Purpose |
| :--- | :--- |
| **[LexMesh](https://github.com/Jeanlr10/LexMesh)** | Post-quantum (`Falcon-512` / `BLAKE3`), LoRa-friendly ledger + USB/NFC payment vouchers + Lean 4 formal contracts (`/usr/share/lexmesh/contracts`). |
| **[SynodSQL](https://github.com/Jeanlr10/SynodSQL)** | Git-style replicated SQLite database (`synod` CLI/daemon, `libsynod.so`, C/C++ headers) with HTTP/2 + mTLS cluster sync and offline log merging. |
| **WireGuard + Yggdrasil** | Encrypted point-to-point VPNs and zero-config global IPv6 mesh routing (`yggdrasil.service` auto-generates keys on first boot). |
| **Lean 4 (`elan` / `lake`)** | Preinstalled system-wide in `/opt/elan` to mechanically verify LexMesh contracts (`decentral-ctl verify-lean`). |
| **LoRa & NFC Hardware Support** | Preconfigured `udev` rules (`99-lora-nfc.rules`) for CP210x, CH340, FTDI, ESP32-S3, nRF52 LoRa boards (`/dev/lora-*`) and ACR122U/PN532 NFC readers (`pcscd`). |
| **Cockpit** *(Server & RPi)* | Browser-based system, storage, and container management on port `9090`. |
| **KDE Plasma** *(Desktop)* | Built on AlmaLinux Atomic Desktop KDE (`quay.io/almalinuxorg/atomic-desktop-kde`). |

## Editions

1. **`server`** (`quay.io/almalinuxorg/almalinux-bootc:10`) — Headless x86_64 / ARM64 node with Cockpit and hardened `synod@.service`.
2. **`rpi`** (`quay.io/almalinuxorg/almalinux-bootc-rpi:latest`) — Raspberry Pi 4/5 ARM64 image with volatile journald tuning to reduce SD card wear.
3. **`desktop`** (`quay.io/almalinuxorg/atomic-desktop-kde:latest`) — KDE Plasma workstation ready to run local nodes or connect to a Raspberry Pi over mTLS/WireGuard/Yggdrasil.

## Building Locally

```bash
# Build the OCI bootc images with Podman
make build-server
make build-desktop
make build-rpi          # Requires qemu-user-static on x86_64 hosts

# Generate bootable installer ISOs / Raspberry Pi raw SD images
# (Edit bib/*.toml first to add your SSH public key!)
make iso-server
make iso-desktop
make raw-rpi
```

### Flashing a Raspberry Pi SD Card / NVMe

```bash
sudo dd if=output/rpi/image/disk.raw of=/dev/sdX bs=4M status=progress conv=fsync
```

### Atomic Updates & Switching Editions

Because DecentralOS uses `bootc`, updates are transactional with automatic rollback:

```bash
sudo bootc upgrade
```

## Quick Node Setup (Post-Boot)

```bash
# Check status of LexMesh, SynodSQL, Yggdrasil, WireGuard, LoRa, and NFC
decentral-ctl status

# Verify bundled LexMesh Lean 4 contracts
decentral-ctl verify-lean

# Configure and start a SynodSQL node
sudo cp /etc/synod/node1.env.example /etc/synod/node1.env
sudo synod certs /etc/synod/certs --nodes 1,2,3
sudo synod init /var/lib/synod/node1.db --node 1 --epoch-ms 2000
sudo chown -R synod:synod /var/lib/synod /etc/synod/certs
sudo systemctl enable --now synod@node1.service
```

## Renaming the Distro

Change `DISTRO ?= decentral-os` in `Makefile`, the image names in `.github/workflows/build.yml`, and `DISTRO_NAME` in `scripts/install-edition.sh`.

## License

All DecentralOS build definitions, scripts, systemd units, udev rules, and configuration files in this repository are licensed under the [MIT License](LICENSE) (matching LexMesh).

Upstream base images and bundled third-party software (including AlmaLinux, Linux kernel, KDE Plasma, SynodSQL, Yggdrasil, WireGuard, and Lean 4) remain subject to their respective licenses.
