#!/usr/bin/env python3
"""Rakit JSON status untuk widget bar. Pakai: status-json.py state docker running tun ip mtu routes synced dns domains mode version error"""
import json
import sys

keys = ["state", "docker", "running", "tun", "ip", "mtu", "routes", "synced", "dns", "domains", "mode", "version", "error"]
a = (sys.argv[1:] + [""] * len(keys))[: len(keys)]
d = dict(zip(keys, a))
d["running"] = a[2] == "true"
d["synced"] = a[7] == "true"
d["routes"] = int(a[6] or 0)
print(json.dumps(d))
