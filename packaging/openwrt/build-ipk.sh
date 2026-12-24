#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WTP_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
SDK_IMAGE="${SDK_IMAGE:-openwrt/sdk:x86-64-23.05.5}"

IMAGE_TAG="${SDK_IMAGE##*:}"
CACHE_DIR="${SCRIPT_DIR}/.cache/${IMAGE_TAG}"
OUT_DIR="${SCRIPT_DIR}/bin"

# Wipe any previously masked staging_dir cache if it exists
rm -rf "${CACHE_DIR}/staging_dir"

mkdir -p \
  "${OUT_DIR}" \
  "${CACHE_DIR}/dl" \
  "${CACHE_DIR}/feeds" \
  "${CACHE_DIR}/build_dir" \
  "${CACHE_DIR}/staging_packages"

echo "==> Building capwap-wtp .ipk using ${SDK_IMAGE}"
echo "==> Using host build cache: ${CACHE_DIR}"

docker run --rm \
  --user "$(id -u):$(id -g)" \
  -v "${WTP_DIR}:/src/wtp:ro" \
  -v "${SCRIPT_DIR}/feed/capwap-wtp:/builder/package/capwap-wtp:ro" \
  -v "${OUT_DIR}:/out" \
  -v "${CACHE_DIR}/dl:/builder/dl" \
  -v "${CACHE_DIR}/feeds:/builder/feeds" \
  -v "${CACHE_DIR}/build_dir:/builder/build_dir" \
  -v "${CACHE_DIR}/staging_packages:/builder/staging_dir/packages" \
  "${SDK_IMAGE}" \
  bash -c '
    set -euo pipefail

    if [ ! -f feeds.conf ]; then
      cp feeds.conf.default feeds.conf
    fi

    if [ ! -d "feeds/packages/libs/libuci" ] && [ ! -d "package/feeds/packages/libuci" ]; then
      echo "--> Initializing OpenWrt feeds (first run)..."
      ./scripts/feeds update base packages
      ./scripts/feeds install libuci libubox libiwinfo openssl
    else
      echo "--> Reusing cached feeds from host..."
      ./scripts/feeds install -a -p base -p packages >/dev/null 2>&1 || true
      ./scripts/feeds install libuci libubox libiwinfo openssl
    fi

    echo "--> Configuring SDK..."
    make defconfig

    echo "--> Compiling capwap-wtp..."
    make package/capwap-wtp/clean
    make package/capwap-wtp/compile V=s

    echo "--> Copying .ipk to output..."
    rm -f /out/capwap-wtp*.ipk
    find bin/packages -name "capwap-wtp*.ipk" -exec cp -v {} /out/ \;
  '

echo "==> Done! Generated package(s):"
ls -lh "${OUT_DIR}"
