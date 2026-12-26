#!/usr/bin/env bash
# install.sh — memasang CLI dan file config untuk GlobalProtect VPN (gpclient dalam Docker) di Omarchy.
#
# Tanpa root. Aman dijalankan berulang kali. TIDAK pernah menyentuh .env yang sudah ada.
# Bagian yang butuh root (grup docker, helper, sudoers) dijalankan terpisah:
#   globalprotect setup
# Image Docker dibuat sendiri oleh `globalprotect start` saat pertama kali (butuh Docker tanpa sudo).
set -euo pipefail

VPN=globalprotect
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="$HOME/.config/$VPN"
BIN="$HOME/.local/bin"
CONFIG_FILES=(config .env.example compose.yaml Dockerfile entrypoint.sh dns-probe.py
              route-parse.py status-json.py easyconnect-sync setup-root.sh)

[[ -d $SRC/files ]] || { echo "Folder files/ tidak ditemukan — jalankan dari salinan repo yang lengkap." >&2; exit 1; }
mkdir -p "$CFG" "$BIN"

# config lokal yang berbeda tidak ditimpa tanpa jejak
if [[ -f $CFG/config ]] && ! cmp -s "$SRC/files/config/config" "$CFG/config"; then
  bak="$CFG/config.bak.$(date +%Y%m%d-%H%M%S)"
  cp "$CFG/config" "$bak"
  echo "• config lokal berbeda dari repo → backup dibuat: $bak"
fi

for f in "${CONFIG_FILES[@]}"; do
  cp "$SRC/files/config/$f" "$CFG/$f"
done
chmod 755 "$CFG"/{easyconnect-sync,setup-root.sh,entrypoint.sh,route-parse.py,status-json.py,dns-probe.py}

install -m 755 "$SRC/files/bin/$VPN" "$BIN/$VPN"

cp "$SRC/README.md" "$CFG/README.md"

if [[ ! -f $CFG/.env ]]; then
  cp "$SRC/files/config/.env.example" "$CFG/.env"
  chmod 600 "$CFG/.env"
  echo "• Dibuat $CFG/.env dari .env.example (chmod 600) — BELUM diisi."
fi

cat <<EOF

Terpasang: $BIN/$VPN, $CFG/.

Langkah berikutnya:
  1. $VPN edit        isi GP_PORTAL, GP_USER, GP_PASSWORD  (dan GP_DOMAINS bila server tidak mengirim search-domain)
  2. $VPN setup       butuh password admin: grup docker, helper root + sudoers
  3. REBOOT           grup docker baru aktif di sesi baru
  4. $VPN start       build image ±1 menit saat pertama kali → login otomatis → tersambung
     $VPN status

Sudah memasang EasyConnect VPN dari repo yang saya buat? Langkah 2 tetap perlu sekali
(helper-nya sama, sudah terpasang akan dilewati dengan aman).
EOF
