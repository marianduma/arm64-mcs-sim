#!/usr/bin/env bash
set -euo pipefail

# Builds the mcs-image Linux image. Run ./setup.sh (or 'make linux-setup')
# first to clone the layers.

LINUX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAYERS_DIR="${LINUX_DIR}/layers"

if [ ! -d "${LAYERS_DIR}/openembedded-core" ]; then
    echo "error: openembedded-core not found in ${LAYERS_DIR} - run ./setup.sh (or 'make linux-setup') first" >&2
    exit 1
fi

# oe-init-build-env is not `set -u` safe, so relax nounset around sourcing.
set +u
source "${LINUX_DIR}/env.sh"
set -u

# Idempotent, in case the build dir was recreated after setup.
cp -f "${LINUX_DIR}/local.conf" "${LINUX_DIR}/build/conf/local.conf"
bitbake-layers add-layer "${LAYERS_DIR}/meta-mcs"

bitbake mcs-image
