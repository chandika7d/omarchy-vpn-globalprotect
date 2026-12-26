#!/usr/bin/env python3
"""Parse /proc/net/route dari container VPN → CIDR yang lewat interface tunnel (tun0).

Pakai: route-parse.py <iface> <container_ip> [--allow-default]   (stdin: isi /proc/net/route)
Print satu CIDR per baris. Yang dilewati: route yang menutupi IP container (jalur host→container), loopback,
multicast, link-local, dan route default/semi-default (prefix 0 atau 1: 0.0.0.0/0, 0.0.0.0/1, 128.0.0.0/1 —
GlobalProtect sering memakai /1 untuk full-tunnel) kecuali --allow-default.

Catatan: /proc/net/route menyimpan alamat & mask dalam little-endian.
"""
import sys


def le_to_str(v):
    return ".".join(str((v >> (8 * i)) & 0xFF) for i in range(4))


def to_int(s):
    o = [int(x) for x in s.split(".")]
    return (o[0] << 24) | (o[1] << 16) | (o[2] << 8) | o[3]


def main():
    if len(sys.argv) < 3:
        sys.exit("pakai: route-parse.py <iface> <container_ip> [--allow-default]")
    iface, cont_ip = sys.argv[1], sys.argv[2]
    allow_default = "--allow-default" in sys.argv[3:]
    cont = to_int(cont_ip)

    out = []
    for ln in sys.stdin.read().splitlines()[1:]:
        f = ln.split()
        if len(f) < 8 or f[0] != iface:
            continue
        if not int(f[3], 16) & 0x1:  # RTF_UP
            continue
        mask = to_int(le_to_str(int(f[7], 16)))
        dst = to_int(le_to_str(int(f[1], 16)))
        prefix = bin(mask).count("1")
        if mask == 0:
            if allow_default:
                out.append("0.0.0.0/0")
            continue
        cidr = f"{le_to_str(int(f[1], 16))}/{prefix}"
        if prefix <= 1 and not allow_default:   # 0.0.0.0/1, 128.0.0.0/1 = full-tunnel terselubung
            continue
        if (cont & mask) == (dst & mask):  # menutupi jalur ke container → jangan alihkan
            continue
        first = (dst >> 24) & 0xFF
        if first in (0, 127, 224, 255) or (dst & 0xFFFF0000) == 0xA9FE0000:
            continue
        if cidr not in out:
            out.append(cidr)

    sys.stdout.write("\n".join(out) + ("\n" if out else ""))


if __name__ == "__main__":
    main()
