#!/usr/bin/env bash
# qmllint untuk plugin pihak ketiga.
#
# Quickshell memetakan URI modul "qs.*" ke root shell saat runtime; qmllint tidak
# tahu pemetaan itu, sehingga `qmllint -I "$OMARCHY_PATH/shell" *.qml` saja melaporkan
# "Failed to import qs.Commons/qs.Ui" untuk setiap plugin di luar pohon shell. Skrip ini
# memberi pemetaan lewat symlink di direktori impor sementara, lalu memakai kebijakan
# qmllint milik shell (.qmllint.ini di folder ini — sama yang dipakai CI Omarchy).
set -euo pipefail

OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QMLLINT="$(command -v qmllint || true)"
[[ -n $QMLLINT ]] || QMLLINT=/usr/lib/qt6/bin/qmllint
[[ -x $QMLLINT ]] || { echo "qmllint tidak ditemukan (pacman -Q qt6-declarative)" >&2; exit 2; }

MAP="$(mktemp -d)"
trap 'rm -rf "$MAP"' EXIT
ln -s "$OMARCHY_PATH/shell" "$MAP/qs"

"$QMLLINT" -I "$MAP" -I "$OMARCHY_PATH/shell" "$SRC"/*.qml
echo "qmllint: 0 error, 0 warning ($(basename "$SRC"))"
