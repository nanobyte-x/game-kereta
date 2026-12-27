"""Perkakas di papan dinding ruang genset: kunci pas, obeng, palu, tang, gergaji besi, kabel.
Semua menempel pada dinding kiri (bidang y-z), menonjol ke +x."""
import math
import numpy as np
from lt import *
from lib import V

def _pelat(m, x, t, titik, mat_, tint=(1, 1, 1)):
    """Pelat tebal t dari garis luar [(y, z), ...]."""
    m.extrude([(x, y, z) for y, z in titik], (t, 0, 0), mat_, tint, bottom=False)

def _busur(yc, zc, r, a0, a1, n):
    return [(yc + r * math.cos(a), zc + r * math.sin(a)) for a in np.linspace(math.radians(a0), math.radians(a1), n)]

def _paku(m, x, y, z):
    m.cyl((x, y, z), (x + 0.045, y, z), 0.007, "baja", n=6)

def kunci_pas(m, x, y, z_atas, panjang, r):
    z_b = z_atas - panjang
    zk = z_atas - r                                   # kepala terbuka (bentuk C)
    kepala = _busur(y, zk, r, 114, 426, 17) + [(y + 0.4 * r, zk - 0.06 * r), (y - 0.4 * r, zk - 0.06 * r)]
    _pelat(m, x, 0.024, kepala, "baja")
    rr = r * 0.8                                      # ujung ring
    zr = z_b + rr
    for i in range(12):
        a, b = 30 * i, 30 * (i + 1)
        _pelat(m, x, 0.022, _busur(y, zr, rr, a, b, 2) + _busur(y, zr, rr * 0.55, b, a, 2), "baja")
    w0, w1 = r * 0.42, r * 0.32                       # batang meramping + alur tengah
    _pelat(m, x, 0.018, [(y - w1, zr + rr * 0.8), (y + w1, zr + rr * 0.8), (y + w0, zk - r * 0.7), (y - w0, zk - r * 0.7)], "baja")
    _pelat(m, x + 0.018, 0.003, [(y - w1 * 0.3, zr + rr * 1.3), (y + w1 * 0.3, zr + rr * 1.3), (y + w0 * 0.3, zk - r * 1.2), (y - w0 * 0.3, zk - r * 1.2)], "rangka")
    _paku(m, x - 0.012, y, zk - r * 0.35)

def obeng(m, x, y, z_atas, panjang, warna):
    g = x + 0.024
    h = panjang * 0.42                                 # gagang
    zg = z_atas - h
    m.lathe((g, y, zg), (0, 0, 1), [(0, 0), (0.0, 0.017), (0.02, 0.022), (0.035, 0.017), (h * 0.55, 0.024), (h * 0.9, 0.022), (h, 0.012), (h, 0)], 10, warna)
    for dz in (0.55, 0.68, 0.8):
        m.cyl((g, y, zg + h * dz - 0.004), (g, y, zg + h * dz + 0.004), 0.0255, "hitam", n=10, caps=False)
    m.cyl((g, y, zg - 0.025), (g, y, zg), 0.014, "gelap", n=10)
    m.cyl((g, y, z_atas - panjang + 0.025), (g, y, zg), 0.0075, "baja", n=8)
    _pelat(m, g - 0.003, 0.006, [(y - 0.011, z_atas - panjang), (y + 0.011, z_atas - panjang), (y + 0.0075, z_atas - panjang + 0.03), (y - 0.0075, z_atas - panjang + 0.03)], "baja")
    m.box((x + 0.008, y, zg - 0.012), (0.016, 0.06, 0.022), "gelap", bevel=0.004)     # penjepit

def palu(m, x, y, z_atas, panjang):
    zb = z_atas - panjang
    _pelat(m, x + 0.008, 0.032, [(y - 0.02, zb + 0.14), (y + 0.02, zb + 0.14), (y + 0.015, z_atas - 0.05), (y - 0.015, z_atas - 0.05)], "kayu")
    m.lathe((x + 0.024, y, zb), (0, 0, 1), [(0, 0), (0.0, 0.022), (0.015, 0.027), (0.14, 0.022), (0.155, 0.019), (0.155, 0)], 10, "karet")
    zk = z_atas - 0.045
    m.box((x + 0.028, y, zk), (0.052, 0.085, 0.06), "gelap", bevel=0.008)
    m.cyl((x + 0.028, y + 0.042, zk), (x + 0.028, y + 0.085, zk), 0.027, "gelap", n=12)
    m.cyl((x + 0.028, y + 0.085, zk), (x + 0.028, y + 0.1, zk), 0.031, "baja", n=12)
    cakar = [(y - 0.04, zk + 0.03), (y - 0.075, zk + 0.026), (y - 0.108, zk + 0.002), (y - 0.128, zk - 0.045),
             (y - 0.108, zk - 0.028), (y - 0.082, zk - 0.014), (y - 0.04, zk - 0.026)]
    _pelat(m, x + 0.012, 0.03, cakar, "gelap")
    for d in (-0.035, 0.035):
        _paku(m, x - 0.01, y + d, zk - 0.038)

