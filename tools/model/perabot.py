"""Perabot yang bisa dipindah + makanan/minuman. Tiap benda dibangun di titik asal
(tengah tapak, dasar z=0), lalu di-bake bersama dalam satu atlas."""
import math, random
import numpy as np
from lt import *

random.seed(8)

def buku_deret(m, x, y0, y1, z, arah="y", dalam=0.16):
    """Deretan punggung buku."""
    p = y0
    while p < y1 - 0.04:
        t = random.uniform(0.03, 0.055); h = random.uniform(0.17, 0.25)
        k = random.choice(["buku1", "buku2", "buku3", "buku4", "kertas"])
        if arah == "y": m.box((x, p + t / 2, z + h / 2), (dalam, t * 0.92, h), k)
        else: m.box((p + t / 2, x, z + h / 2), (t * 0.92, dalam, h), k)
        p += t

def daun(m, c, r, n=26):
    for _ in range(n):
        a, b = random.uniform(0, 6.28), random.uniform(-0.3, 1.0)
        p = V(*c) + V(math.cos(a) * r * random.random(), math.sin(a) * r * random.random(), b * r)
        u = unit((math.cos(a), math.sin(a), random.uniform(-0.2, 0.8)))
        w = unit(np.cross(u, (0, 0, 1))) * r * 0.22
        m.poly([p, p + u * r * 0.35 + w, p + u * r * 0.7, p + u * r * 0.35 - w], "daun", (random.uniform(0.7, 1.2),) * 3)

def ranjang(m):
    for sx in (-0.45, 0.45):
        for sy in (-0.98, 0.98):
            h = 1.0 if sy > 0 else 0.62
            kotak(m, sx - 0.04, sx + 0.04, sy - 0.04, sy + 0.04, 0, h, "kayu_tua", bevel=0.012)
    kotak(m, -0.46, 0.46, -0.96, 0.96, 0.26, 0.40, "kayu", bevel=0.01)
    for sy, h in ((0.98, 0.9), (-0.98, 0.56)):
        kotak(m, -0.43, 0.43, sy - 0.025, sy + 0.025, 0.34, h, "kayu", bevel=0.008)
    for sy in (-0.62, 0.0, 0.62):                       # laci di bawah
        kotak(m, -0.42, 0.45, sy - 0.29, sy + 0.29, 0.04, 0.26, "kayu_tua", bevel=0.008)
        kotak(m, 0.45, 0.47, sy - 0.07, sy + 0.07, 0.15, 0.175, "baja")
    kotak(m, -0.43, 0.43, -0.93, 0.93, 0.40, 0.54, "kertas", bevel=0.045)      # kasur
    kotak(m, -0.455, 0.455, -0.95, 0.42, 0.44, 0.585, "selimut", bevel=0.04, scale=0.55)
    kotak(m, -0.45, 0.45, 0.30, 0.44, 0.55, 0.605, "kain_krem", bevel=0.02)
    kotak(m, -0.30, 0.30, 0.56, 0.90, 0.53, 0.66, "putih", bevel=0.05)

def sofa(m):
    for sy in (-0.82, 0.82):
        kotak(m, -0.38, 0.38, sy - 0.05, sy + 0.05, 0.0, 0.60, "kayu", bevel=0.012)
    kotak(m, -0.38, 0.34, -0.78, 0.78, 0.10, 0.24, "kayu_tua", bevel=0.01)
    kotak(m, -0.38, -0.28, -0.78, 0.78, 0.24, 0.80, "kayu", bevel=0.01)
    for sy in (-0.39, 0.39):
        kotak(m, -0.27, 0.36, sy - 0.38, sy + 0.38, 0.24, 0.43, "kain_abu", bevel=0.05)
        kotak(m, -0.30, -0.12, sy - 0.37, sy + 0.37, 0.43, 0.86, "kain_abu", bevel=0.07)
    R = np.array([[0.94, 0, 0.34], [0, 1, 0], [-0.34, 0, 0.94]])
    m.box((-0.06, -0.46, 0.60), (0.14, 0.42, 0.36), "kain_coklat", bevel=0.05, rot=R)

def meja_peti(m):
    kotak(m, -0.33, 0.33, -0.25, 0.25, 0.03, 0.40, "kayu_tua", bevel=0.015)
    kotak(m, -0.35, 0.35, -0.27, 0.27, 0.40, 0.46, "kayu", bevel=0.012)
    for x in (-0.3, 0.3):
        for y in (-0.255, 0.255):
            kotak(m, x - 0.025, x + 0.025, y - 0.008, y + 0.008, 0.02, 0.45, "gelap")

