#!/usr/bin/env python3
"""Motor sesleri: silindirlerin ateşleme sırasından, egzoz borusundan ve hava gürültüsünden
hesaplanır; kayıt kullanılmaz. Her aile için üç döngü (rölanti, orta, yüksek devir).
    python3 cars/motor.py <çıktı klasörü> [aile ...]
Döngüler tam sayıda çevrimdir ve süzgeçler dengeye oturduktan sonra alınır: eki duyulmaz."""
import sys, os, subprocess, wave
import numpy as np
SR = 32000
# fire: 720 derecede ateşlemeler (açı, sıra); pipes: sıra başına boru gecikmesi ms; edge: vuruşun
# keskinliği; tail: sönümü (çevrim derecesi); drive: doyma; tone: [(Hz, genişlik, kazanç)];
# air: hava gürültüsü; rough: vuruştan vuruşa fark; lope: rölantide yalpalama; cut: alçak geçiren.
even = lambda n: [(720. * i / n, 0) for i in range(n)]
FAM = {
 "i4":     dict(fire=even(4), pipes=[3.1], edge=1.0, tail=52, drive=2.2, tone=[(420, 260, 1.1), (1500, 900, 1.0), (3000, 1400, .5)], air=.16, rough=.07, lope=.1, cut=7000, rpm=(900, 2600, 5800), mech=.10),
 "i4s":    dict(fire=even(4), pipes=[5.2], edge=.6, tail=74, drive=1.5, tone=[(280, 160, 1.1), (900, 420, 1.3), (1900, 700, .5)], air=.10, rough=.10, lope=.18, cut=4200, rpm=(880, 2300, 4800), mech=.16),
 "i5t":    dict(fire=even(5), pipes=[4.3], edge=.9, tail=60, drive=2.4, tone=[(330, 200, 1.4), (1150, 600, 1.1), (2300, 900, .4)], air=.22, rough=.12, lope=.16, cut=5600, rpm=(920, 2500, 5400), mech=.06, sub=.35),
 "i6t":    dict(fire=even(6), pipes=[4.8], edge=.8, tail=56, drive=1.8, tone=[(330, 200, .8), (850, 420, 1.7), (1900, 800, .9)], air=.18, rough=.05, lope=.08, cut=5200, rpm=(800, 2500, 5300), mech=.05),
 "flat6":  dict(fire=[(0, 0), (120, 1), (240, 0), (360, 1), (480, 0), (600, 1)], pipes=[2.7, 3.9], edge=1.1, tail=44, drive=2.6, tone=[(520, 260, 1.2), (1300, 500, 1.3), (3400, 1500, .7)], air=.26, rough=.08, lope=.1, cut=8000, rpm=(920, 2600, 5700), mech=.28),
 "rotary": dict(fire=[(0, 0), (180, 1), (360, 0), (540, 1)], pipes=[2.1, 2.2], edge=1.9, tail=96, drive=4.2, tone=[(650, 300, 1.4), (1750, 600, 1.5), (4200, 1600, .8)], air=.20, rough=.22, lope=.55, cut=9500, rpm=(980, 3000, 6600), mech=.02),
 "v6tt":   dict(fire=[(0, 0), (120, 1), (240, 0), (360, 1), (480, 0), (600, 1)], pipes=[3.6, 4.9], edge=.75, tail=62, drive=2.0, tone=[(210, 130, 1.5), (640, 300, 1.0), (1450, 500, .6)], air=.24, rough=.05, lope=.06, cut=4600, rpm=(800, 2500, 5300), mech=.04),
 "v8":     dict(fire=[(0, 0), (90, 1), (180, 0), (270, 0), (360, 1), (450, 0), (540, 1), (630, 1)], pipes=[4.4, 7.1], edge=.7, tail=88, drive=2.8, tone=[(130, 90, 1.8), (380, 180, 1.2), (950, 400, .5)], air=.12, rough=.14, lope=.34, cut=3600, rpm=(760, 2000, 4300), mech=.05),
 "v8r":    dict(fire=[(90. * i, i % 2) for i in range(8)], pipes=[1.7, 1.9], edge=1.6, tail=40, drive=3.4, tone=[(800, 340, 1.2), (1900, 700, 1.5), (3900, 1300, .8)], air=.20, rough=.09, lope=.22, cut=9000, rpm=(1150, 3000, 6700), mech=.12),
 "v10":    dict(fire=[(72. * i, i % 2) for i in range(10)], pipes=[2.4, 2.6], edge=1.3, tail=34, drive=2.8, tone=[(480, 220, 1.0), (1500, 500, 1.6), (2900, 800, 1.0)], air=.17, rough=.05, lope=.08, cut=8500, rpm=(1000, 3000, 6800), mech=.05),
 "i4t":    dict(fire=even(4), pipes=[3.8], edge=.9, tail=60, drive=2.3, tone=[(240, 150, 1.3), (700, 300, 1.4), (2100, 700, .7)], air=.26, rough=.08, lope=.1, cut=5400, rpm=(870, 2500, 5400), mech=.05),
 "i6c":    dict(fire=even(6), pipes=[5.6], edge=.55, tail=70, drive=1.3, tone=[(200, 120, 1.3), (560, 260, 1.5), (1200, 400, .6)], air=.10, rough=.07, lope=.12, cut=3800, rpm=(740, 2100, 4500), mech=.14),
 "i6r":    dict(fire=even(6), pipes=[1.6], edge=1.7, tail=36, drive=3.6, tone=[(700, 260, 1.0), (2300, 700, 1.7), (4600, 1400, 1.0)], air=.20, rough=.07, lope=.3, cut=9500, rpm=(1200, 3100, 6900), mech=.10),
 "flat4a": dict(fire=[(0, 0), (180, 1), (360, 0), (540, 1)], pipes=[6.4, 7.4], edge=.8, tail=80, drive=1.6, tone=[(180, 90, 1.0), (520, 160, 1.7), (1300, 400, 1.1)], air=.34, rough=.20, lope=.3, cut=4200, rpm=(940, 2000, 4100), mech=.42),
 # Boyları eşit olmayan borular: boksör dörtlünün tekleyen homurtusu.
 "flat4t": dict(fire=[(0, 0), (180, 1), (360, 0), (540, 1)], pipes=[3.4, 8.6], edge=.8, tail=70, drive=2.2, tone=[(150, 90, 1.1), (520, 220, 1.7), (1500, 500, 1.4)], air=.24, rough=.12, lope=.2, cut=4800, rpm=(870, 2600, 5600), mech=.05, bank=[1., .5]),
 "v6":     dict(fire=[(120. * i, i % 2) for i in range(6)], pipes=[2.9, 3.3], edge=1.0, tail=50, drive=2.1, tone=[(300, 150, 1.2), (980, 350, 1.6), (2600, 800, .7)], air=.14, rough=.05, lope=.07, cut=6800, rpm=(880, 2600, 5500), mech=.04),
 "v8t":    dict(fire=[(0, 0), (90, 1), (180, 0), (270, 0), (360, 1), (450, 0), (540, 1), (630, 1)], pipes=[4.9, 5.6], edge=.6, tail=70, drive=1.9, tone=[(110, 70, 1.9), (300, 130, 1.5), (780, 260, .5)], air=.20, rough=.06, lope=.12, cut=3400, rpm=(700, 2200, 4900), mech=.02),
 "v8s":    dict(fire=[(0, 0), (90, 1), (180, 0), (270, 0), (360, 1), (450, 0), (540, 1), (630, 1)], pipes=[3.2, 5.8], edge=1.1, tail=72, drive=3.8, tone=[(170, 100, 1.2), (760, 260, 1.8), (2300, 700, 1.4)], air=.16, rough=.13, lope=.38, cut=5400, rpm=(870, 2300, 5000), mech=.04),
 # Üç silindir: iki devirde üç vuruş, tıkız ve hırıltılı. Dört rotor: devir başına dört eşit ateşleme.
 "i3t":    dict(fire=even(3), pipes=[4.6], edge=.85, tail=74, drive=2.5, tone=[(160, 90, 1.3), (480, 180, 1.8), (1700, 500, .9)], air=.24, rough=.13, lope=.2, cut=5000, rpm=(900, 2700, 5700), mech=.09, sub=.25),
 "flat6t": dict(fire=[(0, 0), (120, 1), (240, 0), (360, 1), (480, 0), (600, 1)], pipes=[3.0, 5.4], edge=.8, tail=58, drive=2.2, tone=[(260, 120, 1.7), (820, 260, 1.6), (2100, 600, .5)], air=.30, rough=.07, lope=.09, cut=5000, rpm=(860, 2600, 5700), mech=.16),
 "rotary4": dict(fire=[(90. * i, i % 2) for i in range(8)], pipes=[1.3, 1.4], edge=2.1, tail=62, drive=4.6, tone=[(900, 300, 1.2), (2600, 700, 1.8), (5200, 1500, 1.2)], air=.16, rough=.18, lope=.5, cut=10500, rpm=(1250, 3400, 7600), mech=.02),
 "v8f":    dict(fire=[(90. * i, i % 2) for i in range(8)], pipes=[2.6, 3.0], edge=1.0, tail=46, drive=2.4, tone=[(330, 140, 1.4), (1100, 320, 1.7), (2700, 700, .9)], air=.26, rough=.06, lope=.1, cut=6400, rpm=(950, 2900, 6400), mech=.03),
 "v12":    dict(fire=[(60. * i, i % 2) for i in range(12)], pipes=[2.2, 2.4], edge=1.1, tail=30, drive=2.2, tone=[(420, 200, .9), (1250, 380, 1.7), (2500, 600, 1.3)], air=.12, rough=.03, lope=.04, cut=7800, rpm=(880, 2900, 6500), mech=.05),
 # Dizel: sert yanma vuruşu ve püskürtme tıkırtısı. Elektrik: "hum" motorun ve dişlinin sesleri.
 "i6d":    dict(fire=even(6), pipes=[6.8], edge=1.5, tail=48, drive=2.6, tone=[(110, 70, 1.9), (420, 160, 1.2), (1500, 500, 1.5), (2900, 800, .8)], air=.34, rough=.16, lope=.14, cut=4600, rpm=(700, 1700, 3200), mech=.42),
 "i4d":    dict(fire=even(4), pipes=[7.6], edge=1.7, tail=40, drive=2.2, tone=[(90, 60, 1.6), (330, 120, 1.5), (1150, 380, 1.3), (3300, 900, 1.1)], air=.24, rough=.18, lope=.2, cut=5200, rpm=(780, 1900, 3600), mech=.55),
 # İki zamanlı: her turda her silindir ateşler; boş gazda düzensiz pat-pat, yükte arı gibi. Sıralı sekiz: uzun borular, pürüzsüz ve derin.
 "i3z":    dict(fire=even(6), pipes=[2.4], edge=1.5, tail=92, drive=3.0, tone=[(540, 150, 1.9), (1250, 260, 1.6), (2700, 600, 1.0)], air=.12, rough=.34, lope=.8, cut=6200, rpm=(1000, 2500, 5000), mech=.04),
 "i8s":    dict(fire=even(8), pipes=[8.2], edge=.65, tail=84, drive=2.4, tone=[(150, 70, 1.8), (470, 140, 1.7), (1000, 260, .7), (2100, 420, .5)], air=.16, rough=.10, lope=.16, cut=4000, rpm=(650, 1900, 4000), mech=.22),
 # Motosiklet gibi dokuz bin devir: kısa borular, ince ve keskin. Hava soğutmalı V8: kanat gürültüsü, supap tıkırtısı, eşit ateşleme.
 "i4r":    dict(fire=even(4), pipes=[1.9], edge=1.6, tail=38, drive=3.0, tone=[(620, 220, 1.0), (1850, 420, 1.9), (3700, 900, 1.5)], air=.18, rough=.06, lope=.14, cut=9200, rpm=(1100, 3300, 7400), mech=.12),
 "v8a":    dict(fire=[(90. * i, i % 2) for i in range(8)], pipes=[5.2, 6.6], edge=.9, tail=62, drive=2.0, tone=[(200, 80, 1.4), (610, 150, 2.0), (1650, 380, 1.3), (3000, 700, .6)], air=.42, rough=.12, lope=.18, cut=4800, rpm=(780, 2100, 4300), mech=.38),
 # İki sekizli yan yana: bas gürleme ve bol hava. Yatık on iki: boksör gibi iki yana ayrı borular, kuru ve madeni uğultu.
 "w16":    dict(fire=[(45. * i, i % 2) for i in range(16)], pipes=[4.2, 6.0], edge=.7, tail=52, drive=2.9, tone=[(95, 50, 1.9), (310, 110, 1.8), (880, 240, 1.2), (2200, 600, .6)], air=.46, rough=.09, lope=.1, cut=4200, rpm=(740, 2300, 5200), mech=.05),
 "f12":    dict(fire=[(60. * i, i % 2) for i in range(12)], pipes=[2.9, 4.6], edge=1.3, tail=40, drive=2.7, tone=[(270, 100, 1.3), (760, 180, 1.9), (1900, 420, 1.2), (3600, 900, .9)], air=.18, rough=.08, lope=.1, cut=6600, rpm=(930, 2800, 6100), mech=.2),
 "ev":     dict(hum=[(4, .5), (8, .9), (12, .35), (24, .4), (48, .16), (17, .22)], rpm=(700, 4500, 10500)),
}

