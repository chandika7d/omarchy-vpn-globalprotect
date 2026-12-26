#!/bin/bash
# setup-root.sh (GlobalProtect) — bagian yang butuh root, dijalankan SEKALI lewat `globalprotect setup` (sudo/pkexec).
# Sama dengan EasyConnect kecuali: helper diambil dari ~/.config/globalprotect dan TIDAK menarik image
# (image lokal dibuat sendiri oleh `globalprotect start` / `globalprotect build`).
# Argumen 1 = user yang dipakai sehari-hari.
set -euo pipefail

TARGET_USER="${1:-${SUDO_USER:-}}"
[[ -n $TARGET_USER ]] || { echo "User target tidak diketahui (beri nama user sebagai argumen 1)." >&2; exit 1; }
id "$TARGET_USER" >/dev/null || { echo "User $TARGET_USER tidak ada." >&2; exit 1; }
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
DIR="$HOME_DIR/.config/globalprotect"
SRC_HELPER="$DIR/easyconnect-sync"
[[ -f $SRC_HELPER ]] || { echo "Helper tidak ditemukan: $SRC_HELPER" >&2; exit 1; }
export PATH="/usr/share/omarchy/bin:/usr/sbin:/usr/bin:/sbin:/bin"

echo "→ Grup docker untuk $TARGET_USER (sudoless Docker — setara akses root, ini konsekuensinya)"
if id -nG "$TARGET_USER" | grep -qw docker; then
  echo "  sudah anggota grup docker"
else
  usermod -aG docker "$TARGET_USER"
fi
command -v omarchy-state >/dev/null && omarchy-state set reboot-required || true

echo "→ Memasang helper /usr/local/bin/easyconnect-sync (root:root 0755)"
install -o root -g root -m 0755 "$SRC_HELPER" /usr/local/bin/easyconnect-sync

echo "→ Aturan sudoers NOPASSWD khusus helper (divalidasi visudo dulu)"
tmp=$(mktemp)
printf '%s ALL=(root) NOPASSWD: /usr/local/bin/easyconnect-sync\n' "$TARGET_USER" > "$tmp"
chmod 0440 "$tmp"
visudo -cf "$tmp"
install -o root -g root -m 0440 "$tmp" /etc/sudoers.d/easyconnect
rm -f "$tmp"

cat <<EOF

Selesai.
  • REBOOT dulu sekali agar grup docker aktif (sesi baru saja membaca grup).
  • Lalu:  globalprotect start   (build image ±1 menit saat pertama kali, lalu login otomatis)
  • Status: globalprotect status   |  Route/DNS: globalprotect sync   |  Log: globalprotect log
EOF