def lentera(m):
    m.cyl((0, 0, 0), (0, 0, 0.05), 0.085, "gelap", n=14)
    m.cyl((0, 0, 0.05), (0, 0, 0.21), 0.05, "e_lentera", n=10)
    for k in range(4):
        a = k * math.pi / 2 + 0.78
        m.tube([(0.066 * math.cos(a), 0.066 * math.sin(a), 0.05), (0.066 * math.cos(a), 0.066 * math.sin(a), 0.22)], 0.007, "gelap", n=5)
    m.cyl((0, 0, 0.21), (0, 0, 0.26), 0.085, "gelap", n=14, r1=0.035)
    m.tube([(-0.06, 0, 0.24), (-0.05, 0, 0.32), (0, 0, 0.35), (0.05, 0, 0.32), (0.06, 0, 0.24)], 0.006, "gelap", n=5)

def rak_buku(m):
    for sy in (-0.55, 0.55):
        kotak(m, -0.17, 0.17, sy - 0.025, sy + 0.025, 0, 1.72, "kayu", bevel=0.008)
    kotak(m, -0.175, -0.155, -0.53, 0.53, 0.02, 1.7, "kayu_tua")
    for z in (0.03, 0.45, 0.86, 1.27, 1.70):
        kotak(m, -0.155, 0.17, -0.53, 0.53, z - 0.018, z + 0.018, "kayu")
    buku_deret(m, -0.01, -0.5, 0.45, 0.05, "y", 0.2)
    buku_deret(m, -0.02, -0.5, 0.0, 0.47)
    kotak(m, -0.12, 0.12, 0.1, 0.46, 0.47, 0.70, "hijau_peti", bevel=0.015)
    buku_deret(m, -0.02, -0.15, 0.5, 0.88)
    m.lathe((0.0, -0.33, 1.01), (0, 0, 1), [(-0.11, 0), (-0.09, 0.07), (0, 0.115), (0.09, 0.07), (0.11, 0)], 14, "e_lentera")
    kotak(m, -0.05, 0.05, -0.37, -0.29, 0.878, 0.905, "kuning")
    buku_deret(m, -0.02, -0.5, -0.1, 1.29)
    kotak(m, -0.12, 0.12, 0.05, 0.42, 1.29, 1.48, "kayu_tua", bevel=0.012)

def peti(m, s=0.55, h=0.45):
    a = s / 2
    kotak(m, -a, a, -a, a, 0.0, h, "kayu", bevel=0.012)
    for z in (0.04, h - 0.04):
        for sx in (-1, 1):
            kotak(m, sx * a - 0.012, sx * a + 0.012, -a, a, z - 0.03, z + 0.03, "kayu_tua")
            kotak(m, -a, a, sx * a - 0.012, sx * a + 0.012, z - 0.03, z + 0.03, "kayu_tua")
    for sx in (-1, 1):
        for sy in (-1, 1):
            kotak(m, sx * a - 0.02, sx * a + 0.02, sy * a - 0.02, sy * a + 0.02, 0, h, "kayu_tua")

def peti_militer(m):
    kotak(m, -0.3, 0.3, -0.45, 0.45, 0.0, 0.42, "hijau_peti", bevel=0.03)
    kotak(m, -0.31, 0.31, -0.46, 0.46, 0.43, 0.56, "hijau_peti", bevel=0.03)
    for y in (-0.27, 0.27):
        kotak(m, -0.33, -0.30, y - 0.05, y + 0.05, 0.30, 0.50, "baja", bevel=0.006)
        kotak(m, 0.30, 0.33, y - 0.05, y + 0.05, 0.30, 0.50, "baja", bevel=0.006)
    for y in (-0.46, 0.46):
        m.tube([(-0.14, y, 0.3), (-0.12, y * 1.07, 0.3), (0.12, y * 1.07, 0.3), (0.14, y, 0.3)], 0.014, "gelap", n=6)

def meja_kerja(m):
    kotak(m, -0.31, 0.31, -1.0, 1.0, 0.73, 0.78, "kayu", bevel=0.012)
    for y in (-0.95, 0.42):
        for x in (-0.26, 0.26):
            kotak(m, x - 0.028, x + 0.028, y - 0.028, y + 0.028, 0, 0.73, "kayu_tua")
    kotak(m, -0.27, 0.27, 0.45, 0.97, 0.05, 0.73, "kayu_tua", bevel=0.012)
    for z in (0.2, 0.42, 0.63):
        kotak(m, -0.29, -0.27, 0.49, 0.93, z - 0.09, z + 0.09, "kayu")
        kotak(m, -0.305, -0.29, 0.64, 0.78, z - 0.012, z + 0.012, "baja")

