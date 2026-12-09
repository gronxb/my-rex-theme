#!/usr/bin/env bash
# Installs my-rex-theme: the zsh config and the Rex key bindings.
# Pure zsh, nothing downloaded. Safe to run again.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
REX_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rex"

echo "==> ~/.zshrc"
touch "$ZSHRC"
cp "$ZSHRC" "$ZSHRC.bak.my-rex-theme"
# Drop an older copy of this block, and the earlier inline "warp-like shell" block.
perl -0pi -e 's/\n?# >>> (my-rex-theme|warp-like shell) >>>.*?# <<< \1 <<<\n?/\n/gs' "$ZSHRC"
cat >>"$ZSHRC" <<ZSH
# >>> my-rex-theme >>>
source "$DIR/zsh/rex-theme.zsh"
# <<< my-rex-theme <<<
ZSH
echo "    backup: $ZSHRC.bak.my-rex-theme"

echo "==> Rex keys"
mkdir -p "$REX_DIR"
ln -sf "$DIR/rex/my-rex-theme.lua" "$REX_DIR/my-rex-theme.lua"
touch "$REX_DIR/init.lua"
grep -q 'require("my-rex-theme")' "$REX_DIR/init.lua" ||
  printf '\nrequire("my-rex-theme")\n' >>"$REX_DIR/init.lua"
if command -v rex >/dev/null; then rex config reload >/dev/null || true; fi

echo "Done. Open a new tab (or run: exec zsh)."
