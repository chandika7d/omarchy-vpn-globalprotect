#!/usr/bin/env python3
"""Cek apakah server DNS menjawab (query A google.com via UDP). Exit 0 kalau ada jawaban, 1 kalau timeout.
Pakai: dns-probe.py <server> [port]"""
import socket, struct, sys

server, port = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 53
q = struct.pack(">HHHHHH", 0x4242, 0x0100, 1, 0, 0, 0)
for label in "google.com".split("."):
    q += bytes([len(label)]) + label.encode()
q += b"\x00" + struct.pack(">HH", 1, 1)
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(2.5)
try:
    s.sendto(q, (server, port))
    s.recvfrom(512)
    sys.exit(0)
except (socket.timeout, OSError):
    sys.exit(1)
finally:
    s.close()