def kursi(m):
    # menghadap +x (ke meja)
    for k in range(5):
        a = k * 1.2566 + 0.3
        e = (0.3 * math.cos(a), 0.3 * math.sin(a), 0.06)
        m.tube([(0, 0, 0.11), e], 0.022, "gelap", n=6)
        m.cyl((e[0], e[1] - 0.02, 0.035), (e[0], e[1] + 0.02, 0.035), 0.035, "karet", n=10)
    m.cyl((0, 0, 0.1), (0, 0, 0.44), 0.035, "baja", n=10)
    kotak(m, -0.23, 0.23, -0.23, 0.23, 0.43, 0.53, "kain_abu", bevel=0.04)
    R = np.array([[0.985, 0, -0.17], [0, 1, 0], [0.17, 0, 0.985]])
    m.box((-0.245, 0, 0.83), (0.09, 0.42, 0.52), "kain_abu", bevel=0.04, rot=R)
    m.tube([(-0.2, 0, 0.45), (-0.25, 0, 0.55), (-0.27, 0, 0.66)], 0.025, "gelap", n=6)
    for y in (-0.27, 0.27):
        m.tube([(-0.05, y * 0.85, 0.46), (-0.02, y, 0.66)], 0.018, "gelap", n=6)
        kotak(m, -0.14, 0.14, y - 0.035, y + 0.035, 0.66, 0.70, "karet", bevel=0.012)

def laptop(m):
    # layar menghadap -x (ke kursi)
    kotak(m, -0.12, 0.12, -0.17, 0.17, 0, 0.02, "gelap", bevel=0.005)
    for i in range(5):
        kotak(m, -0.09 + i * 0.032, -0.065 + i * 0.032, -0.14, 0.14, 0.02, 0.023, "hitam")
    R = np.array([[0.97, 0, 0.25], [0, 1, 0], [-0.25, 0, 0.97]])
    m.box((0.145, 0, 0.125), (0.014, 0.34, 0.23), "gelap", rot=R)
    n = R @ V(-1, 0, 0)
    c = V(0.145, 0, 0.125) + n * 0.0085
    papan(m, c, (0, -1, 0), R @ V(0, 0, 1), 0.31, 0.2, "e_laptop")

def radio(m):
    kotak(m, -0.13, 0.13, -0.24, 0.24, 0, 0.24, "gelap", bevel=0.015)
    papan(m, (-0.132, 0.07, 0.15), (0, -1, 0), (0, 0, 1), 0.18, 0.08, "e_radio")
    for y in (-0.16, -0.09):
        for z in (0.07, 0.17):
            m.cyl((-0.13, y, z), (-0.155, y, z), 0.025, "baja", n=10)
    for k in range(6):
        kotak(m, -0.135, -0.13, -0.02 + k * 0.034, 0.0 + k * 0.034, 0.035, 0.08, "hitam")
    m.tube([(0.05, 0.2, 0.24), (0.05, 0.28, 0.55)], 0.006, "baja", n=5)

def lampu_meja(m):
    m.cyl((0, 0, 0), (0, 0, 0.025), 0.09, "kuning", n=14)
    m.tube([(0, 0, 0.02), (0.06, 0, 0.22), (-0.02, 0, 0.38)], 0.012, "baja", n=6)
    m.lathe((-0.07, 0, 0.36), unit((0.45, 0, 0.9)), [(-0.05, 0.085), (0.05, 0.05), (0.07, 0)], 14, "kuning")
    m.lathe((-0.07, 0, 0.36), unit((0.45, 0, 0.9)), [(-0.045, 0), (-0.046, 0.072)], 12, "e_bohlam")

def tanaman(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0, 0), (0, 0.075), (0.15, 0.105), (0.17, 0.105), (0.17, 0.09), (0.14, 0.085)], 14, "pot")
    m.lathe((0, 0, 0), (0, 0, 1), [(0.14, 0.085), (0.145, 0)], 10, "tanah")
    daun(m, (0, 0, 0.2), 0.17, 30)

