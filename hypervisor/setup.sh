#!/usr/bin/env bash
set -euo pipefail

HYPERVISOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${HYPERVISOR_DIR}/build"

BAO_DIR="${HYPERVISOR_DIR}/bao-hypervisor"
BAO_REPO="https://github.com/bao-project/bao-hypervisor"

UBOOT_DIR="${HYPERVISOR_DIR}/u-boot"
UBOOT_REPO="https://github.com/u-boot/u-boot.git"

ATF_DIR="${HYPERVISOR_DIR}/arm-trusted-firmware"
ATF_REPO="https://github.com/bao-project/arm-trusted-firmware.git"

export CROSS_COMPILE="${HYPERVISOR_DIR}/../rtos/toolchain/bin/aarch64-none-elf-"

mkdir -p "${BUILD_DIR}"

# Bao Hypervisor
if [[ ! -d "${BAO_DIR}" ]]; then
    git clone "${BAO_REPO}" "${BAO_DIR}" --branch v2.0.0
fi

make -C ${BAO_DIR} -j"$(nproc)" \
    CROSS_COMPILE="${CROSS_COMPILE}" \
    PLATFORM=qemu-aarch64-virt \
    CONFIG_REPO="${HYPERVISOR_DIR}/config" \
    CONFIG=freertos \
    CONFIG_BUILTIN=y \
    CPPFLAGS="-DFREERTOS_BIN=${HYPERVISOR_DIR}/../rtos/freertos-over-bao/build/qemu-aarch64-virt/freertos.bin"

cp ${BAO_DIR}/bin/qemu-aarch64-virt/freertos/bao.bin ${BUILD_DIR}/bao.bin


# U-Boot
if [[ ! -d "${UBOOT_DIR}" ]]; then
    git clone "${UBOOT_REPO}" "${UBOOT_DIR}" --depth 1 \
       --branch v2025.07
fi

cd "${UBOOT_DIR}"

make qemu_arm64_defconfig

echo "CONFIG_TFABOOT=y" >> .config
echo "CONFIG_TEXT_BASE=0x60000000" >> .config
echo "CONFIG_AUTOBOOT=n\n" >> "${UBOOT_DIR}/.config"

make -j$(nproc)

cp "${UBOOT_DIR}/u-boot.bin" "${BUILD_DIR}"

 
# Trusted Firmware-A
if [[ ! -d "${ATF_DIR}" ]]; then
    git clone "${ATF_REPO}" "${ATF_DIR}" --branch bao/demo-next --depth 1
fi

cd "${ATF_DIR}"

make -f$(nproc) PLAT=qemu bl1 fip BL33="${BUILD_DIR}/u-boot.bin"\
   QEMU_USE_GIC_DRIVER=QEMU_GICV3

dd if="${ATF_DIR}/build/qemu/release/bl1.bin"\
   of="${BUILD_DIR}/flash.bin"

dd if="${ATF_DIR}/build/qemu/release/fip.bin"\
   of="${BUILD_DIR}/flash.bin" seek=64 bs=4096 conv=notrunc
