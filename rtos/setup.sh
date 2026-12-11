#!/usr/bin/env bash
set -euo pipefail

RTOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${RTOS_DIR}/freertos-over-bao"
TOOLCHAIN_DIR="${RTOS_DIR}/toolchain"

# Override with e.g. RTOS_PLATFORM=qemu-riscv64-virt ./setup.sh
PLATFORM="${RTOS_PLATFORM:-qemu-aarch64-virt}"
RTOS_REPO="https://github.com/bao-project/freertos-over-bao.git"
RTOS_BRANCH="demo"
# Pin the demo branch to a known commit so the guest build is reproducible.
RTOS_COMMIT="a4787e224ac20ab2fc4601d1a7f6bbe7ada84b9b"
TOOLCHAIN_URL="https://armkeil.blob.core.windows.net/developer/Files/downloads/gnu/14.2.rel1/binrel/arm-gnu-toolchain-14.2.rel1-x86_64-aarch64-none-elf.tar.xz"
TOOLCHAIN_SHA256="eb54c4727440d03199a6af9a6d021e77f45410cad39effce4e5a1c10a88b7f04"
CROSS_COMPILE="${TOOLCHAIN_DIR}/bin/aarch64-none-elf-"
# SHMEM_BASE/SHMEM_SIZE must match the shmem/ipc region at 0xf0000000 in
# hypervisor/config/config.c (and the bao-ipc node in linux.dts). Without them
# the guest builds with SHMEM_BASE=0 and main() memsets its own code at 0x0.
# SHMEM_SIZE must be L2-block aligned (2 MiB), like upstream's linux+freertos
# demo, even though Bao's shmemlist itself is only 0x10000.
# Array, not a string: each element must reach make as its own VAR=value
# argument (a quoted string would be parsed as a single assignment).
FREERTOS_PARAMS=(STD_ADDR_SPACE=y SHMEM_BASE=0xf0000000 SHMEM_SIZE=0x200000)

if [ ! -d "${TARGET_DIR}" ]; then
    git clone --recursive --shallow-submodules \
        --branch "${RTOS_BRANCH}" --depth 1 "${RTOS_REPO}" "${TARGET_DIR}"
fi
# Pin to RTOS_COMMIT even if the demo branch has moved on.
git -C "${TARGET_DIR}" fetch --depth 1 origin "${RTOS_COMMIT}"
git -C "${TARGET_DIR}" checkout -q "${RTOS_COMMIT}"

if [ ! -x "${CROSS_COMPILE}gcc" ]; then
    # Download and verify into temp locations first, so a failed download
    # never destroys an existing working toolchain.
    tmp_tarball="$(mktemp --suffix=.tar.xz)"
    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "${tmp_dir}" "${tmp_tarball}"' EXIT
    wget -q --show-progress -O "${tmp_tarball}" "${TOOLCHAIN_URL}"
    echo "${TOOLCHAIN_SHA256}  ${tmp_tarball}" | sha256sum -c - >/dev/null
    tar -Jxf "${tmp_tarball}" --strip-components=1 -C "${tmp_dir}"
    rm -rf "${TOOLCHAIN_DIR}"
    mv "${tmp_dir}" "${TOOLCHAIN_DIR}"
    rm -f "${tmp_tarball}"
    trap - EXIT
fi

make -C "${TARGET_DIR}" -j"$(nproc)" \
        PLATFORM="${PLATFORM}" \
        "${FREERTOS_PARAMS[@]}" \
        CROSS_COMPILE="${CROSS_COMPILE}"