def lemari(m):
    kotak(m, -0.22, 0.22, -0.32, 0.32, 0.05, 1.62, "kayu_tua", bevel=0.015)
    for y in (-0.158, 0.158):
        kotak(m, -0.232, -0.22, y - 0.145, y + 0.145, 0.12, 1.55, "kayu")
        kotak(m, -0.25, -0.232, y * 0.2 - 0.012, y * 0.2 + 0.012, 0.8, 0.96, "baja")
    for x in (-0.18, 0.18):
        for y in (-0.28, 0.28):
            kotak(m, x - 0.025, x + 0.025, y - 0.025, y + 0.025, 0, 0.05, "gelap")

def beanbag(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0, 0), (0.0, 0.24), (0.08, 0.34), (0.2, 0.33), (0.29, 0.24), (0.32, 0.12), (0.3, 0)], 18, "kain")

def karpet(m):
    w, l = 0.5, 1.9
    papan(m, (0, 0, 0.0095), (1, 0, 0), (0, 1, 0), 2 * w, 2 * l, "karpet")

def cangkir(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0, 0), (0, 0.036), (0.09, 0.04), (0.092, 0.035), (0.08, 0.031), (0.078, 0)], 14, "baja")
    m.tube([(0.038, 0, 0.07), (0.065, 0, 0.065), (0.065, 0, 0.035), (0.038, 0, 0.025)], 0.007, "baja", n=6)

def buku(m):
    kotak(m, -0.1, 0.1, -0.13, 0.13, 0.0, 0.035, "buku2", bevel=0.006)
    kotak(m, -0.092, 0.098, -0.122, 0.122, 0.006, 0.029, "kertas")
    kotak(m, -0.1, -0.092, -0.13, 0.13, 0.0, 0.035, "buku2")

def botol_air(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0, 0), (0, 0.04), (0.015, 0.044), (0.17, 0.044), (0.21, 0.02), (0.235, 0.019)], 14, "e_dingin")
    m.lathe((0, 0, 0), (0, 0, 1), [(0.06, 0.0455), (0.14, 0.0455)], 14, "biru")
    m.cyl((0, 0, 0.235), (0, 0, 0.26), 0.022, "biru", n=10)

def sarden(m):
    m.cyl((0, 0, 0), (0, 0, 0.055), 0.06, "baja", n=18)
    m.lathe((0, 0, 0), (0, 0, 1), [(0.008, 0.0615), (0.047, 0.0615)], 18, "merah")

def cokelat(m):
    kotak(m, -0.04, 0.04, -0.09, 0.09, 0, 0.022, "buku1", bevel=0.004)
    kotak(m, -0.041, 0.041, -0.045, 0.045, 0.002, 0.0235, "kuning")

def apel(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0.004, 0), (0, 0.025), (0.02, 0.043), (0.05, 0.045), (0.07, 0.03), (0.072, 0.012), (0.066, 0)], 14, "merah")
    m.tube([(0, 0, 0.065), (0.008, 0, 0.095)], 0.004, "kayu_tua", n=5)

def keripik(m):
    kotak(m, -0.035, 0.035, -0.075, 0.075, 0, 0.21, "kuning", bevel=0.025)
    kotak(m, -0.037, 0.037, -0.05, 0.05, 0.07, 0.14, "merah")

def kacang(m):
    m.cyl((0, 0, 0), (0, 0, 0.11), 0.045, "kain_coklat", n=14)
    m.cyl((0, 0, 0.11), (0, 0, 0.125), 0.048, "hijau_peti", n=14)

def mi_cup(m):
    m.lathe((0, 0, 0), (0, 0, 1), [(0, 0), (0, 0.045), (0.11, 0.062), (0.118, 0.066), (0.122, 0)], 16, "putih")
    m.lathe((0, 0, 0), (0, 0, 1), [(0.03, 0.0535), (0.085, 0.0605)], 16, "merah")

def soda(m):
    m.cyl((0, 0, 0), (0, 0, 0.12), 0.033, "merah", n=14)
    m.cyl((0, 0, 0.12), (0, 0, 0.128), 0.029, "baja", n=14)

# ---------------- barang dari Toko
def perban(m):                                       # gulungan perban putih
    m.cyl((0, -0.035, 0.045), (0, 0.035, 0.045), 0.045, "kertas", n=18)
    m.cyl((0, -0.037, 0.045), (0, 0.037, 0.045), 0.014, "kain_krem", n=10)
    kotak(m, -0.0465, 0.0465, -0.008, 0.008, 0.02, 0.07, "biru", bevel=0.004)
    kotak(m, 0.0, 0.09, -0.035, 0.035, 0.0, 0.006, "kertas")

