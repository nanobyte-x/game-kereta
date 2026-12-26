"""Badan luar tiga gerbong (warna vertex + AO, diterangi matahari di dalam game)."""
import math, sys
import numpy as np
from lt import *
import lib

XW = 1.63
ZB = F - 0.25               # bawah badan
ZT = F + 2.62

def atap(x):
    return ZT - 0.45 * abs(x / XW) ** 3

PUTIH, KREM, MERAH = lin((214, 214, 210)), lin((216, 206, 184)), lin((150, 34, 30))
MERAH_TUA, GELAP, ABU = lin((112, 28, 26)), lin((48, 50, 54)), lin((120, 124, 128))
KUNING, SALJU = lin((226, 176, 34)), lin((238, 242, 248))

def sisi(m, gl, y0, y1, sx, pita, jendela=(), pintu=None):
    """pita: [(z_bawah, z_atas, warna)] ; jendela: [(yc, lebar, z0, z1)]"""
    z_tepi = atap(XW)
    for za, zb, warna in pita + [(pita[-1][1], z_tepi, pita[-1][2])]:
        if zb - za < 1e-3: continue
        holes = []
        for yc, w, z0, z1 in jendela:
            a, b, c, d = yc - w / 2, yc + w / 2, max(z0, za), min(z1, zb)
            if d > c: holes.append((a, b, c, d))
        if pintu and min(F + 2.0, zb) > max(F, za):
            holes.append((pintu[0], pintu[1], max(F, za), min(F + 2.0, zb)))
        m.wall(lambda y, z: (sx * XW, y, z), [y0, y1], [za, zb], holes, warna, V(sx, 0, 0), step=(0.8, 0.8))
    for yc, w, z0, z1 in jendela:
        c = [V(sx * XW, yc - w / 2, z0), V(sx * XW, yc + w / 2, z0), V(sx * XW, yc + w / 2, z1), V(sx * XW, yc - w / 2, z1)]
        bingkai(m, [p + V(sx * 0.012, 0, 0) for p in c], 0.035, "rubber")
        kotak(m, *sorted((sx * XW, sx * (XW + 0.045))), yc - w / 2 - 0.04, yc + w / 2 + 0.04, z1 + 0.035, z1 + 0.075, "steel", ABU)

def atap_gerbong(m, y0, y1, warna, salju=True):
    xs = list(np.linspace(-XW, XW, 17))
    m.wall(lambda x, y: (x, y, atap(x)), xs, [y0, y1], (), warna, V(0, 0, 1), step=(0.21, 1.0), smooth_=True)
    if salju:                                   # salju menumpuk di puncak atap
        for i, (a, b) in enumerate(((y0 + 0.15, (y0 + y1) / 2 - 0.5), ((y0 + y1) / 2 + 0.1, y1 - 0.3))):
            sx = np.linspace(-0.95 + 0.2 * i, 0.75 + 0.15 * i, 9)
            tebal = lambda x, sx=sx: 0.01 + 0.075 * math.sin(math.pi * (x - sx[0]) / (sx[-1] - sx[0])) ** 0.6
            for j in range(8):
                x0_, x1_ = sx[j], sx[j + 1]
                m.poly([(x0_, a, atap(x0_) + tebal(x0_)), (x1_, a, atap(x1_) + tebal(x1_)), (x1_, b, atap(x1_) + tebal(x1_)), (x0_, b, atap(x0_) + tebal(x0_))],
                       "matte", SALJU, out=V(0, 0, 1))
                for yy, o in ((a, -1), (b, 1)):
                    m.poly([(x0_, yy, atap(x0_)), (x1_, yy, atap(x1_)), (x1_, yy, atap(x1_) + tebal(x1_)), (x0_, yy, atap(x0_) + tebal(x0_))],
                           "matte", SALJU, out=V(0, o, 0))

