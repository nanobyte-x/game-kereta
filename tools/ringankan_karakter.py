#!/usr/bin/env python3
"""Keluarkan tekstur dari character.glb menjadi JPG terpisah supaya APK jauh lebih kecil.

Tekstur yang tertanam di GLB disimpan Godot 3 tanpa kompresi (sekitar 60 MB).
Pakai:  python3 tools/ringankan_karakter.py <character.glb asli>
Hasil:  assets/karakter/character.glb (tanpa gambar) + assets/karakter/<Bagian>_{Color,Normal}.jpg
"""
import io, json, os, struct, sys
from PIL import Image, ImageStat

akar = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
tujuan = os.path.join(akar, "assets", "karakter")

with open(sys.argv[1], "rb") as f:
    f.read(12)
    n, _ = struct.unpack("<II", f.read(8))
    g = json.loads(f.read(n))
    f.read(8)
    biner = f.read()

def gambar(tex):
    img = g["images"][g["textures"][tex["index"]]["source"]]
    v = g["bufferViews"][img["bufferView"]]
    awal = v.get("byteOffset", 0)
    return img["name"], Image.open(io.BytesIO(biner[awal:awal + v["byteLength"]])).convert("RGB")

kecil = {"Accessories", "Boots"}
for m in g["materials"]:
    bagian = m["name"][2:]                                   # "M_Body" -> "Body"
    pbr = m["pbrMetallicRoughness"]
    _, warna = gambar(pbr.pop("baseColorTexture"))
    _, normal = gambar(m.pop("normalTexture"))
    _, orm = gambar(pbr.pop("metallicRoughnessTexture"))
    sisi = 512 if bagian in kecil else 1024
    warna.resize((sisi, sisi), Image.LANCZOS).save(os.path.join(tujuan, bagian + "_Color.jpg"), quality=92)
    normal.resize((512, 512), Image.LANCZOS).save(os.path.join(tujuan, bagian + "_Normal.jpg"), quality=92)
    # peta kekasaran hampir rata: cukup satu angka per bagian
    pbr["roughnessFactor"] = round(ImageStat.Stat(orm).mean[1] / 255.0, 2)
    pbr["metallicFactor"] = 0.0

buang = {img["bufferView"] for img in g["images"]}
for k in ("images", "textures", "samplers"):
    g.pop(k, None)

baru, peta, views = bytearray(), {}, []
for i, v in enumerate(g["bufferViews"]):
    if i in buang:
        continue
    awal = v.get("byteOffset", 0)
    while len(baru) % 4:
        baru.append(0)
    peta[i] = len(views)
    views.append(dict(v, byteOffset=len(baru)))
    baru += biner[awal:awal + v["byteLength"]]
g["bufferViews"] = views
for a in g["accessors"]:
    if "bufferView" in a:
        a["bufferView"] = peta[a["bufferView"]]
while len(baru) % 4:
    baru.append(0)
g["buffers"] = [{"byteLength": len(baru)}]

j = json.dumps(g, separators=(",", ":")).encode()
j += b" " * (-len(j) % 4)
with open(os.path.join(tujuan, "character.glb"), "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(baru)))
    f.write(struct.pack("<I4s", len(j), b"JSON") + j)
    f.write(struct.pack("<I4s", len(baru), b"BIN\0") + bytes(baru))
print("selesai:", os.path.getsize(os.path.join(tujuan, "character.glb")), "byte")
