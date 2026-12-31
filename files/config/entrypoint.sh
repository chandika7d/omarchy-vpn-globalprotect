#!/bin/sh
# Entrypoint container GlobalProtect: jalankan gpclient connect dengan kredensial dari env.
# Password dikirim lewat stdin (--passwd-on-stdin) supaya tidak muncul di daftar proses.
set -eu

: "${GP_PORTAL:?GP_PORTAL (alamat portal/gateway) wajib}"
: "${GP_USER:?GP_USER wajib}"

IFACE="${GP_IFACE:-tun0}"
OPTS="-u $GP_USER --auto-gateway --cookie-cache --disable-ipv6 -i $IFACE"
[ "${GP_HIP:-0}" = "1" ] && OPTS="$OPTS --hip"
[ -n "${GP_EXTRA_OPTS:-}" ] && OPTS="$OPTS $GP_EXTRA_OPTS"

# Lock gpclient (/var/run/gpclient.lock) tertinggal di writable layer container kalau container di-stop saat
# gpclient masih jalan → start berikutnya gagal "Another instance of the client is already running".
rm -f /var/run/gpclient.lock /run/gpclient.lock 2>/dev/null || true

echo "[entrypoint] gpclient connect $GP_PORTAL $OPTS --passwd-on-stdin (password via stdin)"
printf '%s\n' "${GP_PASSWORD:-}" | gpclient connect "$GP_PORTAL" $OPTS --passwd-on-stdin
