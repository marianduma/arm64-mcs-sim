SUMMARY = "Bao Hypervisor IPC Shared-Memory Kernel Module"
LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-2.0-only;md5=801f80980d171dd6425610833a22dbe6"

inherit module

# The upstream ipc/Makefile declares "obj-m += bao-ipc.o" but the composite
# parts as "ipc-y", which kbuild does not link into bao-ipc.o. We therefore
# drop our own kbuild Makefile into the ipc/ source dir via file:// instead of
# patching the fetched sources.
SRC_URI = "git://github.com/bao-project/bao-linux-drivers.git;protocol=https;branch=main;destsuffix=src \
           file://Makefile;subdir=src/ipc"
# Pin upstream so image builds are reproducible.
SRCREV = "0f53c1286c0908a5eb70d8a46660986196828239"

S = "${UNPACKDIR}/src/ipc"

# Invoke the kernel build system against the module dir (module.bbclass's
# oe_runmake appends EXTRA_OEMAKE to its own arguments).
EXTRA_OEMAKE += "-C ${STAGING_KERNEL_DIR} M=${S}"

do_install() {
    install -d ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/updates
    install -m 0644 ${S}/bao_ipc.ko ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/updates/
}

KERNEL_MODULE_AUTOLOAD += "bao_ipc"
