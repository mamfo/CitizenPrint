#!/bin/bash
#
# Publica uma nova versão do CitizenPrint.
#
#   1. Actualiza version.env (VERSION + BUILD) e o Info.plist;
#   2. Faz commit e cria a tag anotada vX.Y.Z;
#   3. Envia o commit e a tag para o GitHub.
#
# O push da tag dispara o workflow .github/workflows/release.yml, que compila a app
# universal, corre os testes, gera o appcast assinado (EdDSA) e publica a release
# no GitHub — a partir da qual as apps instaladas se actualizam automaticamente.
#
# Uso: Scripts/release.sh <versão X.Y.Z> ["nota curta"]
# Antes: acrescente a secção '## [X.Y.Z] - AAAA-MM-DD' ao CHANGELOG.md e faça commit.
#
set -euo pipefail
cd "$(dirname "$0")/.."

NEW_VERSION="${1:-}"
NOTE="${2:-}"
if [ -z "$NEW_VERSION" ]; then
  echo "uso: Scripts/release.sh <versão X.Y.Z> [\"nota curta\"]" >&2
  exit 1
fi
if ! [[ "$NEW_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "erro: versão inválida '$NEW_VERSION' (use o formato X.Y.Z)" >&2
  exit 1
fi

CURRENT_VERSION="$(grep -E '^VERSION=' version.env | head -n 1 | cut -d= -f2- | tr -d '[:space:]')"
CURRENT_BUILD="$(grep -E '^BUILD=' version.env | head -n 1 | cut -d= -f2- | tr -d '[:space:]')"
NEW_BUILD=$((CURRENT_BUILD + 1))

if [ "$NEW_VERSION" = "$CURRENT_VERSION" ]; then
  echo "erro: a versão $NEW_VERSION já é a actual (build $CURRENT_BUILD); escolha uma versão maior." >&2
  exit 1
fi
if [ -n "$(git status --porcelain)" ]; then
  echo "erro: existem alterações não confirmadas. Faça commit (incluindo a entrada no CHANGELOG.md) antes de publicar." >&2
  exit 1
fi
if ! grep -q "^## \[$NEW_VERSION\]" CHANGELOG.md; then
  echo "erro: falta a secção '## [$NEW_VERSION] - AAAA-MM-DD' no CHANGELOG.md (com as notas de versão)." >&2
  exit 1
fi
if git rev-parse -q --verify "refs/tags/v$NEW_VERSION" >/dev/null; then
  echo "erro: a tag v$NEW_VERSION já existe." >&2
  exit 1
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"

printf 'VERSION=%s\nBUILD=%s\n' "$NEW_VERSION" "$NEW_BUILD" > version.env
/usr/libexec/PlistBuddy \
  -c "Set :CFBundleShortVersionString $NEW_VERSION" \
  -c "Set :CFBundleVersion $NEW_BUILD" \
  CitizenPrint/Resources/Info.plist

git add version.env CitizenPrint/Resources/Info.plist
if [ -n "$NOTE" ]; then
  git commit -m "Release v$NEW_VERSION" -m "$NOTE"
else
  git commit -m "Release v$NEW_VERSION"
fi

git tag -a "v$NEW_VERSION" -m "CitizenPrint $NEW_VERSION (build $NEW_BUILD)"
git push origin "$BRANCH"
git push origin "v$NEW_VERSION"

echo "✔ Tag v$NEW_VERSION enviada (build $NEW_BUILD)."
echo "  Acompanhe a publicação em: https://github.com/mamfo/CitizenPrint/actions"
echo "  Release ficará em:        https://github.com/mamfo/CitizenPrint/releases/tag/v$NEW_VERSION"