def ujung(m, y, arah, pita, lubang=True, jendela=()):
    z_tepi = atap(XW)
    holes_all = list(jendela) + ([(-0.49, 0.49, F, F + 2.04)] if lubang else [])
    for za, zb, warna in pita + [(pita[-1][1], z_tepi, pita[-1][2])]:
        if zb - za < 1e-3: continue
        holes = []
        for a, b, z0, z1 in holes_all:
            c, d = max(z0, za), min(z1, zb)
            if d > c: holes.append((a, b, c, d))
        m.wall(lambda x, z: (x, y, z), [-XW, XW], [za, zb], holes, warna, V(0, arah, 0), step=(0.55, 0.8))
    xs = np.linspace(-XW, XW, 17)
    for a, b in zip(xs, xs[1:]):
        za, zb = atap(a), atap(b)
        pts = [(a, y, z_tepi), (b, y, z_tepi), (b, y, zb), (a, y, za)]
        if za - z_tepi < 1e-4: pts = pts[:3]
        elif zb - z_tepi < 1e-4: pts = [pts[0], pts[1], pts[3]]
        m.poly(pts, "paint", pita[-1][2], out=V(0, arah, 0))

def bellow(m, y, arah, p=0.33):
    """Terowongan sambungan antar gerbong (lipatan karet)."""
    a, b = sorted((y, y + arah * p))
    x, z1 = 0.55, F + 2.1
    for pts, o in ((((-x, a, F), (-x, b, F), (-x, b, z1), (-x, a, z1)), (1, 0, 0)),
                   (((x, a, F), (x, b, F), (x, b, z1), (x, a, z1)), (-1, 0, 0)),
                   (((-x, a, z1), (x, a, z1), (x, b, z1), (-x, b, z1)), (0, 0, -1))):
        m.poly(pts, "rubber", out=V(*o))
    m.poly([(-x, a, F - 0.004), (x, a, F - 0.004), (x, b, F - 0.004), (-x, b, F - 0.004)], "steel", GELAP, out=V(0, 0, 1))
    for i in range(4):
        yy = a + (b - a) * (i + 0.5) / 4
        m.tube([(-x - 0.03, yy, F - 0.05), (-x - 0.03, yy, z1 + 0.03), (x + 0.03, yy, z1 + 0.03), (x + 0.03, yy, F - 0.05)], 0.038, "rubber", n=5)

def bawah(m, y0, y1, kopel=(True, True)):
    kotak(m, -XW + 0.04, XW - 0.04, y0 + 0.02, y1 - 0.02, ZB - 0.02, F - 0.03, "steel", GELAP, 0.03)
    kotak(m, -0.5, 0.5, y0 + 0.5, y1 - 0.5, ZB - 0.3, ZB, "steel", GELAP, 0.04)
    for y, arah, ada in ((y0, -1, kopel[0]), (y1, 1, kopel[1])):
        kotak(m, -0.09, 0.09, *sorted((y - arah * 0.2, y + arah * 0.24)), F - 0.42, F - 0.28, "steel", GELAP, 0.02)
        kotak(m, -0.14, 0.14, *sorted((y + arah * 0.2, y + arah * 0.33)), F - 0.46, F - 0.24, "rust", (1, 1, 1), 0.03)

def tangki_kotak(m, sx, y0, y1):
    kotak(m, *sorted((sx * 0.62, sx * 1.46)), y0, y1, 0.5, ZB - 0.02, "steel", GELAP, 0.06)
    for y in (y0 + 0.2, y1 - 0.2):
        kotak(m, *sorted((sx * 1.46, sx * 1.48)), y - 0.04, y + 0.04, 0.5, ZB, "steel", ABU)

def tulisan(m, teks, c, kanan, atas, tinggi, warna):
    """Huruf blok sederhana (5x7) dari kotak tipis agar tak perlu tekstur."""
    font5 = {"L": "1000010000100001000010000100001111", "T": "1111100100001000010000100001000010",
             "0": "0111010001100011000110001100010111 0", "1": "0010001100001000010000100001000111 0",
             "2": "0111010001000010001000100010001111 1", "3": "1111000001000010111000001000011111 0", " ": "0" * 35}
    u = tinggi / 7
    c, r, a = V(*c), unit(kanan), unit(atas)
    n = np.cross(r, a)
    x = -(len(teks) * 6 - 1) * u / 2
    for ch in teks:
        bits = font5[ch].replace(" ", "")[:35].ljust(35, "0")
        for j in range(7):
            for i in range(5):
                if bits[j * 5 + i] == "1":
                    p = c + r * (x + i * u) + a * ((3 - j) * u) + n * 0.006
                    m.poly([p, p + r * u, p + r * u - a * u, p - a * u], "paint", warna, out=n)
        x += 6 * u

