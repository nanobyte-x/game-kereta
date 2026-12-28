#!/usr/bin/env python3
"""Buat atlas ikon HUD (putih, diwarnai di game) dan logo yang diperkecil.

Pakai:  python3 tools/ui/buat_ikon.py [Last-Train.png]
Hasil:  assets/ui/ikon.png (8 kolom, 96 px per ikon) dan assets/ui/logo.png
Urutan NAMA harus sama dengan daftar di src/Gaya.gd.
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

AKAR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SEL = 96          # ukuran akhir tiap ikon
KALI = 4          # digambar 4x lalu diperkecil (tepi halus)
KOLOM = 8
P = (255, 255, 255, 255)
N = (255, 255, 255, 0)

NAMA = [
    "aki", "mesin", "pintu", "parkir", "darurat", "lampu", "klakson", "pasir",
    "waspada", "kabin", "kamera", "menu", "otomatis", "stop", "penumpang", "rem",
    "petir", "gerbong", "monitor", "gamepad", "grafik", "speaker", "globe", "info",
    "fps", "orang", "lonceng", "matahari", "sinyal", "chat", "gear", "silang",
    "kiri", "kanan", "segitiga", "speedo", "centang", "getar", "jam", "tanya",
]


class K:
    """Kanvas berkoordinat 0..96."""

    def __init__(self):
        self.im = Image.new("RGBA", (SEL * KALI, SEL * KALI), N)
        self.d = ImageDraw.Draw(self.im)

    def s(self, v):
        return int(round(v * KALI))

    def kotak(self, x0, y0, x1, y1, r=0, warna=P):
        self.d.rounded_rectangle([self.s(x0), self.s(y0), self.s(x1), self.s(y1)], self.s(r), fill=warna)

    def bingkai(self, x0, y0, x1, y1, r, w):
        self.d.rounded_rectangle([self.s(x0), self.s(y0), self.s(x1), self.s(y1)], self.s(r), outline=P, width=self.s(w))

    def lingkar(self, x, y, r, warna=P):
        self.d.ellipse([self.s(x - r), self.s(y - r), self.s(x + r), self.s(y + r)], fill=warna)

    def cincin(self, x, y, r, w, warna=P):
        self.d.ellipse([self.s(x - r), self.s(y - r), self.s(x + r), self.s(y + r)], outline=warna, width=self.s(w))

    def busur(self, x, y, r, w, a0, a1, ujung=True):
        self.d.arc([self.s(x - r), self.s(y - r), self.s(x + r), self.s(y + r)], a0, a1, fill=P, width=self.s(w))
        if ujung:
            for a in (a0, a1):
                t = math.radians(a)
                self.lingkar(x + math.cos(t) * (r - w / 2), y + math.sin(t) * (r - w / 2), w / 2)

    def poli(self, titik, warna=P):
        self.d.polygon([(self.s(x), self.s(y)) for x, y in titik], fill=warna)

    def garis(self, titik, w, warna=P):
        pts = [(self.s(x), self.s(y)) for x, y in titik]
        self.d.line(pts, fill=warna, width=self.s(w), joint="curve")
        for x, y in (titik[0], titik[-1]):
            self.lingkar(x, y, w / 2, warna)

    def teks(self, x, y, t, ukuran, warna=P):
        f = ImageFont.truetype(os.path.join(AKAR, "assets/font/Inter-Bold.otf"), self.s(ukuran))
        self.d.text((self.s(x), self.s(y)), t, font=f, fill=warna, anchor="mm")

    def hasil(self):
        return self.im.resize((SEL, SEL), Image.LANCZOS)


def aki(c):
    c.kotak(16, 18, 32, 30, 3)
    c.kotak(64, 18, 80, 30, 3)
    c.kotak(6, 27, 90, 80, 9)
    c.kotak(19, 49, 39, 56, 2, N)
    c.kotak(57, 49, 77, 56, 2, N)
    c.kotak(63.5, 42.5, 70.5, 62.5, 2, N)


def mesin(c):
    c.kotak(34, 16, 62, 26, 3)
    c.kotak(44, 22, 52, 34)
    c.poli([(22, 40), (32, 30), (66, 30), (78, 42), (78, 72), (66, 76), (34, 76), (22, 64)])
    c.kotak(6, 40, 14, 68, 3)
    c.kotak(12, 49, 24, 57)
    c.kotak(80, 36, 90, 72, 3)
    c.kotak(74, 48, 84, 58)


def pintu(c):
    c.kotak(20, 10, 74, 86, 6)
    c.kotak(46, 18, 66, 46, 3, N)
    c.lingkar(36, 52, 5, N)


def _p(c, x, y, ukuran, warna=P):
    c.teks(x, y, "P", ukuran, warna)


def parkir(c):
    c.lingkar(48, 48, 40)
    _p(c, 49, 49, 52, N)


def berdiri(c):
    c.cincin(48, 48, 26, 7)
    c.busur(48, 48, 43, 7, 140, 220)
    c.busur(48, 48, 43, 7, -40, 40)
    _p(c, 49, 49, 32)


def darurat(c):
    c.garis([(48, 14), (86, 80), (10, 80), (48, 14)], 8)
    c.garis([(48, 39), (48, 57)], 9)
    c.lingkar(48, 69, 5)


def waspada(c):
    c.poli([(48, 8), (92, 84), (4, 84)])
    c.kotak(43, 34, 53, 62, 4, N)
    c.lingkar(48, 72, 6, N)


def lampu(c):
    c.d.pieslice([c.s(30), c.s(20), c.s(86), c.s(76)], -90, 90, fill=P)
    c.kotak(48, 20, 59, 76)
    for y in (26, 41, 55, 70):
        c.garis([(10, y), (38, y)], 7)


def klakson(c):
    c.poli([(16, 40), (44, 38), (82, 18), (82, 78), (44, 58), (16, 56)])
    c.kotak(80, 14, 90, 82, 4)
    c.kotak(8, 36, 20, 60, 4)
    c.poli([(26, 56), (38, 56), (42, 78), (30, 78)])


def pasir(c):
    c.d.pieslice([c.s(4), c.s(48), c.s(92), c.s(112)], 180, 360, fill=P)
    c.d.pieslice([c.s(24), c.s(34), c.s(70), c.s(86)], 180, 360, fill=P)
    for x, y, r in ((40, 22, 5), (56, 14, 4), (58, 29, 3.5), (30, 34, 3)):
        c.lingkar(x, y, r)
    c.kotak(2, 79, 94, 96, 0, N)
    c.kotak(6, 72, 90, 81, 4)


def kabin(c):
    c.lingkar(48, 37, 26)
    c.poli([(31, 54), (65, 54), (59, 66), (37, 66)])
    c.kotak(36, 68, 60, 75, 3)
    c.kotak(39, 78, 57, 85, 3)
    c.busur(48, 37, 16, 5, 190, 260)


def kamera(c):
    c.kotak(30, 16, 66, 36, 6)
    c.kotak(6, 26, 90, 80, 11)
    c.lingkar(48, 53, 19, N)
    c.lingkar(48, 53, 11)
    c.lingkar(76, 39, 4.5, N)


def menu(c):
    for y in (24, 48, 72):
        c.garis([(14, y), (82, y)], 11)


def otomatis(c):
    c.busur(48, 48, 36, 11, 0, 290)
    c.poli([(52, 4), (80, 20), (52, 36)])


def stop(c):
    c.kotak(20, 20, 76, 76, 9)


def penumpang(c):
    c.lingkar(36, 30, 15)
    c.d.pieslice([c.s(8), c.s(50), c.s(64), c.s(112)], 180, 360, fill=P)
    c.lingkar(68, 34, 12)
    c.d.pieslice([c.s(50), c.s(52), c.s(92), c.s(108)], 180, 360, fill=P)
    c.kotak(0, 80, 96, 96, 0, N)


def rem(c):
    c.cincin(48, 48, 40, 9)
    c.lingkar(48, 48, 22)
    c.lingkar(48, 48, 8, N)
    c.kotak(38, 2, 58, 18, 0, N)
    c.busur(48, 48, 40, 9, 260, 280, False)


def petir(c):
    c.poli([(56, 4), (20, 54), (44, 54), (36, 92), (78, 38), (52, 38), (66, 4)])


def gerbong(c):
    c.kotak(8, 22, 88, 68, 10)
    for x in (16, 39, 62):
        c.kotak(x, 32, x + 18, 48, 3, N)
    c.kotak(8, 56, 88, 60, 0, N)
    for x in (26, 70):
        c.lingkar(x, 73, 10, N)
        c.lingkar(x, 75, 8)


def monitor(c):
    c.bingkai(8, 14, 88, 66, 8, 9)
    c.kotak(41, 66, 55, 78)
    c.kotak(24, 76, 72, 86, 4)


def gamepad(c):
    c.kotak(8, 28, 88, 66, 19)
    c.lingkar(22, 62, 17)
    c.lingkar(74, 62, 17)
    c.lingkar(48, 82, 14, N)
    c.kotak(19, 43, 41, 50, 1, N)
    c.kotak(26.5, 35.5, 33.5, 57.5, 1, N)
    c.lingkar(68, 40, 5, N)
    c.lingkar(68, 56, 5, N)
    c.lingkar(60, 48, 5, N)
    c.lingkar(76, 48, 5, N)


def grafik(c):
    c.kotak(10, 48, 30, 86, 5)
    c.kotak(38, 14, 58, 86, 5)
    c.kotak(66, 32, 86, 86, 5)


def speaker(c):
    c.poli([(8, 34), (26, 34), (48, 14), (48, 82), (26, 62), (8, 62)])
    c.busur(48, 48, 22, 8, -48, 48)
    c.busur(48, 48, 40, 8, -48, 48)


def globe(c):
    c.cincin(48, 48, 40, 7)
    c.d.ellipse([c.s(30), c.s(8), c.s(66), c.s(88)], outline=P, width=c.s(7))
    c.kotak(10, 33, 86, 39)
    c.kotak(10, 57, 86, 63)


def info(c):
    c.lingkar(48, 48, 40)
    c.lingkar(48, 27, 7, N)
    c.kotak(41, 40, 55, 74, 4, N)


def fps(c):
    c.kotak(2, 20, 94, 76, 12)
    c.teks(48, 49, "FPS", 33, N)


def orang(c):
    c.lingkar(48, 28, 20)
    c.d.pieslice([c.s(12), c.s(52), c.s(84), c.s(128)], 180, 360, fill=P)
    c.kotak(0, 88, 96, 96, 0, N)


def lonceng(c):
    c.lingkar(48, 14, 8)
    c.d.pieslice([c.s(22), c.s(16), c.s(74), c.s(72)], 180, 360, fill=P)
    c.kotak(22, 43, 74, 68)
    c.poli([(22, 62), (74, 62), (86, 76), (10, 76)])
    c.d.pieslice([c.s(37), c.s(70), c.s(59), c.s(92)], 0, 180, fill=P)


def matahari(c):
    c.lingkar(48, 48, 19)
    for i in range(8):
        a = i * math.pi / 4
        c.garis([(48 + math.cos(a) * 30, 48 + math.sin(a) * 30), (48 + math.cos(a) * 41, 48 + math.sin(a) * 41)], 9)


def sinyal(c):
    c.busur(48, 74, 56, 11, 227, 313)
    c.busur(48, 74, 35, 11, 227, 313)
    c.lingkar(48, 72, 10)


def chat(c):
    c.kotak(8, 14, 88, 70, 20)
    c.poli([(22, 62), (44, 68), (18, 88)])
    for x in (30, 48, 66):
        c.lingkar(x, 42, 6.5, N)


def gear(c):
    titik = []
    n = 8
    for i in range(n):
        a = i * 2 * math.pi / n
        for da, r in ((-0.22, 33), (-0.15, 45), (0.15, 45), (0.22, 33)):
            titik.append((48 + math.cos(a + da) * r, 48 + math.sin(a + da) * r))
    c.poli(titik)
    c.lingkar(48, 48, 35)
    c.lingkar(48, 48, 15, N)


def silang(c):
    c.garis([(22, 22), (74, 74)], 15)
    c.garis([(74, 22), (22, 74)], 15)


def kiri(c):
    c.garis([(60, 18), (30, 48), (60, 78)], 12)


def kanan(c):
    c.garis([(36, 18), (66, 48), (36, 78)], 12)


def segitiga(c):
    c.poli([(48, 26), (80, 68), (16, 68)])


def speedo(c):
    c.busur(48, 58, 42, 8, 165, 375)
    for i in range(7):
        a = math.radians(180 + i * 30)
        c.garis([(48 + math.cos(a) * 26, 58 + math.sin(a) * 26), (48 + math.cos(a) * 32, 58 + math.sin(a) * 32)], 4)
    c.garis([(48, 58), (68, 36)], 6)
    c.lingkar(48, 58, 8)


def centang(c):
    c.garis([(18, 50), (40, 72), (80, 28)], 14)


def getar(c):
    c.kotak(32, 14, 64, 82, 8)
    c.kotak(37, 24, 59, 68, 1, N)
    for x, a in ((18, 1), (6, 1), (78, -1), (90, -1)):
        c.garis([(x, 34), (x, 62)], 6)


def jam(c):
    c.cincin(48, 48, 40, 9)
    c.garis([(48, 26), (48, 48), (64, 58)], 9)


def tanya(c):
    c.cincin(48, 48, 40, 8)
    c.teks(48, 49, "?", 52)


def buat():
    fungsi = {"parkir": parkir, "speedo": speedo}
    for n in NAMA:
        fungsi.setdefault(n, globals()[n])
    nama = NAMA + ["berdiri"]
    fungsi["berdiri"] = berdiri
    # ukuran pangkat dua: GLES2 di sebagian HP tidak bisa membuat mipmap tekstur selain itu
    atlas = Image.new("RGBA", (1024, 1024), N)
    for i, n in enumerate(nama):
        c = K()
        fungsi[n](c)
        atlas.paste(c.hasil(), ((i % KOLOM) * SEL, (i // KOLOM) * SEL))
    # warna putih di seluruh piksel supaya tepi tidak gelap saat disaring
    a = atlas.getchannel("A")
    putih = Image.new("RGBA", atlas.size, P)
    putih.putalpha(a)
    os.makedirs(os.path.join(AKAR, "assets/ui"), exist_ok=True)
    putih.save(os.path.join(AKAR, "assets/ui/ikon.png"), optimize=True)
    print("ikon:", len(nama), putih.size)
    return nama


def logo(sumber):
    im = Image.open(sumber).convert("RGBA")
    kotak = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    im = im.crop(kotak)
    w = 640
    im = im.resize((w, int(round(im.height * w / im.width))), Image.LANCZOS)
    im.save(os.path.join(AKAR, "assets/ui/logo.png"), optimize=True)
    print("logo:", im.size)


if __name__ == "__main__":
    buat()
    if len(sys.argv) > 1:
        logo(sys.argv[1])
