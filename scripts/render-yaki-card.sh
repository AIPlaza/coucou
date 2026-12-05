#!/usr/bin/env bash
# render-yaki-card.sh — draw the yAkI notice card (bear + three lines) to a PNG.
# Usage: bash scripts/render-yaki-card.sh [output.png]   (default: yaki-card.png)
# Also writes <output>-fallback.png with "Hoy no tengo noticias". Runs in CI (yaki.yml).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-yaki-card.png}"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/yaki-card.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT
echo "Compiling card renderer..."
swiftc -swift-version 6 -parse-as-library \
    -sdk "$SDK" \
    -target "$(uname -m)-apple-macosx15.0" \
    NotchBuddy/Sources/CoucouKit/YakiAviso.swift \
    NotchBuddy/Sources/App/YakiBearView.swift \
    scripts/RenderYakiCard.swift \
    -framework AppKit -framework SwiftUI \
    -o "$BUILD_DIR/render-yaki-card"
echo "Rendering..."
"$BUILD_DIR/render-yaki-card" "$OUT"
