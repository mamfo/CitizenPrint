#!/bin/bash
# Compila e corre os testes do motor de composição (sem interface gráfica).
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"
SRC="$ROOT/CitizenPrint/Sources"
mkdir -p "$ROOT/build"
swiftc -O -swift-version 5 -parse-as-library \
  -target "$(uname -m)-apple-macos14.0" \
  -framework AppKit -framework CoreGraphics -framework ImageIO -framework UniformTypeIdentifiers -framework ApplicationServices -framework CryptoKit \
  -o "$ROOT/build/render_tests" \
  "$SRC/Models.swift" "$SRC/PhotoLoader.swift" "$SRC/SheetRenderer.swift" "$SRC/DemoSheetRenderer.swift" "$SRC/PDFExporter.swift" "$SRC/PrintController.swift" \
  "$SRC/PhotoNumbering.swift" "$SRC/EventModels.swift" "$SRC/LicenseCore.swift" \
  "$ROOT/Tests/render_tests.swift" 2> "$ROOT/build/tests-compile.log" || {
    echo "Erro a compilar os testes:"; tail -n 30 "$ROOT/build/tests-compile.log"; exit 1;
  }
if grep -q "warning:" "$ROOT/build/tests-compile.log"; then
  grep "warning:" "$ROOT/build/tests-compile.log" | head -n 10
fi
"$ROOT/build/render_tests"
