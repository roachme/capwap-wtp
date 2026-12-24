#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WTP_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
SDK_IMAGE="${SDK_IMAGE:-openwrt/sdk:x86-64-23.05.5}"

mkdir -p "${SCRIPT_DIR}/bin"

docker run --rm \
  -v "${WTP_DIR}:/src/wtp:ro" \
  -v "${SCRIPT_DIR}/feed/capwap-wtp:/builder/package/capwap-wtp:ro" \
  -v "${SCRIPT_DIR}/bin:/out" \
  -v openwrt-sdk-dl:/builder/dl \
  "${SDK_IMAGE}" \
  bash -c '
    set -e
    ./scripts/feeds update base packages
    ./scripts/feeds install libuci libubox libiwinfo openssl
    make defconfig
    make package/capwap-wtp/compile V=s
    find bin/packages -name "capwap-wtp*.ipk" -exec cp {} /out/ \;
  '

echo "==> Built .ipk packages in ${SCRIPT_DIR}/bin:"
ls -lh "${SCRIPT_DIR}/bin"
