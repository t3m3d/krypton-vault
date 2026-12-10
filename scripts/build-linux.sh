#!/usr/bin/env bash
set -euo pipefail

VAULT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LANG_ROOT="$(cd "${KRYPTON_LANG_ROOT:-"$VAULT_ROOT/../krypton"}" && pwd)"
COMPILER="$LANG_ROOT/compiler/linux_aarch64"
FRONTEND="$COMPILER/kcc-aarch64"
ELF_HOST="$COMPILER/elf_host"
if [[ "$(uname -s):$(uname -m)" != Linux:aarch64 || ! -x "$FRONTEND" || ! -x "$ELF_HOST" ]]; then
  echo "An AArch64 Linux host and the Krypton AArch64 frontend and ELF host are required." >&2
  exit 1
fi

BUILD_ROOT="$(mktemp -d)"
trap 'rm -rf "$BUILD_ROOT"' EXIT
mkdir "$BUILD_ROOT/stdlib"
ln -s "$LANG_ROOT/headers" "$BUILD_ROOT/headers"
for module in "$LANG_ROOT"/stdlib/*; do
  ln -s "$module" "$BUILD_ROOT/stdlib/"
done
for module in vault_format vault_model; do
  ln -sf "$VAULT_ROOT/stdlib/$module.k" "$BUILD_ROOT/stdlib/$module.k"
done

DESTINATION="${1:-$VAULT_ROOT/dist/krypton-vault-linux-aarch64}"
KRYPTON_ROOT="$BUILD_ROOT" "$FRONTEND" --ir "$VAULT_ROOT/app/krypton_vault_linux.k" > "$BUILD_ROOT/vault.kir"
"$ELF_HOST" "$BUILD_ROOT/vault.kir" "$BUILD_ROOT/krypton-vault"
chmod +x "$BUILD_ROOT/krypton-vault"
"$BUILD_ROOT/krypton-vault" --smoke
mkdir -p "$(dirname "$DESTINATION")"
install -m 755 "$BUILD_ROOT/krypton-vault" "$DESTINATION"
echo "built $DESTINATION"
