"""Tekstur sumber untuk bake (dibuat prosedural, orisinal)."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from lib import fnoise, smooth, mix, font

TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex_lt")

def save(a, name):
    if isinstance(a, np.ndarray):
        a = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    a.convert("RGB").save(os.path.join(TEX, name), quality=92)

def base(n, col, seed, grain=14, dirt=0.35, dirtcol=(90, 76, 62)):
    a, c = fnoise(n, 1.8, seed=seed), fnoise(n, 0.5, seed=seed + 1)
    out = np.ones((n, n, 3)) * col + ((c - 0.5) * grain * 2)[..., None]
    return mix(out, dirtcol, smooth(0.45, 0.95, a) * dirt)

def buat():
    os.makedirs(TEX, exist_ok=True)
    random.seed(5)
    # cat dinding logam: kotor, goresan, garis air
    n = 1024
    m = base(n, (224, 222, 216), 3, 8, 0.45)
    st = fnoise(n, 1.1, 1, 22, 7)
    m = mix(m, (120, 104, 88), smooth(0.62, 0.95, st) * 0.45)
    m = mix(m, (108, 76, 54), smooth(0.86, 0.94, fnoise(n, 0.9, seed=9)) * smooth(0.5, 0.8, fnoise(n, 1.8, seed=10)) * 0.8)
    save(m, "logam.jpg")
    # dinding gerbong: putih bersih, hanya sambungan panel yang tipis (tanpa noda)
    y, x = np.mgrid[0:n, 0:n]
    w = np.ones((n, n, 3)) * (238, 238, 236) + ((fnoise(n, 0.5, seed=4) - 0.5) * 5)[..., None]
    w = mix(w, (196, 198, 200), ((x % 512) < 4).astype(float) * 0.7)
    w = mix(w, (252, 252, 252), (((x - 4) % 512) < 3).astype(float) * 0.8)
    save(w, "bersih.jpg")
    # papan kayu
    y, x = np.mgrid[0:n, 0:n]
    g = fnoise(n, 1.4, 14, 1, 12)
    w = np.ones((n, n, 3)) * (168, 116, 76) + ((g - 0.5) * 80)[..., None]
    plank = (y // 170)
    w += (((plank * 37) % 5 - 2) * 7)[..., None]
    w = mix(w, (60, 38, 24), ((y % 170) < 4).astype(float) * 0.8)
    save(mix(w, (80, 52, 34), smooth(0.6, 0.95, fnoise(n, 2.0, seed=13)) * 0.3), "kayu.jpg")
    # lantai ubin
    f = base(n, (150, 138, 122), 21, 16, 0.55, (84, 70, 56))
    f = mix(f, (58, 50, 42), (((x % 256) < 5) | ((y % 256) < 5)).astype(float) * 0.75)
    save(f, "ubin.jpg")
    save(base(n, (200, 200, 205), 31, 10, 0.55, (70, 66, 62)), "baja.jpg")
    save(base(512, (215, 212, 208), 41, 34, 0.2), "kain.jpg")
    # selimut kotak-kotak
    for nm, c0, c1, c2 in (("kotak_biru.jpg", (48, 56, 92), (26, 30, 52), (132, 138, 160)), ("kotak_merah.jpg", (140, 40, 36), (52, 22, 22), (196, 150, 130))):
        n2 = 512
        y, x = np.mgrid[0:n2, 0:n2]
        a = np.ones((n2, n2, 3)) * c0
        for q in (x, y):
            a = mix(a, c1, ((q % 128) < 46).astype(float) * 0.55)
            a = mix(a, c2, (((q % 128) > 82) & ((q % 128) < 87)).astype(float) * 0.6)
        a += ((fnoise(n2, 0.4, seed=50) - 0.5) * 40)[..., None]
        save(a, nm)
    # karpet motif belah ketupat
    W, H = 384, 1024
    for nm, bg, fg, ac in (("karpet.jpg", (62, 40, 46), (188, 150, 122), (112, 62, 58)), ("karpet_merah.jpg", (128, 40, 36), (206, 164, 130), (66, 30, 42))):
        im = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(im)
        for i, (inset, c) in enumerate(((6, fg), (16, ac), (34, fg), (40, bg))):
            d.rectangle([inset, inset, W - inset, H - inset], outline=c, width=6 if i != 1 else 14)
        for x0 in range(50, W - 40, 18):
            for yy in (24, H - 24):
                d.polygon([(x0, yy - 6), (x0 + 7, yy), (x0, yy + 6), (x0 - 7, yy)], fill=fg)
        for cy in (200, 512, 824):
            for k, r in enumerate((150, 118, 90, 62, 34)):
                d.polygon([(W / 2, cy - r), (W / 2 + r * 0.95, cy), (W / 2, cy + r), (W / 2 - r * 0.95, cy)], fill=(fg, bg, ac, fg, bg)[k])
        for cy in (356, 668):
            for cx in (100, W // 2, W - 100):
                for r, c in ((30, fg), (18, ac), (8, fg)):
                    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=c)
        a = np.array(im, float)
        nz = fnoise(1024, 0.4, seed=61)[:H, :W]
        save(a + ((nz - 0.5) * 60)[..., None], nm)
    # peta
    im = Image.new("RGB", (512, 512), (214, 200, 166)); d = ImageDraw.Draw(im)
    for _ in range(26):
        p = [(random.randrange(512), random.randrange(512))]
        for _ in range(8):
            p.append((p[-1][0] + random.randint(-50, 50), p[-1][1] + random.randint(-50, 50)))
        d.line(p, fill=random.choice([(150, 132, 100), (110, 140, 150), (170, 150, 120)]), width=2)
    jalur = [(40, 420), (120, 350), (170, 280), (260, 260), (300, 180), (400, 150), (470, 60)]
    d.line(jalur, fill=(150, 34, 30), width=6)
    for p in jalur[1:-1]:
        d.ellipse([p[0] - 9, p[1] - 9, p[0] + 9, p[1] + 9], fill=(40, 34, 30))
    d.text((20, 16), "JALUR UTARA - 2080", font=font(30), fill=(60, 44, 34))
    save(im, "peta.jpg")
    # poster
    def poster(nm, lines, bg, fg, sz):
        im = Image.new("RGB", (384, 512), bg); d = ImageDraw.Draw(im)
        d.rectangle([14, 14, 370, 498], outline=fg, width=5)
        for i, t in enumerate(lines):
            d.text((192, 120 + i * (sz + 24)), t, font=font(sz), fill=fg, anchor="mm")
        a = np.array(im, float)
        a = mix(a, (90, 74, 56), smooth(0.5, 0.9, fnoise(512, 1.8, seed=71))[:512, :384] * 0.35)
        save(a, nm)
    poster("poster_bertahan.jpg", ["TETAP", "HIDUP"], (38, 40, 48), (224, 214, 196), 92)
    poster("poster_harapan.jpg", ["HARAPAN", "MASIH", "ADA"], (212, 198, 170), (52, 40, 32), 58)
    poster("poster_promo.jpg", ["PROMO", "MIE HANGAT", "Rp 3.500"], (168, 40, 34), (250, 236, 200), 44)
    # layar
    im = Image.new("RGB", (256, 160), (14, 30, 58)); d = ImageDraw.Draw(im)
    d.polygon([(128, 40), (176, 82), (164, 82), (164, 122), (92, 122), (92, 82), (80, 82)], outline=(190, 220, 255), width=6)
    d.text((10, 8), "LAST TRAIN OS", font=font(16), fill=(140, 190, 240))
    save(im, "laptop.jpg")
    im = Image.new("RGB", (256, 128), (70, 190, 120)); d = ImageDraw.Draw(im)
    d.text((128, 44), "98.6 MHz", font=font(40), fill=(10, 44, 24), anchor="mm")
    for i in range(20):
        d.rectangle([14 + i * 12, 100 - (i * 7) % 36, 22 + i * 12, 114], fill=(10, 60, 32))
    save(im, "radio.jpg")
    # papan nama
    def papan(nm, t, bg, fg, w=1024, h=192, sz=120):
        im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
        d.rectangle([8, 8, w - 8, h - 8], outline=fg, width=5)
        d.text((w / 2, h / 2), t, font=font(sz), fill=fg, anchor="mm")
        save(im, nm)
    papan("toko.jpg", "MINIMARKET 24 JAM", (24, 96, 72), (246, 244, 230), 1024, 160, 82)
    papan("st_cemara.jpg", "STASIUN CEMARA", (18, 34, 70), (238, 240, 246))
    papan("st_pinus.jpg", "STASIUN PINUS", (18, 34, 70), (238, 240, 246))
    papan("panel_status.jpg", "GENSET: NORMAL", (20, 30, 24), (110, 240, 140), 512, 96, 48)
    papan("karyawan.jpg", "KHUSUS KARYAWAN", (232, 228, 214), (150, 34, 28), 512, 96, 42)
    info = Image.new("RGB", (384, 512), (228, 224, 208)); d = ImageDraw.Draw(info)
    d.rectangle([0, 0, 384, 70], fill=(18, 34, 70)); d.text((192, 36), "INFORMASI", font=font(40), fill=(255, 255, 255), anchor="mm")
    for i, t in enumerate(["Jam operasional: --", "Kereta terakhir: 1", "Badai salju: WASPADA", "Jangan keluar malam", "Sisakan untuk yang lain"]):
        d.text((24, 110 + i * 70), t, font=font(24), fill=(40, 36, 30))
    save(info, "info.jpg")
    save(base(256, (232, 232, 232), 81, 10, 0.0), "polos.jpg")

if __name__ == "__main__":
    buat()
    print(sorted(os.listdir(TEX)))
