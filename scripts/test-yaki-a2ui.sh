#!/usr/bin/env bash
# Tests for the yAkI screen reader built on A2UI (yaki/a2ui-prueba). Prints ALL PASS.
# Seven required cases: a valid screen, then six that must show only "Hoy no tengo noticias".
set -euo pipefail
cd "$(dirname "$0")/../yaki/a2ui-prueba"
EXTRA=()
# On a Mac with Command Line Tools only (no Xcode), Swift Testing lives in its own folder.
DEV_DIR="$(xcode-select -p 2>/dev/null || true)"
if [[ "$DEV_DIR" == *CommandLineTools* ]]; then
    D="$DEV_DIR/Library/Developer"
    EXTRA=(-Xswiftc "-F$D/Frameworks" -Xlinker -rpath -Xlinker "$D/Frameworks" -Xlinker -rpath -Xlinker "$D/usr/lib")
fi
# Build only the reader and its tests (the drawing part needs Xcode; render-yaki-a2ui.sh covers it).
swift build --product YakiA2UIPruebaPackageTests ${EXTRA[@]+"${EXTRA[@]}"}
LOG="$(mktemp "${TMPDIR:-/tmp}/yaki-a2ui-test.XXXXXX")"
trap 'rm -f "$LOG"' EXIT
swift test --skip-build ${EXTRA[@]+"${EXTRA[@]}"} 2>&1 | tee "$LOG"
for c in a_valida b_rota c_vacia d_demasiado_grande e_pieza_fuera_de_lista f_texto_con_enlace g_pieza_con_accion; do
    grep -q "^PASS $c " "$LOG" || { echo "FAIL: case $c did not pass"; exit 1; }
done
echo "ALL PASS (7 required cases, plus extra checks)"
