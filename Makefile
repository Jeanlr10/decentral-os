REGISTRY ?= ghcr.io/jeanlr10
DISTRO   ?= decentral-os
TAG      ?= latest

SERVER_BASE  ?= quay.io/almalinuxorg/almalinux-bootc:10
RPI_BASE     ?= quay.io/almalinuxorg/almalinux-bootc-rpi:latest
DESKTOP_BASE ?= quay.io/almalinuxorg/atomic-desktop-kde:latest

BIB_IMAGE ?= quay.io/centos-bootc/bootc-image-builder:latest

.PHONY: help build-server build-rpi build-desktop build-all \
        iso-server iso-desktop raw-rpi clean

help:
	@echo "DecentralOS (AlmaLinux bootc) Build Targets"
	@echo ""
	@echo "Container images (OCI bootc):"
	@echo "  make build-server    Build x86_64/native headless Server image"
	@echo "  make build-rpi       Build ARM64 Raspberry Pi 4/5 image"
	@echo "  make build-desktop   Build KDE Plasma Desktop image"
	@echo "  make build-all       Build all three editions"
	@echo ""
	@echo "Bootable artifacts (requires sudo / rootful podman):"
	@echo "  make iso-server      Build installer ISO for Server"
	@echo "  make iso-desktop     Build installer ISO for KDE Plasma Desktop"
	@echo "  make raw-rpi         Build flashable .raw SD/NVMe image for Raspberry Pi"
	@echo ""
	@echo "Override defaults: REGISTRY=$(REGISTRY) DISTRO=$(DISTRO) TAG=$(TAG)"

build-server:
	podman build \
		--build-arg EDITION=server \
		--build-arg BASE_IMAGE=$(SERVER_BASE) \
		-t $(REGISTRY)/$(DISTRO)-server:$(TAG) \
		-f Containerfile .

build-rpi:
	podman build \
		--platform linux/arm64 \
		--build-arg EDITION=rpi \
		--build-arg BASE_IMAGE=$(RPI_BASE) \
		-t $(REGISTRY)/$(DISTRO)-rpi:$(TAG) \
		-f Containerfile .

build-desktop:
	podman build \
		--build-arg EDITION=desktop \
		--build-arg BASE_IMAGE=$(DESKTOP_BASE) \
		-t $(REGISTRY)/$(DISTRO)-desktop:$(TAG) \
		-f Containerfile .

build-all: build-server build-rpi build-desktop

iso-server:
	mkdir -p output/server
	sudo podman run --rm -it --privileged --pull=newer \
		--security-opt label=type:unconfined_t \
		-v $(PWD)/bib/server.toml:/config.toml:ro \
		-v $(PWD)/output/server:/output \
		-v /var/lib/containers/storage:/var/lib/containers/storage \
		$(BIB_IMAGE) \
		--type anaconda-iso \
		--rootfs xfs \
		$(REGISTRY)/$(DISTRO)-server:$(TAG)

iso-desktop:
	mkdir -p output/desktop
	sudo podman run --rm -it --privileged --pull=newer \
		--security-opt label=type:unconfined_t \
		-v $(PWD)/bib/desktop.toml:/config.toml:ro \
		-v $(PWD)/output/desktop:/output \
		-v /var/lib/containers/storage:/var/lib/containers/storage \
		$(BIB_IMAGE) \
		--type anaconda-iso \
		--rootfs btrfs \
		$(REGISTRY)/$(DISTRO)-desktop:$(TAG)

raw-rpi:
	mkdir -p output/rpi
	sudo podman run --rm -it --privileged --pull=newer \
		--security-opt label=type:unconfined_t \
		-v $(PWD)/bib/rpi.toml:/config.toml:ro \
		-v $(PWD)/output/rpi:/output \
		-v /var/lib/containers/storage:/var/lib/containers/storage \
		$(BIB_IMAGE) \
		--type raw \
		--target-arch arm64 \
		--rootfs ext4 \
		$(REGISTRY)/$(DISTRO)-rpi:$(TAG)

clean:
	rm -rf output
