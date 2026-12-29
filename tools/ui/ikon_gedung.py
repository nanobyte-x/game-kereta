#!/usr/bin/env python3
"""Ikon gedung Lobby dari gambar pengguna: tools/ui/ikon_gedung.py <folder Icons dari Games.zip>"""
import os, sys
from PIL import Image

asal = sys.argv[1]
tujuan = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui", "gedung")
os.makedirs(tujuan, exist_ok=True)
for folder, lang, daftar in (("Bahasa Indonesia", "id", ("Toko", "Misi", "Kelas", "Pencapaian")),
                             ("Bahasa Inggris", "en", ("Shop", "Mission", "Class", "Achievement"))):
    for nama, kunci in zip(daftar, ("toko", "misi", "kelas", "pencapaian")):
        im = Image.open(os.path.join(asal, folder, nama + ".png")).convert("RGBA")
        im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox())
        s = max(im.size)
        k = Image.new("RGBA", (s, s))
        k.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
        k.resize((512, 512), Image.LANCZOS).save(os.path.join(tujuan, "%s_%s.png" % (kunci, lang)), optimize=True)
        print(kunci, lang)