def loop(name, f, rpm, idle, seed, seconds):
    rng = np.random.default_rng(seed)
    cycle = 120. / rpm                      # iki devir, saniye
    turns = max(4, round(seconds / cycle))
    n = int(round(turns * cycle * SR))
    per = n / turns
    banks = [np.zeros(n) for _ in f["pipes"]]
    gust = np.zeros(n)
    t = np.arange(n)
    slow = 1 + (f["lope"] if idle else f["lope"] * .15) * np.interp(np.arange(turns + 1), np.arange(turns + 1), np.append(rng.uniform(-1, 1, turns), 0))
    slow[-1] = slow[0]
    # Hiçbir motorun silindirleri eşit değildir: değişmeyen küçük farklar homurtuyu verir.
    own = [(1 + rng.normal(0, .17), rng.normal(0, 2.2)) for _ in f["fire"]]
    tail = f["tail"] / 720. * per
    rise = max(1.5, .00022 * SR / f["edge"])
    for k in range(turns):
        for c, (ang, bank) in enumerate(f["fire"]):
            at = (k + (ang + own[c][1]) / 720.) * per + rng.normal(0, .0016 * per * (2.2 if idle else 1))
            amp = f.get("bank", [1., 1.])[bank] * own[c][0] * slow[k] * (1 + rng.normal(0, f["rough"]))
            if f.get("sub") and ang < 1: amp *= 1 + f["sub"]
            m = int(tail * 6)
            i0 = int(np.ceil(at))
            x = np.arange(i0, i0 + m) - at
            p = (1 - np.exp(-x / rise)) * np.exp(-x / tail) * amp
            p -= .42 * amp * np.exp(-((x - tail * 2.6) / (tail * 1.1)) ** 2)   # açılan supabın geri emişi
            np.add.at(banks[bank], np.arange(i0, i0 + m) % n, p)
            np.add.at(gust, np.arange(i0, i0 + m) % n, np.exp(-x / (tail * 1.6)) * amp)
    freq = np.fft.rfftfreq(n, 1. / SR)
    w = 2j * np.pi * freq
    out = np.zeros(n)
    for b, d in zip(banks, f["pipes"]):
        # Borunun iki ucundan yansıma: tarak süzgeci, yüksek sesler her turda söner.
        loss = .62 / (1 + (freq / 2600.) ** 2) ** .5
        B = np.fft.rfft(b - b.mean()) / (1 + loss * np.exp(-w * d * 2e-3))
        out += np.fft.irfft(B * np.exp(-w * d * 1e-3), n)
    out /= np.std(out) + 1e-9
    noise = rng.normal(0, 1, n)
    N = np.fft.rfft(noise) * (freq / 900.) ** .5 / (1 + (freq / 3800.) ** 2)
    noise = np.fft.irfft(N, n); noise /= np.std(noise)
    out += noise * (gust / gust.max()) * f["air"] * (1.6 if not idle else 1.0) * 1.8
    out = np.tanh(out * f["drive"] * (.55 if idle else .8)) + .12 * out
    O = np.fft.rfft(out)
    shape = .35 + sum(g * np.exp(-.5 * ((freq - c) / wd) ** 2) for c, wd, g in f["tone"])
    shape *= 1 / (1 + (freq / f["cut"]) ** 4) ** .5 * (freq / 45.) ** 2 / (1 + (freq / 45.) ** 2)
    out = np.fft.irfft(O * shape, n)
    out /= np.std(out)
    # Supap ve zincir tıkırtısı.
    tick = np.zeros(n)
    count = len(f["fire"]) * 2 * turns
    for i in range(count):
        at = int(i * n / count + rng.normal(0, 6)) % n
        m = 90
        s = np.sin(np.arange(m) * 2 * np.pi * rng.uniform(3200, 5200) / SR) * np.exp(-np.arange(m) / 16.) * rng.uniform(.5, 1)
        np.add.at(tick, np.arange(at, at + m) % n, s)
    out += tick * f["mech"] * (3.2 if idle else 1.8)
    return out

