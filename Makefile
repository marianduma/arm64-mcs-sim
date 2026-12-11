SHELL := /usr/bin/env bash

.PHONY: all help setup build run linux-setup linux-build rtos hypervisor tapdevs lint clean distclean

all: build

help:
	@echo "Targets:"
	@echo "  all          - same as 'build'"
	@echo "  setup        - clone and configure the Yocto layers"
	@echo "  build        - build the Linux image, FreeRTOS guest and hypervisor images"
	@echo "  run          - build (if needed) and start QEMU with Bao + Linux + FreeRTOS"
	@echo "  linux-setup  - clone/configure Yocto layers only"
	@echo "  linux-build  - build the mcs-image Linux image"
	@echo "  rtos         - clone/build the FreeRTOS-over-Bao guest and its toolchain"
	@echo "  hypervisor   - build lloader, Bao, U-Boot and TF-A"
	@echo "  tapdevs      - create tap devices for runqemu networking (needs sudo)"
	@echo "  lint         - shellcheck the scripts (if shellcheck is installed)"
	@echo "  clean        - remove build outputs"
	@echo "  distclean    - clean, plus remove all cloned dependencies and caches"

setup: linux-setup

linux-setup:
	./linux/setup.sh

linux-build: linux-setup
	./linux/build.sh

rtos:
	./rtos/setup.sh

hypervisor: linux-build rtos
	./hypervisor/setup.sh

build: hypervisor

run: build
	./hypervisor/run.sh

tapdevs: linux-setup
	sudo ./linux/layers/openembedded-core/scripts/runqemu-gen-tapdevs 1000 4

lint:
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck linux/setup.sh linux/build.sh linux/env.sh rtos/setup.sh hypervisor/setup.sh hypervisor/run.sh; \
	else \
		echo "shellcheck not installed, skipping"; \
	fi

clean:
	rm -rf hypervisor/build linux/build

distclean: clean
	rm -rf linux/cache linux/layers/bitbake linux/layers/openembedded-core \
	       rtos/freertos-over-bao rtos/toolchain \
	       hypervisor/bao-hypervisor hypervisor/u-boot hypervisor/arm-trusted-firmware hypervisor/lloader
