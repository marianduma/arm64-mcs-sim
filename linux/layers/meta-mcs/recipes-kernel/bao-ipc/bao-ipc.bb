SUMMARY = "Bao Hypervisor IPC Shared-Memory Kernel Module"
LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-2.0-only;md5=801f80980d171dd6425610833a22dbe6"

inherit module

SRC_URI = "git://github.com/bao-project/bao-linux-drivers.git;protocol=https;branch=main"
SRCREV = "${AUTOREV}"

S = "${UNPACKDIR}/${BP}/ipc"

EXTRA_OEMAKE += "-C ${STAGING_KERNEL_DIR} M=${S}"

do_configure:prepend() {
    if [ ! -f ${S}/bao_ipc.c ]; then
        mv ${S}/*.c ${S}/bao_ipc.c
    fi
    echo "obj-m := bao_ipc.o" > ${S}/Makefile
}

do_install() {
    install -d ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/updates
    install -m 0644 ${S}/bao_ipc.ko ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/updates/
}

KERNEL_MODULE_AUTOLOAD += "bao_ipc"