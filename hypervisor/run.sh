#!/usr/bin/env bash
set -euo pipefail

HYPERVISOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${HYPERVISOR_DIR}/build"

for artifact in flash.bin bao.bin linux.bin linux.dtb; do
    if [ ! -f "${BUILD_DIR}/${artifact}" ]; then
        echo "error: ${BUILD_DIR}/${artifact} not found - run ./hypervisor/setup.sh (or 'make hypervisor') first" >&2
        exit 1
    fi
done

# -smp 4 matches hypervisor/config/config.c: 3 CPUs for Linux + 1 for FreeRTOS.
# Ctrl-A x quits QEMU; the FreeRTOS console is on the virtio-serial pty.
qemu-system-aarch64 -nographic \
   -M virt,secure=on,virtualization=on,gic-version=3 \
   -cpu cortex-a53 -smp 4 -m 4G \
   -bios "${BUILD_DIR}/flash.bin" \
   -device loader,file="${BUILD_DIR}/bao.bin",addr=0x50000000,force-raw=on \
   -device virtio-net-device,netdev=net0 \
   -netdev user,id=net0,net=192.168.42.0/24,hostfwd=tcp:127.0.0.1:5555-:22 \
   -device virtio-serial-device -chardev pty,id=serial3 -device virtconsole,chardev=serial3
