#!/bin/bash
#
# Utilitário de licenças do CitizenPrint.
#
# Uso:
#   Scripts/license.sh keygen [--force]
#   Scripts/license.sh issue --name "Titular" (--mac "SERIAL" | --this-mac) [--serial CP-2026-0001] [--days 365] [--token-only]
#   Scripts/license.sh inspect "<codigo>"
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
BIN="$ROOT/build/license-tool"
SRC_CORE="$ROOT/CitizenPrint/Sources/LicenseCore.swift"
SRC_TOOL="$ROOT/Scripts/license_tool.swift"

mkdir -p "$ROOT/build"

if [ ! -x "$BIN" ] || [ "$SRC_CORE" -nt "$BIN" ] || [ "$SRC_TOOL" -nt "$BIN" ]; then
  xcrun --sdk macosx swiftc -O -swift-version 5 -parse-as-library \
    -target "$(uname -m)-apple-macos14.0" \
    -framework CryptoKit -framework IOKit \
    -o "$BIN" "$SRC_CORE" "$SRC_TOOL"
fi

exec "$BIN" "$@"
