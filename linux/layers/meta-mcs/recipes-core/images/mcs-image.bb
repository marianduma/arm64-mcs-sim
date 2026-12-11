SUMMARY = "Minimal image for MCS Linux"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

IMAGE_FSTYPES = "${INITRAMFS_FSTYPES}"
IMAGE_NAME_SUFFIX = ""

inherit core-image

IMAGE_INSTALL:append = " \
    packagegroup-core-boot \
    bao-ipc \
"
# Intentional: this is a local simulation image, not a production rootfs.
IMAGE_FEATURES += "empty-root-password"
