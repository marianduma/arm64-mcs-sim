#!/usr/bin/env bash
set -euo pipefail

HYPERVISOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${HYPERVISOR_DIR}/build"
REPO_ROOT="$(cd "${HYPERVISOR_DIR}/.." && pwd)"

BAO_DIR="${HYPERVISOR_DIR}/bao-hypervisor"
BAO_REPO="https://github.com/bao-project/bao-hypervisor"
BAO_TAG="v2.0.0"

UBOOT_DIR="${HYPERVISOR_DIR}/u-boot"
UBOOT_REPO="https://github.com/u-boot/u-boot.git"
UBOOT_TAG="v2025.07"

ATF_DIR="${HYPERVISOR_DIR}/arm-trusted-firmware"
ATF_REPO="https://github.com/bao-project/arm-trusted-firmware.git"
ATF_BRANCH="bao/demo-next"
# Pin the demo branch to a known commit so the firmware build is reproducible.
ATF_COMMIT="e4ffdd76c3c4b1488eb9c290e5b5c676f68f6b38"

LLOADER_DIR="${HYPERVISOR_DIR}/lloader"
LLOADER_URL="https://raw.githubusercontent.com/bao-project/bao-demos/master/guests/linux/lloader"
# "<file> <sha256>" pairs for the files fetched from LLOADER_URL.
LLOADER_SHA256=(
    "Makefile 6ef24848b92ca71a16225f37474c1fd7a3181307fb89d94d1fa021adeddf2041"
    "aarch64.S 6709dcf3842a8b66e089d8b2f783bfc87795d1d468c18aa9bb6c353a99b74dfd"
    "loader_aarch64.ld 58f542b9f5dbaaa2e88c71b964f78663d4bb0d20b944ad9a1d6b33c51b4b558a"
    "LICENSE c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4"
)

# The cross toolchain is shared with the RTOS build (rtos/setup.sh installs it).
CROSS_COMPILE="${REPO_ROOT}/rtos/toolchain/bin/aarch64-none-elf-"
export CROSS_COMPILE

LINUX_IMAGE="${REPO_ROOT}/linux/build/tmp/deploy/images/qemuarm64/Image-initramfs-qemuarm64.bin"
FREERTOS_IMAGE="${REPO_ROOT}/rtos/freertos-over-bao/build/qemu-aarch64-virt/freertos.bin"

command -v dtc >/dev/null || { echo "error: dtc not found (install device-tree-compiler)" >&2; exit 1; }
[ -x "${CROSS_COMPILE}gcc" ] || { echo "error: cross toolchain not found at ${CROSS_COMPILE}gcc - run ./rtos/setup.sh (or 'make rtos') first" >&2; exit 1; }
[ -f "${LINUX_IMAGE}" ] || { echo "error: Linux image not found at ${LINUX_IMAGE} - run ./linux/build.sh (or 'make linux-build') first" >&2; exit 1; }
[ -f "${FREERTOS_IMAGE}" ] || { echo "error: FreeRTOS image not found at ${FREERTOS_IMAGE} - run ./rtos/setup.sh (or 'make rtos') first" >&2; exit 1; }

mkdir -p "${BUILD_DIR}"

dtc -I dts -O dtb -o "${BUILD_DIR}/linux.dtb" "${HYPERVISOR_DIR}/config/linux.dts"

# lloader: download into a temp dir and verify checksums before moving into
# place, so an interrupted download never leaves a half-populated directory.
if [ ! -f "${LLOADER_DIR}/Makefile" ]; then
    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "${tmp_dir}"' EXIT
    for entry in "${LLOADER_SHA256[@]}"; do
        f="${entry%% *}"
        expected="${entry#* }"
        curl -fsSL "${LLOADER_URL}/${f}" -o "${tmp_dir}/${f}"
        echo "${expected}  ${tmp_dir}/${f}" | sha256sum -c - >/dev/null
    done
    mkdir -p "${LLOADER_DIR}"
    mv "${tmp_dir}"/* "${LLOADER_DIR}/"
    rm -rf "${tmp_dir}"
    trap - EXIT
fi

rm -f "${LLOADER_DIR}"/*.o "${BUILD_DIR}/linux.elf" "${BUILD_DIR}/linux.bin"
rm -rf "${BAO_DIR}/build" "${BAO_DIR}/bin" "${BUILD_DIR}/bao.bin"

make -C "${LLOADER_DIR}" \
    CROSS_COMPILE="${CROSS_COMPILE}" \
    ARCH=aarch64 \
    IMAGE="${LINUX_IMAGE}" \
    DTB="${BUILD_DIR}/linux.dtb" \
    TARGET="${BUILD_DIR}/linux"

# Bao Hypervisor
if [ ! -d "${BAO_DIR}" ]; then
    git clone "${BAO_REPO}" "${BAO_DIR}" --branch "${BAO_TAG}" --depth 1
fi

make -C "${BAO_DIR}" -j"$(nproc)" \
    CROSS_COMPILE="${CROSS_COMPILE}" \
    PLATFORM=qemu-aarch64-virt \
    CONFIG_REPO="${HYPERVISOR_DIR}/config" \
    CONFIG=config \
    CONFIG_BUILTIN=y \
    CPPFLAGS="-DFREERTOS_BIN=${FREERTOS_IMAGE} \
              -DLINUX_BIN=${BUILD_DIR}/linux.bin"

cp "${BAO_DIR}/bin/qemu-aarch64-virt/config/bao.bin" "${BUILD_DIR}/bao.bin"

# U-Boot
if [ ! -d "${UBOOT_DIR}" ]; then
    git clone "${UBOOT_REPO}" "${UBOOT_DIR}" --depth 1 --branch "${UBOOT_TAG}"
fi

cd "${UBOOT_DIR}"

make qemu_arm64_defconfig

# Use printf: bash's echo does not interpret "\n", so `echo "...\n"` would
# write a literal backslash-n into .config.
printf '%s\n' 'CONFIG_TFABOOT=y' 'CONFIG_TEXT_BASE=0x60000000' 'CONFIG_AUTOBOOT=n' >> .config
make olddefconfig </dev/null

make -j"$(nproc)"

cp "${UBOOT_DIR}/u-boot.bin" "${BUILD_DIR}/"

# Trusted Firmware-A
if [ ! -d "${ATF_DIR}" ]; then
    git clone "${ATF_REPO}" "${ATF_DIR}" --branch "${ATF_BRANCH}" --depth 1
fi
# Pin to ATF_COMMIT even if the demo branch has moved on.
git -C "${ATF_DIR}" fetch --depth 1 origin "${ATF_COMMIT}"
git -C "${ATF_DIR}" checkout -q "${ATF_COMMIT}"

cd "${ATF_DIR}"

make -j"$(nproc)" PLAT=qemu bl1 fip BL33="${BUILD_DIR}/u-boot.bin" \
   QEMU_USE_GIC_DRIVER=QEMU_GICV3

# flash.bin layout for QEMU virt: bl1 at offset 0, fip at 0x40000 (seek=64 * bs=4096).
dd if="${ATF_DIR}/build/qemu/release/bl1.bin" \
   of="${BUILD_DIR}/flash.bin" bs=4096 conv=notrunc
dd if="${ATF_DIR}/build/qemu/release/fip.bin" \
   of="${BUILD_DIR}/flash.bin" seek=64 bs=4096 conv=notrunc