def tang(m, x, y, z_atas):
    zp = z_atas - 0.09
    for s in (-1, 1):
        _pelat(m, x + 0.006, 0.014, [(y + s * 0.003, zp), (y + s * 0.024, zp), (y + s * 0.012, z_atas), (y + s * 0.003, z_atas)], "baja")
        jalur = [(x + 0.014, y + s * 0.012, zp), (x + 0.018, y + s * 0.03, zp - 0.05), (x + 0.018, y + s * 0.042, zp - 0.12), (x + 0.018, y + s * 0.034, zp - 0.19)]
        m.tube(jalur[:2], 0.009, "baja", n=7)
        m.tube(jalur[1:], 0.013, "merah", n=8)
    m.cyl((x, y, zp), (x + 0.028, y, zp), 0.022, "gelap", n=12)
    m.cyl((x + 0.028, y, zp), (x + 0.033, y, zp), 0.008, "baja", n=8)
    _paku(m, x - 0.008, y, zp - 0.035)

def gergaji(m, x, y0, y1, z):
    g = x + 0.022
    m.tube([(g, y0 + 0.07, z), (g, y0 + 0.07, z + 0.13), (g, y1, z + 0.13), (g, y1, z)], 0.011, "kuning", n=8)
    _pelat(m, g - 0.002, 0.004, [(y0 + 0.07, z - 0.012), (y1, z - 0.012), (y1, z + 0.012), (y0 + 0.07, z + 0.012)], "baja")
    for i in range(int((y1 - y0 - 0.09) / 0.02)):
        yy = y0 + 0.08 + i * 0.02
        _pelat(m, g - 0.002, 0.004, [(yy, z - 0.012), (yy + 0.009, z - 0.024), (yy + 0.018, z - 0.012)], "baja")
    _pelat(m, x + 0.008, 0.03, [(y0, z - 0.03), (y0 + 0.045, z - 0.03), (y0 + 0.095, z + 0.015), (y0 + 0.07, z + 0.035), (y0 + 0.03, z + 0.035)], "karet")
    for yy in (y0 + 0.2, y1 - 0.08):
        _paku(m, x - 0.005, yy, z + 0.108)

def kabel(m, x, y, z, r=0.11):
    for i in range(5):
        ri = r - i * 0.008
        yo, zo = 0.006 * math.sin(i * 2.1), 0.006 * math.cos(i * 1.7)
        m.tube([(x + 0.012 + i * 0.006, y + yo + ri * math.cos(t), z + zo + ri * math.sin(t)) for t in np.linspace(0, 6.2832, 25)], 0.0085, "karet", n=6, caps=False)
    m.box((x + 0.028, y, z + r - 0.01), (0.05, 0.03, 0.055), "merah", bevel=0.006)
    _paku(m, x, y, z + r - 0.035)

def isolasi(m, x, y, z, warna="kuning"):
    for i in range(12):
        a, b = 30 * i, 30 * (i + 1)
        _pelat(m, x, 0.04, _busur(y, z, 0.062, a, b, 2) + _busur(y, z, 0.03, b, a, 2), warna)
    _paku(m, x, y, z + 0.022)

def papan(m, xw):
    x = xw + 0.02
    y0, y1, z0, z1 = -0.14, 1.24, F + 0.85, F + 1.78
    kotak(m, x - 0.02, x, y0, y1, z0, z1, "papan_alat")
    for a, b, c, d in ((y0 - 0.03, y1 + 0.03, z0 - 0.03, z0), (y0 - 0.03, y1 + 0.03, z1, z1 + 0.03), (y0 - 0.03, y0, z0, z1), (y1, y1 + 0.03, z0, z1)):
        kotak(m, x - 0.02, x + 0.022, a, b, c, d, "kayu_tua", bevel=0.006)
    for yy in np.arange(y0 + 0.05, y1 - 0.02, 0.085):           # lubang pasak
        for zz in np.arange(z0 + 0.05, z1 - 0.02, 0.085):
            m.poly([(x + 0.001, yy - 0.006, zz - 0.006), (x + 0.001, yy + 0.006, zz - 0.006), (x + 0.001, yy + 0.006, zz + 0.006), (x + 0.001, yy - 0.006, zz + 0.006)], "hitam", out=V(1, 0, 0))
    x += 0.002
    for yy, L, r in ((0.0, 0.54, 0.052), (0.135, 0.47, 0.046), (0.255, 0.4, 0.04), (0.36, 0.34, 0.034)):
        kunci_pas(m, x, yy, F + 1.71, L, r)
    for yy, L, w in ((0.47, 0.36, "merah"), (0.555, 0.32, "kuning"), (0.64, 0.28, "biru")):
        obeng(m, x, yy, F + 1.71, L, w)
    palu(m, x, 0.83, F + 1.73, 0.46)
    tang(m, x, 1.0, F + 1.71)
    isolasi(m, x, 1.15, F + 1.62)
    gergaji(m, x, 0.5, 0.93, F + 1.03)
    kabel(m, x, 1.09, F + 1.15)
