#!/usr/bin/env bash
# Tests for the yAkI tower notice reader (YakiAviso). Prints ALL PASS.
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/yaki-aviso.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
swiftc -swift-version 6 NotchBuddy/Sources/CoucouKit/YakiAviso.swift \
    tests/YakiAvisoTests.swift -o "$TEST_DIR/yaki-aviso-tests"
"$TEST_DIR/yaki-aviso-tests"