def hum(f, rpm, idle, seed, seconds):
    """Elektrik motoru: devrin katlarında ince sesler, hafif dalgalanan şiddet, az hava."""
    rng = np.random.default_rng(seed)
    turns = max(4, round(seconds * rpm / 60.))
    n = int(round(turns * 60. / rpm * SR))
    t = np.arange(n) / n
    x = np.zeros(n)
    for order, amp in f["hum"]:
        k = order * turns
        if k > n * .4: continue
        slow = 1 + .18 * np.sin(2 * np.pi * (rng.integers(1, 5) * t + rng.random()))
        hz = order * rpm / 60.
        x += amp * slow * np.sin(2 * np.pi * (k * t + rng.random())) / (1 + (hz / 3000.) ** 2) ** .5
        # Yan bantlar: mıknatısların geçişi sesi pürüzlendirir.
        for d in (-1, 1): x += .16 * amp * np.sin(2 * np.pi * ((k + d * turns) * t + rng.random())) / (1 + (hz / 3000.) ** 2) ** .5
    freq = np.fft.rfftfreq(n, 1. / SR)
    air = np.fft.irfft(np.fft.rfft(rng.normal(0, 1, n)) * np.exp(-.5 * ((freq - 900) / 700) ** 2), n)
    return x / np.std(x) + (.35 if idle else .22) * air / np.std(air)

