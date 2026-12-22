#!/usr/bin/env python3
"""Tự tổng hợp tiếng máy xe, tiếng phố và nhạc nền (không dùng mẫu thu của ai) -> assets/sfx/
Cách dùng: python3 tools/make_sounds.py   (cần numpy, ffmpeg)"""
import numpy as np, wave, os, subprocess
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
R = np.random.default_rng(23)

def band(x, sr, lo, hi, soft=0.35):
    """Lọc dải bằng FFT; vòng khép kín nên tiếng lặp không bị khựng."""
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / sr) + 1e-9
    g = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(F * g, len(x))

def norm(x, rms_db):
    x = x * 10 ** (rms_db / 20) / np.sqrt(np.mean(x ** 2))
    return np.tanh(x * 0.9) / 0.9

def save(name, x, sr):
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())

def add_loop(buf, at, s):
    np.add.at(buf, (np.arange(len(s)) + int(at)) % len(buf), s)

def engine(sr=22050):
    # máy bốn thì nhỏ: từng tiếng nổ "bạch bạch" có độ vang của ống pô, mỗi tiếng hơi khác nhau
    fire, n = 28, 42
    L = int(sr * n / fire); b = np.zeros(L)
    t = np.arange(int(sr * 0.09)) / sr
    for k in range(n):
        s = sum(a * np.sin(2 * np.pi * f * t * (1 + R.normal(0, .015))) * np.exp(-t * d)
                for f, a, d in [(165, .8, 45), (330, .7, 60), (610, .45, 90), (1150, .22, 140)])
        s += R.normal(0, 1, len(t)) * np.exp(-t * 160) * .25
        add_loop(b, (k + R.normal(0, .025)) * sr / fire, s * (1 + R.normal(0, .13)))
    save("engine.wav", norm(band(b, sr, 130, 2600), -18), sr)

def street(sr=22050, sec=20):
    # phố: rì rào xa, vài xe máy chạy qua, còi xa, chim sẻ
    L = sr * sec; t = np.arange(L) / sr
    wash = band(R.normal(0, 1, L), sr, 350, 1800)
    wash *= (1 + .35 * np.sin(2 * np.pi * t / sec * 3) + .2 * np.sin(2 * np.pi * t / sec * 7 + 1)) * .5 / wash.std()
    b = wash * .10
    for at, f0, g in [(1.5, 88, .10), (6.2, 112, .08), (11.0, 96, .11), (15.8, 124, .07)]:
        d = 4.2; u = np.arange(int(sr * d)) / sr; x = (u - d / 2) / (d / 2)
        f = f0 * (1 - .09 * np.tanh(x * 5)); ph = 2 * np.pi * np.cumsum(f) / sr
        s = sum(np.sin(ph * k) / k ** .7 for k in range(2, 10)) * np.exp(-(x * 2.6) ** 2)
        add_loop(b, at * sr, s * g * .35)
    for at, f, g in [(4.4, 430, .05), (4.75, 430, .05), (13.6, 370, .04), (18.1, 495, .035)]:
        u = np.arange(int(sr * .22)) / sr
        s = sum(np.sin(2 * np.pi * f * m * u) / m for m in (1, 1.26, 2, 3)) * np.minimum(1, u * 60) * np.minimum(1, (.22 - u) * 25)
        add_loop(b, at * sr, s * g)
    for at in [2.8, 3.05, 3.3, 9.1, 9.3, 14.9, 15.1, 15.4, 15.6]:
        u = np.arange(int(sr * .09)) / sr
        add_loop(b, at * sr, np.sin(2 * np.pi * (3300 * u + 700 * np.sin(u * 60) / 60 * 8)) * np.sin(np.pi * u / .09) ** 2 * .035)
    save("street.wav", norm(band(b, sr, 180, 6000), -22), sr)

def pluck(f, d, sr, bright=.5):
    # dây gảy kiểu đàn tranh (Karplus-Strong)
    n = int(sr * d); p = sr / f - .5; N = int(p); fr = p - N
    ex = R.uniform(-1, 1, N); ex = bright * ex + (1 - bright) * (ex + np.roll(ex, 1)) / 2
    y = np.zeros(n + N + 1); y[:N] = ex
    for i in range(N + 1, n + N + 1):
        a = y[i - N] * (1 - fr) + y[i - N - 1] * fr
        b = y[i - N - 1] * (1 - fr) + (y[i - N - 2] if i - N - 2 >= 0 else 0) * fr
        y[i] = .9965 * .5 * (a + b)
    y = y[N + 1:]
    return y * np.minimum(1, np.arange(n)[::-1] / (sr * .05))

def music(sr=22050):
    # giai điệu tự đặt trên thang năm âm Sol La Si Rê Mi, nhịp vừa, vui và thưa
    S = [67, 69, 71, 74, 76, 79, 81, 83]; hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    beat = 60 / 96
    A = [(4, 1), (3, .5), (4, .5), (5, 1), (3, 1), (2, 1), (1, .5), (2, .5), (3, 2)]
    A2 = [(4, 1), (3, .5), (4, .5), (5, 1), (6, 1), (5, .5), (4, .5), (3, .5), (1, .5), (0, 2)]
    B = [(5, .5), (6, .5), (7, 1), (6, .5), (5, .5), (4, 1), (3, .5), (4, .5), (5, 1), (4, 2)]
    C = [(2, 1), (3, 1), (4, .5), (3, .5), (1, 1), (2, .5), (1, .5), (0, 1), (1, 2)]
    song = A + A2 + B + C + A + A2
    total = sum(d for _, d in song) * beat; L = int(sr * (total + 2.5)); b = np.zeros(L); at = 0
    def put(t, s, g):
        i = int(t * sr); s = s[:L - i]; b[i:i + len(s)] += s * g
    for k, (n, d) in enumerate(song):
        g = .34 * (1 + R.normal(0, .08))
        if d >= 2:   # nốt dài: láy nhẹ phía trước
            put(at * beat - .07, pluck(hz(S[min(n + 1, 7)]), .25, sr), g * .4)
        put(at * beat + R.normal(0, .006), pluck(hz(S[n]), 2.0, sr), g)
        at += d
    bars = int(at // 4); roots = [55, 52, 55, 50, 52, 55, 57, 50, 55, 52, 55, 55]
    for k in range(bars):
        r = roots[k % len(roots)]
        for q, iv, g in [(0, 0, .30), (1, 7, .13), (2, 12, .16), (3, 7, .12)]:
            put((k * 4 + q) * beat, pluck(hz(r + iv), 1.6, sr, .2), g)
        for q in (1, 3):   # phách gỗ
            u = np.arange(int(sr * .06)) / sr
            put((k * 4 + q) * beat, np.sin(2 * np.pi * 1050 * u) * np.exp(-u * 90), .06)
    wet = b.copy()   # vang nhẹ
    for d, g in [(.031, .3), (.047, .25), (.083, .2), (.127, .15), (.193, .1)]:
        k = int(d * sr); wet[k:] += b[:-k] * g
    save("music.wav", norm(band(wet, sr, 90, 7000), -20), sr)
    src, dst = os.path.join(OUT, "music.wav"), os.path.join(OUT, "music.mp3")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-b:a", "64k", dst], check=True); os.remove(src)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    engine(); street(); music()
