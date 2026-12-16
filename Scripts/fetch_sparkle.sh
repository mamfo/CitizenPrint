#!/bin/bash
#
# Descarrega o Sparkle (framework de actualizações automáticas) para vendor/.
# Versão e checksum fixos para compilações reprodutíveis.
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SPARKLE_VERSION="${SPARKLE_VERSION:-2.11.0}"
SPARKLE_SHA256="34940e60a4f8a0b1c3bcbb8a6ecc15a0708b55d0b667e9a3bfc732df354bb89e"
DEST="$ROOT/vendor/Sparkle-$SPARKLE_VERSION"

if [ -d "$DEST/Sparkle.framework" ] && [ -x "$DEST/bin/generate_appcast" ]; then
  exit 0
fi

mkdir -p "$ROOT/vendor/cache"
ARCHIVE="$ROOT/vendor/cache/Sparkle-$SPARKLE_VERSION.tar.xz"

if [ ! -f "$ARCHIVE" ]; then
  echo "→ A descarregar Sparkle ${SPARKLE_VERSION}…"
  curl -fsSL --retry 3 -o "$ARCHIVE.part" \
    "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz"
  mv "$ARCHIVE.part" "$ARCHIVE"
fi

echo "$SPARKLE_SHA256  $ARCHIVE" | shasum -a 256 -c - >/dev/null

STAGE="$ROOT/vendor/.sparkle-stage-$SPARKLE_VERSION"
rm -rf "$STAGE" "$DEST"
mkdir -p "$STAGE"
tar -xf "$ARCHIVE" -C "$STAGE"

mkdir -p "$DEST"
mv "$STAGE/Sparkle.framework" "$DEST/"
mv "$STAGE/bin" "$DEST/"
[ -f "$STAGE/LICENSE" ] && mv "$STAGE/LICENSE" "$DEST/"
[ -f "$STAGE/CHANGELOG" ] && mv "$STAGE/CHANGELOG" "$DEST/"
rm -rf "$STAGE"

echo "✔ Sparkle $SPARKLE_VERSION pronto em vendor/Sparkle-$SPARKLE_VERSION"