def senter(m):                                       # rebah, kepala ke arah +y
    m.cyl((0, -0.1, 0.032), (0, 0.045, 0.032), 0.026, "gelap", n=14)
    m.cyl((0, 0.045, 0.032), (0, 0.075, 0.032), 0.026, "gelap", n=14, r1=0.032)
    m.cyl((0, 0.075, 0.032), (0, 0.102, 0.032), 0.032, "baja", n=14)
    m.cyl((0, 0.102, 0.032), (0, 0.105, 0.032), 0.027, "e_dingin", n=14)
    m.cyl((0, -0.115, 0.032), (0, -0.1, 0.032), 0.022, "karet", n=12)
    kotak(m, -0.008, 0.008, -0.01, 0.025, 0.052, 0.063, "merah", bevel=0.003)

def kotak_p3k(m):
    kotak(m, -0.14, 0.14, -0.09, 0.09, 0, 0.13, "putih", bevel=0.018)
    kotak(m, -0.142, 0.142, -0.092, 0.092, 0.086, 0.094, "baja")
    for y in (-0.0935, 0.0935):                      # palang merah di depan dan belakang
        kotak(m, -0.014, 0.014, y - 0.002, y + 0.002, 0.018, 0.078, "merah")
        kotak(m, -0.042, 0.042, y - 0.002, y + 0.002, 0.034, 0.062, "merah")
    kotak(m, -0.018, 0.018, -0.052, 0.052, 0.129, 0.1325, "merah")
    kotak(m, -0.052, 0.052, -0.018, 0.018, 0.129, 0.133, "merah")
    for x in (-0.045, 0.045):
        kotak(m, x - 0.006, x + 0.006, -0.007, 0.007, 0.13, 0.158, "gelap")
    kotak(m, -0.051, 0.051, -0.007, 0.007, 0.15, 0.162, "gelap", bevel=0.004)

def roti(m):                                         # roti tawar satu bongkah
    kotak(m, -0.055, 0.055, -0.11, 0.11, 0, 0.075, "kain_coklat", bevel=0.028)
    kotak(m, -0.058, 0.058, -0.105, 0.105, 0.04, 0.095, "kain_krem", bevel=0.04)
    for y in (-0.06, 0.0, 0.06):
        kotak(m, -0.035, 0.035, y - 0.006, y + 0.006, 0.09, 0.0975, "kertas", bevel=0.002)

def biskuit(m):                                      # kotak biskuit
    kotak(m, -0.04, 0.04, -0.09, 0.09, 0, 0.055, "biru", bevel=0.006)
    kotak(m, -0.041, 0.041, -0.06, 0.06, 0.003, 0.0565, "kuning")
    for y in (-0.028, 0.028):
        m.cyl((0, y, 0.056), (0, y, 0.059), 0.022, "kain_coklat", n=14)

def obat(m):                                         # botol pil penawar rasa sakit
    m.cyl((0, 0, 0), (0, 0, 0.082), 0.032, "putih", n=16)
    m.lathe((0, 0, 0), (0, 0, 1), [(0.02, 0.0328), (0.062, 0.0328)], 16, "hijau_peti")
    m.cyl((0, 0, 0.082), (0, 0, 0.104), 0.024, "merah", n=14)

def baterai(m):                                      # sepasang baterai tegak
    for x in (-0.018, 0.018):
        m.cyl((x, 0, 0), (x, 0, 0.038), 0.0165, "kuning", n=12)
        m.cyl((x, 0, 0.038), (x, 0, 0.078), 0.0165, "gelap", n=12)
        m.cyl((x, 0, 0.078), (x, 0, 0.086), 0.006, "baja", n=8)

def kompas(m):
    m.cyl((0, 0, 0), (0, 0, 0.022), 0.052, "kuning", n=22)
    m.cyl((0, 0, 0.022), (0, 0, 0.0235), 0.043, "kertas", n=22)
    m.poly([(-0.009, 0, 0.0245), (0.009, 0, 0.0245), (0, 0.037, 0.0245)], "merah", out=V(0, 0, 1))
    m.poly([(0.009, 0, 0.0245), (-0.009, 0, 0.0245), (0, -0.037, 0.0245)], "gelap", out=V(0, 0, 1))
    m.cyl((0, 0, 0.0235), (0, 0, 0.028), 0.006, "baja", n=8)
    m.cyl((0, 0.05, 0.011), (0, 0.063, 0.011), 0.009, "kuning", n=8)

