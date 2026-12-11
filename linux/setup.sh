#!/usr/bin/env bash
set -euo pipefail

# Clones and configures the Yocto build environment. To actually build the
# image, run ./build.sh (or 'make linux-build').

LINUX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAYERS_DIR="${LINUX_DIR}/layers"
CACHE_DIR="${LINUX_DIR}/cache"

# Pinned to the yocto-6.0 release tags for reproducible builds.
BITBAKE_REPO="https://git.openembedded.org/bitbake"
BITBAKE_TAG="yocto-6.0"
BITBAKE_SHA="04f63c728153e2891153a20028ea6c3ca759e5b3"
OECORE_REPO="https://git.openembedded.org/openembedded-core"
OECORE_TAG="yocto-6.0"
OECORE_SHA="9080220d364470cd6d517aadcad7e5e1c818c56e"

mkdir -p "${LAYERS_DIR}" "${CACHE_DIR}"

# Shallow-clone a release tag and verify we landed on the pinned commit.
clone_pinned() {
    local repo="$1" tag="$2" sha="$3" dest="$4"
    if [ ! -d "${dest}/.git" ]; then
        git clone --depth 1 --branch "${tag}" "${repo}" "${dest}"
    fi
    local head
    head="$(git -C "${dest}" rev-parse HEAD)"
    if [ "${head}" != "${sha}" ]; then
        echo "error: ${dest} is at ${head}, expected ${sha} (tag ${tag})" >&2
        exit 1
    fi
}

clone_pinned "${BITBAKE_REPO}" "${BITBAKE_TAG}" "${BITBAKE_SHA}" "${LAYERS_DIR}/bitbake"
clone_pinned "${OECORE_REPO}" "${OECORE_TAG}" "${OECORE_SHA}" "${LAYERS_DIR}/openembedded-core"

BUILDTOOLS_DIR="${LAYERS_DIR}/openembedded-core/buildtools"
if [ ! -d "${BUILDTOOLS_DIR}" ]; then
    "${LAYERS_DIR}/openembedded-core/scripts/install-buildtools" -d "${BUILDTOOLS_DIR}"
fi

# oe-init-build-env is not `set -u` safe, so relax nounset around sourcing.
set +u
source "${LINUX_DIR}/env.sh"
set -u

cp -f "${LINUX_DIR}/local.conf" "${LINUX_DIR}/build/conf/local.conf"

# Optional: use the CDN sstate mirror to speed up downloads. Not fatal if the
# fragment does not exist in this bitbake version.
if ! bitbake-config-build enable-fragment core/yocto/sstate-mirror-cdn; then
    echo "warning: could not enable sstate-mirror-cdn fragment, continuing without it" >&2
fi
bitbake-layers add-layer "${LAYERS_DIR}/meta-mcs"
