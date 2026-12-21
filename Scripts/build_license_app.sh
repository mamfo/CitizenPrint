#!/bin/bash
#
# Compila a app «FotoPrint Licenças» (gerador/registo de licenças) em dist/.
#   ./Scripts/build_license_app.sh            # universal (arm64 + x86_64)
#   ./Scripts/build_license_app.sh --native   # só a arquitectura deste Mac
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP_NAME="FotoPrint Licenças"
EXEC_NAME="FotoPrintLicencas"
VERSION="1.2"
BUILD="3"
MIN_MACOS="14.0"
SRC="$ROOT/LicenseManagerApp/Sources"
RES="$ROOT/LicenseManagerApp/Resources"
BUILD_DIR="$ROOT/build/license-app"
DIST_DIR="$ROOT/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"

mkdir -p "$BUILD_DIR" "$DIST_DIR"

HOST_ARCH="$(uname -m)"
if [ "${1:-}" = "--native" ]; then
  ARCHS=("$HOST_ARCH")
elif [ "$HOST_ARCH" = "arm64" ]; then
  ARCHS=("arm64" "x86_64")
else
  ARCHS=("x86_64" "arm64")
fi

BINARIES=()
for ARCH in "${ARCHS[@]}"; do
  OUT="$BUILD_DIR/$EXEC_NAME-$ARCH"
  echo "→ A compilar $APP_NAME para ${ARCH}…"
  if ! xcrun --sdk macosx swiftc \
      -O -swift-version 5 \
      -parse-as-library \
      -target "$ARCH-apple-macos$MIN_MACOS" \
      -framework SwiftUI -framework AppKit -framework CryptoKit -framework UniformTypeIdentifiers \
      -o "$OUT" \
      "$ROOT/CitizenPrint/Sources/LicenseCore.swift" \
      "$SRC/LicenseAdminModel.swift" \
      "$SRC/LicenseAdminApp.swift" 2> "$BUILD_DIR/compile-$ARCH.log"; then
    echo "falhou a compilação para $ARCH:" >&2
    tail -n 40 "$BUILD_DIR/compile-$ARCH.log" >&2
    exit 1
  fi
  if [ -s "$BUILD_DIR/compile-$ARCH.log" ]; then
    echo "  avisos de compilação ($ARCH): $(grep -c 'warning:' "$BUILD_DIR/compile-$ARCH.log" || true)"
  fi
  BINARIES+=("$OUT")
done

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
if [ ${#BINARIES[@]} -gt 1 ]; then
  lipo -create "${BINARIES[@]}" -output "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
else
  cp "${BINARIES[0]}" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
fi
chmod +x "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
cp "$RES/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"
if [ -f "$RES/AppIcon.icns" ]; then
  cp "$RES/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
elif [ -f "$ROOT/CitizenPrint/Resources/AppIcon.icns" ]; then
  cp "$ROOT/CitizenPrint/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

/usr/libexec/PlistBuddy \
  -c "Set :CFBundleShortVersionString $VERSION" \
  -c "Set :CFBundleVersion $BUILD" \
  "$APP_BUNDLE/Contents/Info.plist"

codesign --force --sign - "$APP_BUNDLE" >/dev/null 2>&1 || echo "aviso: não foi possível assinar a app." >&2
if ! codesign --verify --deep --strict "$APP_BUNDLE" >/dev/null 2>&1; then
  echo "aviso: a verificação da assinatura falhou." >&2
fi

echo "✔ App criada em: $APP_BUNDLE"
lipo -archs "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME" | sed 's/^/  arquiteturas: /'
