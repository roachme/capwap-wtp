#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WTP_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
SDK_IMAGE="${SDK_IMAGE:-openwrt/sdk:x86-64-23.05.5}"
IMAGE_TAG="${SDK_IMAGE##*:}"
CONTAINER_NAME="wtp-sdk-${IMAGE_TAG//[:\/]/-}"
CACHE_DIR="${SCRIPT_DIR}/.cache/${IMAGE_TAG}"
OUT_DIR="${SCRIPT_DIR}/bin"

mkdir -p "${OUT_DIR}" "${CACHE_DIR}/dl" "${CACHE_DIR}/feeds"

if ! docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
  echo "==> Creating persistent SDK container (${CONTAINER_NAME})..."
  docker run -d \
    --name "${CONTAINER_NAME}" \
    --user "$(id -u):$(id -g)" \
    -v "${WTP_DIR}:/src/wtp:ro" \
    -v "${SCRIPT_DIR}/feed/capwap-wtp:/builder/package/capwap-wtp:ro" \
    -v "${OUT_DIR}:/out" \
    -v "${CACHE_DIR}/dl:/builder/dl" \
    -v "${CACHE_DIR}/feeds:/builder/feeds" \
    "${SDK_IMAGE}" \
    sleep infinity >/dev/null

  echo "==> First-time setup (runs once)..."
  docker exec "${CONTAINER_NAME}" bash -c '
    set -euo pipefail
    [ -f feeds.conf ] || cp feeds.conf.default feeds.conf
    if [ ! -d "feeds/base" ]; then
      ./scripts/feeds update base
    fi
    # Install ONLY libpcap (do NOT install all feeds — that adds 1,500 packages to scan)
    ./scripts/feeds install -p base libpcap
    cat <<EOF > .config
CONFIG_ALL_NONSHARED=n
CONFIG_ALL_KMODS=n
CONFIG_ALL=n
CONFIG_PACKAGE_capwap-wtp=m
EOF
    make defconfig
    make -j$(nproc) package/libpcap/compile V=s
    make -j$(nproc) package/capwap-wtp/compile V=s
  '
else
  docker start "${CONTAINER_NAME}" >/dev/null
  echo "==> Fast incremental build (~2s)..."
  docker exec "${CONTAINER_NAME}" bash -c '
    set -euo pipefail
    PKG_DIR=$(echo build_dir/target-*/capwap-wtp-*)
    cp -ru /src/wtp/src /src/wtp/common /src/wtp/libcapwap /src/wtp/config /src/wtp/Makefile "$PKG_DIR/"
    rm -f "$PKG_DIR/.built" "$PKG_DIR/.pkgdir/capwap-wtp.installed"
    make -j$(nproc) package/capwap-wtp/install V=s
  '
fi

docker exec "${CONTAINER_NAME}" bash -c '
  rm -f /out/capwap-wtp*.ipk
  find bin/packages -name "capwap-wtp*.ipk" -exec cp -v {} /out/ \;
'

echo "==> Done:"
ls -lh "${OUT_DIR}"