# id: (fungsi, nama tampil, jenis)  jenis: perabot | benda | makanan | minuman | alat | alas
DAFTAR = {
    "ranjang": (ranjang, "Ranjang", "perabot"),
    "sofa": (sofa, "Sofa", "perabot"),
    "meja_peti": (meja_peti, "Meja peti", "perabot"),
    "lentera": (lentera, "Lentera", "benda"),
    "rak_buku": (rak_buku, "Rak buku", "perabot"),
    "peti": (peti, "Peti kayu", "perabot"),
    "peti_kecil": (lambda m: peti(m, 0.42, 0.34), "Peti kecil", "perabot"),
    "peti_militer": (peti_militer, "Peti besi", "perabot"),
    "meja_kerja": (meja_kerja, "Meja kerja", "perabot"),
    "kursi": (kursi, "Kursi", "perabot"),
    "laptop": (laptop, "Laptop", "benda"),
    "radio": (radio, "Radio", "benda"),
    "lampu_meja": (lampu_meja, "Lampu meja", "benda"),
    "tanaman": (tanaman, "Tanaman", "benda"),
    "lemari": (lemari, "Lemari", "perabot"),
    "beanbag": (beanbag, "Bantal duduk", "perabot"),
    "karpet": (karpet, "Karpet", "alas"),
    "cangkir": (cangkir, "Cangkir", "benda"),
    "buku": (buku, "Buku", "benda"),
    "botol_air": (botol_air, "Air mineral", "minuman"),
    "soda": (soda, "Soda kaleng", "minuman"),
    "sarden": (sarden, "Sarden kalengan", "makanan"),
    "cokelat": (cokelat, "Cokelat", "makanan"),
    "apel": (apel, "Apel", "makanan"),
    "keripik": (keripik, "Keripik", "makanan"),
    "kacang": (kacang, "Kacang", "makanan"),
    "mi_cup": (mi_cup, "Mi cup", "makanan"),
    "perban": (perban, "Perban", "alat"),
    "senter": (senter, "Senter", "alat"),
    "kotak_p3k": (kotak_p3k, "Kotak P3K", "alat"),
    "roti": (roti, "Roti", "makanan"),
    "biskuit": (biskuit, "Biskuit", "makanan"),
    "obat": (obat, "Penawar rasa sakit", "alat"),
    "baterai": (baterai, "Baterai", "alat"),
    "kompas": (kompas, "Kompas", "alat"),
}

def bangun():
    reset()
    img = bpy.data.images.new("benda", 2048, 2048, float_buffer=True)
    objs, info = [], {}
    for i, (kid, (fn, nama, jenis)) in enumerate(DAFTAR.items()):
        m = Mesh(kid)
        fn(m)
        P = np.array(m.v)
        lo, hi = P.min(0), P.max(0)
        o = objek(m, img)
        o.location = ((i % 6) * 3.2, (i // 6) * 3.2, 0)
        objs.append(o)
        # ukuran & pusat kotak dalam koordinat Godot
        info[kid] = {"nama": nama, "jenis": jenis,
                     "min": [round(float(lo[0]), 3), round(float(lo[2]), 3), round(float(-hi[1]), 3)],
                     "max": [round(float(hi[0]), 3), round(float(hi[2]), 3), round(float(-lo[1]), 3)]}
    # studio: lantai tangkap bayangan + cahaya hangat lembut
    lantai = Mesh("studio"); lantai.poly([(-4, -4, -0.012), (20, -4, -0.012), (20, 20, -0.012), (-4, 20, -0.012)], "lantai", out=V(0, 0, 1))
    objek(lantai, img)
    dunia((214, 204, 190), 1.5)
    for i in range(len(DAFTAR)):
        x, y = (i % 6) * 3.2, (i // 6) * 3.2
        lampu_area((x - 0.3, y - 0.5, 2.6), 22, 0.9, (255, 222, 184), arah=(0.15, 0.25, -1))
        lampu_area((x + 1.4, y + 0.2, 1.0), 6, 0.8, (255, 214, 170), arah=(-1, -0.1, -0.2))
    bake(objs, img, "benda", exposure=1.3, samples=40, margin=0.0022)
    for o in objs:
        _nol(o)
    ekspor_baked(objs, "benda", {}, "benda")
    simpan_json("benda", info)

def _nol(o):
    o.location = (0, 0, 0)

if __name__ == "__main__":
    bangun()
