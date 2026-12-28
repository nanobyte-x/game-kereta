#!/usr/bin/env python3
"""Olah rekaman mentah (folder Audio dari Games.zip) menjadi aset game.

pakai: python3 tools/audio/olah.py <folder Audio>
Butuh ffmpeg dan numpy. Hasil: assets/audio/ (loop .ogg mulus, bunyi pendek .wav).
"""
import os, subprocess, sys, wave
import numpy as np

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")


def baca(nama, rate):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SRC, nama), "-ac", "1", "-ar", str(rate),
                        "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(np.float64)


def potong(a, rate, mulai, akhir=None):
    return a[int(mulai * rate):int(akhir * rate) if akhir else len(a)].copy()


def loop_mulus(a, rate, silang):
    """Ekor dilebur ke kepala supaya sambungan loop tidak berbunyi klik."""
    n = int(silang * rate)
    k = np.linspace(0.0, 1.0, n)
    kepala = a[:n] * np.sqrt(k) + a[-n:] * np.sqrt(1.0 - k)
    return np.concatenate([kepala, a[n:-n]])


def rata(a, puncak_db):
    return a * (10 ** (puncak_db / 20.0) / max(np.abs(a).max(), 1e-9))


def tepi(a, rate, masuk=0.005, keluar=0.02):
    i, o = int(masuk * rate), int(keluar * rate)
    a[:i] *= np.linspace(0, 1, i)
    a[-o:] *= np.linspace(1, 0, o)
    return a


def tulis_wav(nama, a, rate):
    with wave.open(os.path.join(OUT, nama), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes((np.clip(a, -1, 1) * 32767).astype("<i2").tobytes())


def tulis_ogg(nama, a, rate, q=3):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(rate), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, nama)],
                   input=a.astype(np.float32).tobytes(), check=True)


R = 32000
tulis_ogg("musik_stasiun.ogg", loop_mulus(rata(potong(baca("Backsound_di_stasiun.mp3", R), R, 0.45), -6), R, 2.0), R, 2)
for nama, sumber, a0, a1 in (("jalan_dalam", "Berjalan (Dalam kereta).mp3", 0.2, 10.5),
                             ("jalan_salju", "Berjalan (Tanah & Salju).mp3", 3.0, 15.0),
                             ("lari_dalam", "Berlari (Dalam kereta).mp3", 0.15, 6.95),
                             ("lari_salju", "Berlari (Tanah & Salju).mp3", 3.0, 13.0)):
    tulis_ogg(nama + ".ogg", loop_mulus(rata(potong(baca(sumber, R), R, a0, a1), -4), R, 0.15), R)

R = 22050
# klakson: serangan 0..1,5 s, bagian rata 1,5..5,3 s diulang selama tombol ditahan
h = rata(potong(baca("Klakson.mp3", R), R, 0.14, 5.45), -2)
a, b, n = int(1.4 * R), int(5.1 * R), int(0.12 * R)
k = np.linspace(0, 1, n)
h[b - n:b] = h[b - n:b] * np.sqrt(1 - k) + h[a - n:a] * np.sqrt(k)
tulis_wav("klakson.wav", tepi(h[:b], R, 0.03, 0.001), R)
tulis_wav("klik.wav", tepi(rata(potong(baca("Click_button_sound_v1.mp3", R), R, 0.085, 0.24), -4), R, 0.002, 0.04), R)
tulis_wav("makan.wav", tepi(rata(potong(baca("Makan (Renyah).mp3", R), R, 0.52), -2), R), R)
tulis_wav("minum.wav", tepi(rata(potong(baca("Minum (Telan).mp3", R), R, 0.2, 0.8), -2), R), R)

for f in sorted(os.listdir(OUT)):
    print("%8d %s" % (os.path.getsize(os.path.join(OUT, f)), f))