def lampu_depan(m, y, arah, z, x=0.0, r=0.14, mat_="lamp"):
    m.cyl((x, y, z), (x, y + arah * 0.09, z), r + 0.035, "steel", GELAP, n=16)
    m.cyl((x, y + arah * 0.09, z), (x, y + arah * 0.1, z), r, mat_, n=16)

# ---------------------------------------------------------------- per gerbong
def lok():
    """Lokomotif kabin: y dalam -2.5..2.5, dinding luar -2.64..2.64, dek depan s/d 3.4."""
    m, gl = Mesh("Badan", parent="LT_Lok"), Mesh("Kaca", parent="LT_Lok")
    pita = [(ZB, F + 0.2, GELAP), (F + 0.2, F + 0.72, MERAH), (F + 0.72, F + 0.8, KUNING), (F + 0.8, F + 2.05, PUTIH)]
    y0, y1 = -2.64, 2.64
    jend = [(1.35, 1.2, F + 1.05, F + 1.85), (-0.1, 0.9, F + 1.05, F + 1.85)]
    sisi(m, gl, y0, y1, -1, pita, jend, pintu=(-1.95, -1.0))
    sisi(m, gl, y0, y1, 1, pita, jend)
    for sx in (-1, 1):
        for yc, w, z0, z1 in jend:
            gl.poly([(sx * (XW - 0.01), yc - w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z1), (sx * (XW - 0.01), yc - w / 2, z1)], "glass", out=V(sx, 0, 0))
        tulisan(m, "LT 01", (sx * (XW + 0.004), 0.55, F + 0.46), (0, sx, 0), (0, 0, 1), 0.3, PUTIH)
    dep = [(-1.38, -0.92), (-0.82, 0.82), (0.92, 1.38)]
    holes = [(a, b, F + 1.12, F + 1.92) for a, b in dep]
    ujung(m, y1, 1, pita, lubang=False, jendela=holes)
    for a, b, z0, z1 in holes:
        c = [V(a, y1, z0), V(b, y1, z0), V(b, y1, z1), V(a, y1, z1)]
        bingkai(m, [p + V(0, 0.012, 0) for p in c], 0.04, "rubber")
    ujung(m, y0, -1, pita, lubang=True)
    atap_gerbong(m, y0, y1 + 0.1, ABU)
    bellow(m, y0, -1)
    # visor di atas kaca depan + lampu utama
    kotak(m, -XW + 0.02, XW - 0.02, y1, y1 + 0.2, F + 2.0, F + 2.06, "paint", GELAP, 0.015)
    kotak(m, -0.34, 0.34, y1 - 0.05, y1 + 0.14, F + 2.08, F + 2.34, "paint", PUTIH, 0.05)
    lampu_depan(m, y1 + 0.14, 1, F + 2.21, -0.15, 0.085); lampu_depan(m, y1 + 0.14, 1, F + 2.21, 0.15, 0.085)
    # dek depan, pagar, pelindung rel
    kotak(m, -XW, XW, y1, 3.4, F - 0.12, F, "steel", GELAP, 0.02)
    for x in (-1.55, -0.75, 0.75, 1.55):
        m.tube([(x, 3.34, F), (x, 3.34, F + 0.92)], 0.025, "paint", KUNING, n=8)
    for a, b in ((-1.55, -0.75), (0.75, 1.55)):
        m.tube([(a, 3.34, F + 0.92), (b, 3.34, F + 0.92)], 0.025, "paint", KUNING, n=8)
    for x in (-1.55, 1.55):
        m.tube([(x, 3.34, F + 0.92), (x, y1, F + 0.92)], 0.025, "paint", KUNING, n=8)
    kotak(m, -XW, XW, 3.3, 3.42, F - 0.5, F - 0.12, "paint", MERAH, 0.025)
    for i in range(13):
        x = -1.55 + i * 0.25
        m.poly([(x, 3.422, F - 0.48), (x + 0.11, 3.422, F - 0.48), (x + 0.23, 3.422, F - 0.14), (x + 0.12, 3.422, F - 0.14)], "paint", KUNING, out=V(0, 1, 0))
    lampu_depan(m, 3.42, 1, F - 0.31, -1.05, 0.1); lampu_depan(m, 3.42, 1, F - 0.31, 1.05, 0.1)
    m.extrude([(-1.55, 3.3, F - 0.5), (1.55, 3.3, F - 0.5), (1.25, 3.85, F - 1.0), (0, 3.98, F - 1.0), (-1.25, 3.85, F - 1.0)], (0, 0, -0.07), "paint", KUNING)
    for i in range(7):
        x = -1.2 + i * 0.4
        m.tube([(x, 3.34, F - 0.5), (x * 0.9, 3.8, F - 1.0)], 0.03, "steel", GELAP, n=6)
    # atap: klakson, ac
    kotak(m, -0.6, 0.6, -1.7, -0.5, ZT - 0.04, ZT + 0.18, "steel", ABU, 0.05)
    for x in (-0.16, 0.16):
        m.lathe((x, 1.3, ZT + 0.1), (0, 1, 0), [(0, 0), (0, 0.03), (0.4, 0.04), (0.55, 0.09), (0.56, 0)], 10, "chrome")
    bawah(m, y0, y1 + 0.2, (True, False))
    tangki_kotak(m, -1, -0.45, 0.45); tangki_kotak(m, 1, -0.45, 0.45)
    bg = lib.bogie("Bogie_Depan", 2.1, [-0.7, 0.7], 0.42, "LT_Lok") + lib.bogie("Bogie_Belakang", -1.75, [-0.7, 0.7], 0.42, "LT_Lok")
    return "LT_Lok", [m, gl] + bg

