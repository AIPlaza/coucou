#!/usr/bin/env bash
# render-yaki-a2ui.sh — draw the A2UI test screen to PNG (scale 2), and measure what A2UI weighs.
# Usage: bash scripts/render-yaki-a2ui.sh [output_dir]   (default: yaki-a2ui)
# Writes pantalla_a2ui.png (valid screen), pantalla_sin_noticias.png (fallback) and peso.txt.
# Needs Xcode (A2UI's SwiftUI pieces use Xcode's macros). Runs in CI (yaki.yml).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-yaki-a2ui}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd yaki/a2ui-prueba
FIX="Tests/YakiPantallaTests/Fixtures"

echo "Building (release)..."
START=$(date +%s)
swift build -c release --product YakiPantallaRender
swift build -c release --product YakiPesoSin
END=$(date +%s)
BIN="$(swift build -c release --show-bin-path)"

echo "Rendering..."
"$BIN/YakiPantallaRender" "$FIX/a_valida.json" "$OUT/pantalla_a2ui.png"
"$BIN/YakiPantallaRender" "$FIX/b_rota.json" "$OUT/pantalla_sin_noticias.png"
"$BIN/YakiPesoSin" "$OUT/sin_a2ui.png"
file "$OUT/pantalla_a2ui.png" "$OUT/pantalla_sin_noticias.png"

# Size: the same small drawing tool with A2UI (binary + resource bundles) and without it.
# Raw = as swift build leaves it (with debug symbols). Stripped = what ships in a release app.
# The 5 MB check uses the stripped size; both are written down.
STRIP_DIR="$(mktemp -d)"
cp "$BIN/YakiPantallaRender" "$BIN/YakiPesoSin" "$STRIP_DIR/"
strip "$STRIP_DIR/YakiPantallaRender" "$STRIP_DIR/YakiPesoSin"
RAW_CON_KB=$(du -k "$BIN/YakiPantallaRender" | cut -f1)
RAW_SIN_KB=$(du -k "$BIN/YakiPesoSin" | cut -f1)
CON_KB=$(du -k "$STRIP_DIR/YakiPantallaRender" | cut -f1)
BUNDLES_KB=0
for b in "$BIN"/*.bundle "$BIN"/*.resources; do
    [ -e "$b" ] || continue
    case "$(basename "$b")" in YakiA2UIPrueba*) continue ;; esac
    BUNDLES_KB=$((BUNDLES_KB + $(du -sk "$b" | cut -f1)))
done
SIN_KB=$(du -k "$STRIP_DIR/YakiPesoSin" | cut -f1)
DIFF_KB=$((CON_KB + BUNDLES_KB - SIN_KB))
{
    echo "swift build -c release ($(swift --version 2>&1 | head -1))"
    echo "build_seconds=$((END - START))"
    echo "sin_strip: con_a2ui_binary_kb=$RAW_CON_KB sin_a2ui_binary_kb=$RAW_SIN_KB diferencia_kb=$((RAW_CON_KB + BUNDLES_KB - RAW_SIN_KB))"
    echo "con_strip (lo que se entrega):"
    echo "con_a2ui_binary_kb=$CON_KB"
    echo "con_a2ui_bundles_kb=$BUNDLES_KB"
    echo "sin_a2ui_binary_kb=$SIN_KB"
    echo "diferencia_kb=$DIFF_KB"
    if [ "$DIFF_KB" -lt 5120 ]; then echo "PESO OK: A2UI suma menos de 5 MB"; else echo "PESO FALLA: A2UI suma 5 MB o mas"; fi
} | tee "$OUT/peso.txt"
rm -rf "$STRIP_DIR"
grep -q "PESO OK" "$OUT/peso.txt"
