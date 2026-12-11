#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# shellcheck source=../toolchain/versions.env
source "$ROOT/toolchain/versions.env"

export PATH="$ROOT/.toolchain/venv/bin:$PATH"
export ZEPHYR_TOOLCHAIN_VARIANT="zephyr"
export ZEPHYR_SDK_INSTALL_DIR="$ROOT/.toolchain/zephyr-sdk-${ZEPHYR_SDK_VERSION}"

if [ ! -x "$ROOT/.toolchain/venv/bin/west" ] || [ ! -d "$ZEPHYR_SDK_INSTALL_DIR/arm-zephyr-eabi" ]; then
    echo "Local toolchain not found in $ROOT/.toolchain" >&2
    exit 1
fi

TARGET="${1:-left}"
TIMESTAMP="${TIMESTAMP:-$(date -u +"%Y%m%d%H%M")}"
COMMIT="${COMMIT:-$(git rev-parse --short HEAD 2>/dev/null || echo xxxxxx)}"

cleanup() {
    git checkout -- config/version.dtsi >/dev/null 2>&1 || true
}
trap cleanup EXIT

mkdir -p firmware

build_left() {
    bin/get_version_local.sh clique >/dev/null
    west build -s zmk/app -d build/left -b adv360_left -S studio-rpc-usb-uart -- \
        -DZMK_CONFIG="$ROOT/config" -DCONFIG_ZMK_STUDIO=y
    local out="firmware/${TIMESTAMP}-${COMMIT}-left-clique.uf2"
    cp build/left/zephyr/zmk.uf2 "$out"
    echo "Built: $ROOT/$out"
}

build_right() {
    bin/get_version_local.sh clique >/dev/null
    west build -s zmk/app -d build/right -b adv360_right -- \
        -DZMK_CONFIG="$ROOT/config"
    local out="firmware/${TIMESTAMP}-${COMMIT}-right-clique.uf2"
    cp build/right/zephyr/zmk.uf2 "$out"
    echo "Built: $ROOT/$out"
}

build_reset() {
    west build -s zmk/app -d build/reset -b adv360_left -- \
        -DSHIELD=settings_reset -DZMK_CONFIG="$ROOT/config"
    local out="firmware/${TIMESTAMP}-${COMMIT}-settings-reset.uf2"
    cp build/reset/zephyr/zmk.uf2 "$out"
    echo "Built: $ROOT/$out"
}

case "$TARGET" in
    left)
        build_left
        ;;
    right)
        build_right
        ;;
    all)
        build_left
        build_right
        ;;
    reset)
        build_reset
        ;;
    *)
        echo "Usage: $0 [left|right|all|reset]" >&2
        exit 2
        ;;
esac