def gen():
    """Gerbong genset: dalam -3.15..3.15, luar -3.29..3.29."""
    m, gl = Mesh("Badan", parent="LT_Genset"), Mesh("Kaca", parent="LT_Genset")
    pita = [(ZB, F + 0.2, GELAP), (F + 0.2, F + 0.3, PUTIH), (F + 0.3, F + 2.05, MERAH_TUA)]
    y0, y1 = -3.29, 3.29
    kiri = [(2.5, 0.6, F + 1.35, F + 1.85)]
    kanan = [(-2.55, 0.7, F + 1.45, F + 1.92), (2.45, 0.8, F + 1.45, F + 1.92)]
    sisi(m, gl, y0, y1, -1, pita, kiri, pintu=(-1.3, -0.35))
    sisi(m, gl, y0, y1, 1, pita, kanan)
    for sx, ds in ((-1, kiri), (1, kanan)):
        for yc, w, z0, z1 in ds:
            gl.poly([(sx * (XW - 0.01), yc - w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z1), (sx * (XW - 0.01), yc - w / 2, z1)], "glass", out=V(sx, 0, 0))
    ujung(m, y1, 1, pita); ujung(m, y0, -1, pita)
    bellow(m, y1, 1); bellow(m, y0, -1)
    atap_gerbong(m, y0, y1, lin((70, 72, 78)), salju=False)
    # kisi-kisi ventilasi
    for sx, daftar in ((-1, ((-3.0, -1.7), (0.1, 1.9))), (1, ((-2.0, -0.4), (-0.2, 1.4)))):
        for a, b in daftar:
            kotak(m, *sorted((sx * XW, sx * (XW + 0.025))), a, b, F + 0.5, F + 1.28, "paint", MERAH, 0.008)
            for i in range(8):
                kotak(m, *sorted((sx * (XW + 0.02), sx * (XW + 0.05))), a + 0.08, b - 0.08, F + 0.58 + i * 0.082, F + 0.615 + i * 0.082, "steel", GELAP)
    # kipas atap + cerobong
    for y in (-1.9, 1.7):
        m.cyl((0, y, ZT - 0.05), (0, y, ZT + 0.1), 0.62, "steel", ABU, n=24)
        m.cyl((0, y, ZT + 0.1), (0, y, ZT + 0.11), 0.52, "rubber", n=24)
        for r in (0.16, 0.3, 0.44):
            m.tube([(r * math.cos(t), y + r * math.sin(t), ZT + 0.135) for t in np.linspace(0, 6.2832, 25)], 0.012, "steel", GELAP, n=4, caps=False)
        for i in range(4):
            t = i * 0.785
            m.tube([(0.55 * math.cos(t), y + 0.55 * math.sin(t), ZT + 0.14), (-0.55 * math.cos(t), y - 0.55 * math.sin(t), ZT + 0.14)], 0.012, "steel", GELAP, n=4)
    for x in (0.75, 1.05):
        m.cyl((x, 0.5, atap(x) - 0.05), (x, 0.5, atap(x) + 0.35), 0.09, "steel", GELAP, n=12, caps=False)
        m.cyl((x, 0.5, atap(x) + 0.35), (x, 0.5, atap(x) + 0.4), 0.12, "rust", n=12)
    # tutup tangki isi ulang (kiri belakang)
    m.cyl((-XW, -2.3, F + 1.4), (-XW - 0.07, -2.3, F + 1.4), 0.16, "paint", KUNING, n=16)
    m.cyl((-XW - 0.07, -2.3, F + 1.4), (-XW - 0.1, -2.3, F + 1.4), 0.09, "chrome", n=12)
    for sx in (-1, 1):                          # pegangan pintu samping
        if sx < 0:
            for y in (-1.4, -0.25):
                m.tube([(-XW - 0.01, y, F + 0.1), (-XW - 0.07, y, F + 0.2), (-XW - 0.07, y, F + 1.5), (-XW - 0.01, y, F + 1.6)], 0.018, "paint", KUNING, n=8)
    bawah(m, y0, y1)
    tangki_kotak(m, -1, -0.9, 0.9); tangki_kotak(m, 1, -0.9, 0.9)
    bg = lib.bogie("Bogie_Depan", 2.25, [-0.7, 0.7], 0.42, "LT_Genset") + lib.bogie("Bogie_Belakang", -2.25, [-0.7, 0.7], 0.42, "LT_Genset")
    return "LT_Genset", [m, gl] + bg

