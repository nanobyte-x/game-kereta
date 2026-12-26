#!/usr/bin/env python3
"""Keluar 0 bila semua hasil impor Godot sudah ada (dipakai saat build APK)."""
import glob, os, re, sys

kurang = []
for f in glob.glob("**/*.import", recursive=True):
    isi = open(f, encoding="utf-8").read()
    m = re.search(r"^dest_files=\[(.*)\]", isi, re.M)
    if not m:
        continue
    tujuan = re.findall(r'"res://([^"]+)"', m.group(1))
    kurang += [t for t in tujuan if not os.path.exists(t)]

if kurang and "-v" in sys.argv:
    print("belum diimpor:", *kurang, sep="\n  ")
sys.exit(1 if kurang else 0)