def save(x, path, rms):
    x = x - x.mean()
    x = x / np.sqrt(np.mean(x ** 2)) * rms
    x = np.tanh(x * 1.05) / 1.05
    raw = path[:-4] + ".wav"
    with wave.open(raw, "wb") as o:
        o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR)
        o.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw, "-c:a", "libvorbis", "-q:a", "3", path], check=True)
    os.remove(raw)

def shots(out):
    rng = np.random.default_rng(5)
    # Turbo ıslığı: dar bantlı, hafif titreyen hava; döngü.
    n = SR * 2
    freq = np.fft.rfftfreq(n, 1. / SR)
    N = np.fft.rfft(rng.normal(0, 1, n))
    whistle = np.fft.irfft(N * (np.exp(-.5 * ((freq - 3100) / 28) ** 2) * 9 + np.exp(-.5 * ((freq - 6200) / 60) ** 2) * 2 + .16 * np.exp(-.5 * ((freq - 2400) / 1500) ** 2)), n)
    save(whistle, out + "/turbo_whistle.ogg", .16)
    # Gaz kesilince boşalan basınç.
    m = int(SR * .42); t = np.arange(m) / SR
    N = np.fft.rfft(rng.normal(0, 1, m)); fr = np.fft.rfftfreq(m, 1. / SR)
    hiss = np.fft.irfft(N * np.exp(-.5 * ((fr - 3300) / 1700) ** 2), m)
    flutter = 1 - .55 * (np.sin(2 * np.pi * 27 * t * (1 - .35 * t)) > .1)
    env = np.minimum(1, t / .012) * np.exp(-t / .13)
    save(np.append(hiss * env * flutter, 0), out + "/turbo_sigh.ogg", .13)
    # Egzoz patlamaları.
    for k in range(3):
        m = int(SR * .3); t = np.arange(m) / SR; x = np.zeros(m)
        for at in np.sort(rng.uniform(0, .11, [1, 2, 3][k])):
            i = int(at * SR); q = t[:m - i]; a = rng.uniform(.6, 1)
            x[i:] += a * (rng.normal(0, 1, m - i) * np.exp(-q / .012) + 1.6 * np.sin(2 * np.pi * (170 - 60 * k * .3) * q) * np.exp(-q / .03))
        X = np.fft.rfft(x); fr = np.fft.rfftfreq(m, 1. / SR)
        x = np.fft.irfft(X / (1 + (fr / 3200.) ** 2), m) * np.exp(-t / .16)
        save(np.append(x, 0), out + "/exhaust_pop%d.ogg" % k, .15)

if __name__ == "__main__":
    out = sys.argv[1]; pick = sys.argv[2:] or list(FAM)
    for i, name in enumerate(FAM):
        if name not in pick: continue
        f = FAM[name]
        for k, (what, sec) in enumerate([("idle", 2.6), ("low", 2.0), ("high", 1.6)]):
            save((hum(f, f["rpm"][k], k == 0, 100 * i + k, sec) if "hum" in f else loop(name, f, f["rpm"][k], k == 0, 100 * i + k, sec)), "%s/motor_%s_%s.ogg" % (out, name, what), .17)
    if not sys.argv[2:]: shots(out)
