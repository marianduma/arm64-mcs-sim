#!/usr/bin/env bash
set -euo pipefail

RTOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${RTOS_DIR}/freertos-over-bao"
TOOLCHAIN_DIR="${RTOS_DIR}/toolchain"

PLATFORM=qemu-aarch64-virt
RTOS_REPO="https://github.com/bao-project/freertos-over-bao.git"
TOOLCHAIN_URL="https://armkeil.blob.core.windows.net/developer/Files/downloads/gnu/14.2.rel1/binrel/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-elf.tar.xz"
CROSS_COMPILE="${TOOLCHAIN_DIR}/bin/aarch64-none-elf-"
FREERTOS_PARAMS="STD_ADDR_SPACE=y"

if [ ! -d "${TARGET_DIR}" ]; then
    git clone --recursive --shallow-submodules\
    "${RTOS_REPO}" \
    "${TARGET_DIR}" --branch demo
fi

if [ ! -x "${CROSS_COMPILE}gcc" ]; then
    rm -rf "${TOOLCHAIN_DIR}"
    mkdir -p "${TOOLCHAIN_DIR}"
    wget -q --show-progress -O- "${TOOLCHAIN_URL}" | tar -Jxf - --strip-components=1 -C "${TOOLCHAIN_DIR}"
fi

make -C "${TARGET_DIR}" -j$(nproc) \
        PLATFORM="${PLATFORM}" \
        "${FREERTOS_PARAMS}" \
        CROSS_COMPILE="${CROSS_COMPILE}"