def tinggal():
    """Gerbong tempat tinggal: dalam -4.1..4.1, luar -4.24..4.24."""
    m, gl = Mesh("Badan", parent="LT_Tinggal"), Mesh("Kaca", parent="LT_Tinggal")
    pita = [(ZB, F + 0.2, GELAP), (F + 0.2, F + 0.62, MERAH), (F + 0.62, F + 0.68, KUNING), (F + 0.68, F + 2.05, KREM)]
    y0, y1 = -4.24, 4.24
    jend = [(-2.5, 1.15, F + 0.92, F + 1.78), (0.0, 1.15, F + 0.92, F + 1.78), (2.45, 1.0, F + 0.92, F + 1.78)]
    for sx in (-1, 1):
        sisi(m, gl, y0, y1, sx, pita, jend)
        for yc, w, z0, z1 in jend:
            gl.poly([(sx * (XW - 0.01), yc - w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z0), (sx * (XW - 0.01), yc + w / 2, z1), (sx * (XW - 0.01), yc - w / 2, z1)], "glass", out=V(sx, 0, 0))
        tulisan(m, "LT 03", (sx * (XW + 0.004), 3.55, F + 0.42), (0, sx, 0), (0, 0, 1), 0.26, KREM)
    ujung(m, y1, 1, pita)
    ujung(m, y0, -1, pita, lubang=False)
    bellow(m, y1, 1)
    atap_gerbong(m, y0, y1, ABU)
    for y in (-3.0, -0.9, 1.3, 3.2):
        for x in (-0.95, 0.95):
            kotak(m, x - 0.17, x + 0.17, y - 0.25, y + 0.25, atap(x) - 0.04, atap(x) + 0.12, "steel", ABU, 0.04)
    # pintu belakang (terkunci) + lampu ekor + tangga
    y = y0 - 0.03
    kotak(m, -0.47, 0.47, y, y0, F, F + 2.0, "paint", lin((190, 182, 160)), 0.01)
    gl.poly([(-0.2, y - 0.004, F + 1.25), (0.2, y - 0.004, F + 1.25), (0.2, y - 0.004, F + 1.75), (-0.2, y - 0.004, F + 1.75)], "tinted", out=V(0, -1, 0))
    bingkai(m, [V(-0.2, y - 0.005, F + 1.25), V(0.2, y - 0.005, F + 1.25), V(0.2, y - 0.005, F + 1.75), V(-0.2, y - 0.005, F + 1.75)], 0.025, "rubber")
    m.tube([(0.36, y - 0.04, F + 0.95), (0.22, y - 0.04, F + 0.95)], 0.018, "chrome", n=6)
    lampu_depan(m, y0, -1, F + 2.15, -1.05, 0.08, "lamp_red"); lampu_depan(m, y0, -1, F + 2.15, 1.05, 0.08, "lamp_red")
    for x in (-0.62, 0.62):
        m.tube([(x, y0 - 0.02, F + 0.1), (x, y0 - 0.09, F + 0.25), (x, y0 - 0.09, F + 1.6), (x, y0 - 0.02, F + 1.7)], 0.02, "paint", KUNING, n=8)
    bawah(m, y0, y1, (False, True))
    tangki_kotak(m, -1, -1.3, 0.2); tangki_kotak(m, 1, -0.2, 1.3)
    bg = lib.bogie("Bogie_Depan", 2.85, [-0.8, 0.8], 0.42, "LT_Tinggal") + lib.bogie("Bogie_Belakang", -2.85, [-0.8, 0.8], 0.42, "LT_Tinggal")
    return "LT_Tinggal", [m, gl] + bg

