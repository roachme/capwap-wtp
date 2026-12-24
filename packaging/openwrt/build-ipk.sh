#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WTP_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
SDK_IMAGE="${SDK_IMAGE:-openwrt/sdk:x86-64-23.05.5}"

IMAGE_TAG="${SDK_IMAGE##*:}"
CACHE_DIR="${SCRIPT_DIR}/.cache/${IMAGE_TAG}"
OUT_DIR="${SCRIPT_DIR}/bin"

# Remove stale build_dir / staging caches that masked SDK prebuilt files
rm -rf "${CACHE_DIR}/build_dir" "${CACHE_DIR}/staging_dir" "${CACHE_DIR}/staging_packages"

mkdir -p \
  "${OUT_DIR}" \
  "${CACHE_DIR}/dl" \
  "${CACHE_DIR}/feeds"

echo "==> Building capwap-wtp .ipk using ${SDK_IMAGE}"
echo "==> Using host cache: ${CACHE_DIR}"

docker run --rm \
  --user "$(id -u):$(id -g)" \
  -v "${WTP_DIR}:/src/wtp:ro" \
  -v "${SCRIPT_DIR}/feed/capwap-wtp:/builder/package/capwap-wtp:ro" \
  -v "${OUT_DIR}:/out" \
  -v "${CACHE_DIR}/dl:/builder/dl" \
  -v "${CACHE_DIR}/feeds:/builder/feeds" \
  "${SDK_IMAGE}" \
  bash -c '
    set -euo pipefail

    if [ ! -f feeds.conf ]; then
      cp feeds.conf.default feeds.conf
    fi

    if [ ! -d "feeds/packages/libs/libuci" ]; then
      echo "--> Initializing OpenWrt feeds (first run)..."
      ./scripts/feeds update base packages
    else
      echo "--> Reusing cached feeds from host..."
    fi

    ./scripts/feeds install libuci libubox libiwinfo openssl

    echo "--> Configuring SDK (userspace packages only)..."
    cat <<EOF > .config
CONFIG_TARGET_x86=y
CONFIG_TARGET_x86_64=y
CONFIG_ALL_NONSHARED=n
CONFIG_ALL_KMODS=n
CONFIG_ALL=n
CONFIG_PACKAGE_capwap-wtp=m
EOF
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
