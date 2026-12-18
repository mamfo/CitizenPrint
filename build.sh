#!/bin/bash
#
# Compila a app CitizenPrint e cria dist/CitizenPrint.app
#
# Uso: ./build.sh          (universal: Apple Silicon + Intel, se o SDK permitir)
#      ./build.sh --native (apenas a arquitectura deste Mac, mais rápido)
#
# Variáveis opcionais (usadas pelo CI e por testes de actualização):
#   VERSION=1.2.0  BUILD=5  BUNDLE_ID=pt.citizenprint.app  FEED_URL=https://…
#
set -euo pipefail

cd "$(dirname "$0")"
ROOT="$(pwd)"
APP_NAME="CitizenPrint"
MIN_MACOS="14.0"
BUNDLE_ID="${BUNDLE_ID:-pt.citizenprint.app}"
FEED_URL="${FEED_URL:-https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml}"
SPARKLE_VERSION="2.11.0"
SOURCES_DIR="$ROOT/CitizenPrint/Sources"
RESOURCES_DIR="$ROOT/CitizenPrint/Resources"
BUILD_DIR="$ROOT/build"
DIST_DIR="$ROOT/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"

if [ ! -f "$ROOT/version.env" ]; then
  echo "erro: falta o ficheiro version.env na raiz do projecto" >&2
  exit 1
fi
FILE_VERSION="$(grep -E '^VERSION=' "$ROOT/version.env" | head -n 1 | cut -d= -f2- | tr -d '[:space:]')"
FILE_BUILD="$(grep -E '^BUILD=' "$ROOT/version.env" | head -n 1 | cut -d= -f2- | tr -d '[:space:]')"
VERSION="${VERSION:-$FILE_VERSION}"
BUILD="${BUILD:-$FILE_BUILD}"
if [ -z "$VERSION" ] || [ -z "$BUILD" ]; then
  echo "erro: version.env tem de definir VERSION e BUILD" >&2
  exit 1
fi

mkdir -p "$BUILD_DIR" "$DIST_DIR"

# --- Sparkle (actualizações automáticas) --------------------------------------
SPARKLE_DIR="$ROOT/vendor/Sparkle-$SPARKLE_VERSION"
if [ ! -d "$SPARKLE_DIR/Sparkle.framework" ] || [ ! -x "$SPARKLE_DIR/bin/generate_appcast" ]; then
  SPARKLE_VERSION="$SPARKLE_VERSION" "$ROOT/Scripts/fetch_sparkle.sh"
fi

# --- Sources -------------------------------------------------------------------
shopt -s nullglob
SOURCES=("$SOURCES_DIR"/*.swift)
if [ ${#SOURCES[@]} -eq 0 ]; then
  echo "erro: não foram encontrados ficheiros Swift em $SOURCES_DIR" >&2
  exit 1
fi

# --- Architecture(s) -------------------------------------------------------------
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
  OUT="$BUILD_DIR/$APP_NAME-$ARCH"
  echo "→ A compilar $APP_NAME $VERSION ($BUILD) para ${ARCH}…"
  if ! xcrun --sdk macosx swiftc \
      -O -whole-module-optimization \
      -swift-version 5 \
      -parse-as-library \
      -target "$ARCH-apple-macos$MIN_MACOS" \
      -F "$SPARKLE_DIR" -framework Sparkle \
      -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
      -framework AppKit -framework SwiftUI -framework CoreGraphics -framework ImageIO -framework UniformTypeIdentifiers -framework CryptoKit -framework IOKit \
      -o "$OUT" \
      "${SOURCES[@]}" 2> "$BUILD_DIR/compile-$ARCH.log"; then
    echo "falhou a compilação para $ARCH:" >&2
    tail -n 40 "$BUILD_DIR/compile-$ARCH.log" >&2
    exit 1
  fi
  if [ -s "$BUILD_DIR/compile-$ARCH.log" ]; then
    echo "  avisos de compilação ($ARCH): $(grep -c 'warning:' "$BUILD_DIR/compile-$ARCH.log" || true)"
  fi
  BINARIES+=("$OUT")
done

# --- Bundle ------------------------------------------------------------------
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$APP_BUNDLE/Contents/Frameworks"

if [ ${#BINARIES[@]} -gt 1 ]; then
  lipo -create "${BINARIES[@]}" -output "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
else
  cp "${BINARIES[0]}" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
fi
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

cp "$RESOURCES_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
printf 'APPL????' > "$APP_BUNDLE/Contents/PkgInfo"

# Sparkle.framework (com symlinks e assinatura originais preservados)
ditto "$SPARKLE_DIR/Sparkle.framework" "$APP_BUNDLE/Contents/Frameworks/Sparkle.framework"

if [ -f "$RESOURCES_DIR/AppIcon.icns" ]; then
  cp "$RESOURCES_DIR/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

# Versão, build, identificador e feed de actualizações
/usr/libexec/PlistBuddy \
  -c "Set :CFBundleShortVersionString $VERSION" \
  -c "Set :CFBundleVersion $BUILD" \
  -c "Set :CFBundleIdentifier $BUNDLE_ID" \
  -c "Set :SUFeedURL $FEED_URL" \
  "$APP_BUNDLE/Contents/Info.plist"

# --- Assinatura (ad-hoc; o Sparkle.framework mantém a assinatura original) -----
codesign --force --sign - "$APP_BUNDLE" >/dev/null 2>&1 || {
  echo "aviso: não foi possível assinar a app (codesign)." >&2
}
if ! codesign --verify --deep --strict "$APP_BUNDLE" >/dev/null 2>&1; then
  echo "aviso: a verificação da assinatura falhou." >&2
fi

echo "✔ App criada em: $APP_BUNDLE  (versão $VERSION, build $BUILD)"
lipo -archs "$APP_BUNDLE/Contents/MacOS/$APP_NAME" | sed 's/^/  arquiteturas: /'