# ---------------------------------------------------------------- ekspor
def ekspor_luar(aset, meshes, ao_min=0.45):
    """AO di-bake ke warna vertex lalu ekspor (tanpa tekstur; material diganti di Godot)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    root = bpy.data.objects.new(aset, None); sc.collection.objects.link(root)
    byname = {aset: (root, V(0, 0, 0))}
    objs = []
    for m in meshes:
        if not m.v: continue
        o = objek(m)
        par, porig = byname[m.parent]
        o.parent = par; o.location = tuple(m.origin - porig)
        byname[m.name] = (o, m.origin)
        objs.append((o, m))
    bpy.context.view_layer.update()
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24
    sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.3
    sc.render.bake.target = "VERTEX_COLORS"
    kosong = {"glass", "lamp", "lamp_red"}
    for o, m in objs:
        if set(m.mats) <= kosong: o.hide_render = True
    for o, m in objs:
        if set(m.mats) <= kosong: continue
        for p in sc.objects: p.select_set(False)
        o.select_set(True); bpy.context.view_layer.objects.active = o
        a = o.data.color_attributes["Col"]
        asli = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", asli)
        o.data.color_attributes.active_color = a
        bpy.ops.object.bake(type="AO")
        a = o.data.color_attributes["Col"]
        ao = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", ao)
        k = ao_min + (1 - ao_min) * np.clip(ao.reshape(-1, 4)[:, :1], 0, 1)
        res = asli.reshape(-1, 4); res[:, :3] *= k
        a.data.foreach_set("color", res.ravel())
    for o, m in objs:
        o.hide_render = False
        a = o.data.color_attributes["Col"]
        c = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", c); c = c.reshape(-1, 4)
        x = np.clip(c[:, :3], 0, 1)
        c[:, :3] = np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)
        a.data.foreach_set("color", c.ravel())
    path = os.path.join(OUT, aset.lower() + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="NONE", export_lights=False,
                              export_yup=True, export_cameras=False, export_tangents=False)
    lib.fix_colors(path)
    lib.report(path, check=False)

if __name__ == "__main__":
    for fn in (lok, gen, tinggal):
        ekspor_luar(*fn())
