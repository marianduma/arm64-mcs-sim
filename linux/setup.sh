#!/usr/bin/env bash
set -euo pipefail

# Clones and configures the Yocto build environment. To actually build the
# image, run ./build.sh (or 'make linux-build').

LINUX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAYERS_DIR="${LINUX_DIR}/layers"
CACHE_DIR="${LINUX_DIR}/cache"

# Pinned to the yocto-6.0 release tags for reproducible builds. The SHAs are
# the commits the (annotated) tags point to, i.e. `git ls-remote <repo>
# 'refs/tags/yocto-6.0^{}'`, not the tag object SHAs.
BITBAKE_REPO="https://git.openembedded.org/bitbake"
BITBAKE_TAG="yocto-6.0"
BITBAKE_SHA="33581c84f3a85008239acbd940501a35de48dc91"
OECORE_REPO="https://git.openembedded.org/openembedded-core"
OECORE_TAG="yocto-6.0"
OECORE_SHA="42fa856a00ac16b2a7a83d7ecfa60a5be192b16c"

mkdir -p "${LAYERS_DIR}" "${CACHE_DIR}"

# Shallow-clone a release tag and verify we landed on the pinned commit.
clone_pinned() {
    local repo="$1" tag="$2" sha="$3" dest="$4"
    if [ ! -d "${dest}/.git" ]; then
        git clone --depth 1 --branch "${tag}" "${repo}" "${dest}"
    fi
    # Dereference the tag locally (annotated tags point at a commit, not the
    # tag object); fall back to the recorded SHA if the tag ref is missing.
    local expected head
    expected="$(git -C "${dest}" rev-parse "${tag}^{commit}" 2>/dev/null || echo "${sha}")"
    head="$(git -C "${dest}" rev-parse HEAD)"
    if [ "${head}" != "${expected}" ]; then
        echo "error: ${dest} is at ${head}, expected ${expected} (tag ${tag})" >&2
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
