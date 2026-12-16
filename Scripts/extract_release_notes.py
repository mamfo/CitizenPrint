#!/usr/bin/env python3
"""Extrai do CHANGELOG.md a secção de notas de uma versão.

Uso: extract_release_notes.py <versão> <CHANGELOG.md> <saída.md>
"""
import re
import sys


def main() -> int:
    if len(sys.argv) != 4:
        print("uso: extract_release_notes.py <versão> <CHANGELOG.md> <saída.md>", file=sys.stderr)
        return 2
    version, changelog_path, output_path = sys.argv[1:4]
    with open(changelog_path, encoding="utf-8") as handle:
        text = handle.read()

    pattern = re.compile(
        rf"^## \[?{re.escape(version)}\]?[^\n]*\n(.*?)(?=^## |\Z)",
        re.MULTILINE | re.DOTALL,
    )
    match = pattern.search(text)
    if not match:
        print(f"erro: secção '## [{version}]' não encontrada em {changelog_path}", file=sys.stderr)
        return 1

    notes = match.group(1).strip()
    if not notes:
        print(f"erro: a secção da versão {version} está vazia", file=sys.stderr)
        return 1

    with open(output_path, "w", encoding="utf-8") as handle:
        handle.write(notes + "\n")
    print(f"Notas da versão {version} escritas em {output_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
