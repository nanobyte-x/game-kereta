#!/usr/bin/env python3
"""Atur opsi impor aset hasil bake: material di dalam scene, UV tidak dipadatkan, tekstur tanpa ETC."""
import glob, os, re

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

def ubah(path, pasangan):
    s = open(path).read()
    for k, v in pasangan.items():
        s = re.sub(r"(?m)^%s=.*$" % re.escape(k), "%s=%s" % (k, v), s)
    open(path, "w").write(s)

for p in glob.glob("assets/lt/*.glb.import"):
    ubah(p, {"materials/storage": 0, "meshes/compress": 4270, "meshes/octahedral_compression": "false", "meshes/ensure_tangents": "false", "animation/import": "false"})
for p in glob.glob("assets/karakter/*.glb.import"):
    ubah(p, {"materials/storage": 0})
for p in glob.glob("assets/lt/*.jpg.import"):
    ubah(p, {"compress/mode": 1, "compress/lossy_quality": 0.92, "flags/repeat": 0})
for p in glob.glob("assets/karakter/*.jpg.import"):
    ubah(p, {"compress/mode": 1, "compress/lossy_quality": 0.92, "detect_3d": "false"})
# ikon & logo HUD: tanpa kompresi VRAM supaya tepinya tajam
for p in glob.glob("assets/ui/*.png.import"):
    ubah(p, {"compress/mode": 0, "flags/repeat": 0, "detect_3d": "false",
             "flags/mipmaps": "true" if p.endswith("ikon.png.import") else "false"})
# ikon gedung Lobby (dipakai di dunia 3D dan HUD) dan latar layar loading
for p in glob.glob("assets/ui/gedung/*.png.import"):
    ubah(p, {"compress/mode": 0, "flags/repeat": 0, "flags/mipmaps": "true", "detect_3d": "false"})
for p in glob.glob("assets/ui/*.jpg.import"):
    ubah(p, {"compress/mode": 1, "compress/lossy_quality": 0.9, "flags/repeat": 0, "flags/mipmaps": "false", "detect_3d": "false"})
