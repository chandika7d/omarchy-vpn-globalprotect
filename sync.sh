#!/usr/bin/env bash
# sync.sh — untuk maintainer: menarik ulang salinan dari mesin pengembang ke dalam repo.
# Sumber kebenaran di mesin pengembang: ~/.config/globalprotect, ~/.local/bin/globalprotect,
# dan widget di ~/.config/omarchy/plugins/chandika.globalprotect.
# TIDAK pernah menyalin .env. Jalankan `git diff` setelah ini untuk memastikan tidak ada rahasia.
set -euo pipefail

VPN=globalprotect
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN="$HOME/.config/omarchy/plugins/chandika.$VPN"

rsync -a --delete --exclude .env --exclude 'config.bak.*' --exclude README.md --exclude __pycache__ \
  --exclude .gitignore "$HOME/.config/$VPN/" "$SRC/files/config/"
cp -a "$HOME/.local/bin/$VPN" "$SRC/files/bin/$VPN"

for f in manifest.json BarWidget.qml i18n preview.png .qmllint.ini lint.sh; do
  rm -rf "$SRC/$f"
  cp -a "$PLUGIN/$f" "$SRC/"
done

echo "Tersinkron. Cek: git -C '$SRC' status --short && git -C '$SRC' diff"
