#!/usr/bin/env bash
# Installs my-rex-theme: zsh config, bundled plugins, starship prompt, Rex keys.
# Safe to run again.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
REX_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rex"

echo "==> Plugins (git submodules)"
git -C "$DIR" submodule update --init --recursive

echo "==> Tools"
if command -v brew >/dev/null; then
  for pkg in starship fzf; do
    command -v "$pkg" >/dev/null || brew install "$pkg"
  done
else
  echo "    Homebrew not found: install starship and fzf yourself."
fi

echo "==> ~/.zshrc"
touch "$ZSHRC"
cp "$ZSHRC" "$ZSHRC.bak.my-rex-theme"
# Drop an older copy of this block, and the earlier inline "warp-like shell" block.
perl -0pi -e 's/\n?# >>> (my-rex-theme|warp-like shell) >>>.*?# <<< \1 <<<\n?/\n/gs' "$ZSHRC"
cat >>"$ZSHRC" <<EOF
# >>> my-rex-theme >>>
source "$DIR/zsh/rex-theme.zsh"
# <<< my-rex-theme <<<
EOF
echo "    backup: $ZSHRC.bak.my-rex-theme"

echo "==> Rex keys"
mkdir -p "$REX_DIR"
ln -sf "$DIR/rex/my-rex-theme.lua" "$REX_DIR/my-rex-theme.lua"
touch "$REX_DIR/init.lua"
grep -q 'require("my-rex-theme")' "$REX_DIR/init.lua" ||
  printf '\nrequire("my-rex-theme")\n' >>"$REX_DIR/init.lua"
command -v rex >/dev/null && rex config reload || true

echo "Done. Open a new tab (or run: exec zsh)."
