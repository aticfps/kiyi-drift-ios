"""Çok oyunculu denemesi: birkaç oyunu birbirine bağlar, araya gecikme ve paket kaybı koyar,
arabaların öteki telefonlarda nerede göründüğünü sahibinin söylediğiyle karşılaştırır.
  python3 tests/net.py <godot> <kip> <konuk sayısı> [gecikme ms] [kayıp %] [net.gd seçenekleri; kop=sn son konuğa gider]
"""
import os, random, re, select, socket, statistics, subprocess, sys, threading, time, heapq

godot, mode, guests = sys.argv[1], sys.argv[2], int(sys.argv[3])
delay, loss = float(sys.argv[4]) / 1000 if len(sys.argv) > 4 else 0, float(sys.argv[5]) / 100 if len(sys.argv) > 5 else 0
more = sys.argv[6:]
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
base = 20000 + os.getpid() % 2000 * 10


def bridge(near, far, stop):
    """Bir kapıyı ötekine bağlar; her paket gecikir, bazısı kaybolur."""
    front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    front.bind(("127.0.0.1", near))
    backs, queue, count = {}, [], 0
    while not stop.is_set():
        now = time.time()
        while queue and queue[0][0] <= now:
            _, _, out, data, to = heapq.heappop(queue)
            out.sendto(data, to)
        wait = min(.02, max(0, queue[0][0] - now)) if queue else .02
        for s in select.select([front] + list(backs.values()), [], [], wait)[0]:
            try:
                data, who = s.recvfrom(65536)
            except OSError:
                continue
            if s is front:
                if who not in backs:
                    backs[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                out, to = backs[who], ("127.0.0.1", far)
            else:
                out, to = front, next(k for k, v in backs.items() if v is s)
            if random.random() < loss:
                continue
            count += 1
            heapq.heappush(queue, (time.time() + delay * random.uniform(.6, 1.5), count, out, data, to))


stop = threading.Event()
for k in (0, 1):
    threading.Thread(target=bridge, args=(base + 5 + k, base + k, stop), daemon=True).start()
names = ["KUR"] + ["K%d" % (i + 1) for i in range(guests)]
runs = []
for i, name in enumerate(names):
    extra = [m for m in more if not m.startswith(("kop=", "kur_kop=")) or m.startswith("kop=") and i == guests]
    extra += ["kop=" + m[8:] for m in more if m.startswith("kur_kop=") and i == 0]
    if any(m.startswith("kur_kop=") for m in more) and i:
        extra.append("kapanir=1")
    if any(m.startswith("kop=") for m in more) and i == 0:
        extra.append("kalan=%d" % guests)
    runs.append(subprocess.Popen([godot, "--headless", "--path", here, "--script", "res://tests/net.gd", "--",
                                  "guest" if i else "host", name, str(guests + 1), mode, "port=%d" % (base + (5 if i else 0)), *extra],
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
texts = []
for r in runs:
    try:
        texts.append(r.communicate(timeout=230)[0])
    except subprocess.TimeoutExpired:
        r.kill()
        texts.append(r.communicate()[0] + "\nZAMAN DOLDU")
stop.set()
wrong = 0
truth, seen, starts, results, lines, sky = {}, [], {}, {}, {}, {}
for name, text in zip(names, texts):
    for line in text.splitlines():
        w = line.split()
        if "HATA" in line or "ERROR" in line and "still in use" not in line or "ZAMAN DOLDU" in line:
            wrong += 1
            print(line)
        if len(w) > 2 and w[1] == "YER":
            t, who, own, x, y = float(w[2]), int(w[3]), int(w[4]), float(w[5]), float(w[6])
            if own:
                truth[t, who] = x, y, float(w[8])
            else:
                seen.append((t, who, x, y, name))
        elif len(w) > 2 and w[1] == "BASLA":
            starts[name] = float(w[2]) - float(w[3])
        elif len(w) > 2 and w[1] in ("SONUC", "DIZI", "HAVA"):
            {"SONUC": results, "DIZI": lines, "HAVA": sky}[w[1]][name] = line.split(" ", 2)[2]
    if "BITTI" not in text:
        wrong += 1
        print(name, "yarım kaldı:", text[-600:])
gaps = [((x - truth[t, w][0]) ** 2 + (y - truth[t, w][1]) ** 2) ** .5 for t, w, x, y, _ in seen if (t, w) in truth]
if gaps:
    gaps.sort()
    print("görünen yer ile gerçek yer arası: ortanca %.2f m, %%95 %.2f m, en çok %.2f m (%d ölçüm)" % (statistics.median(gaps), gaps[int(len(gaps) * .95)], gaps[-1], len(gaps)))
    if statistics.median(gaps) > .8:
        wrong += 1
        print("HATA arabalar yanlış yerde")
else:
    wrong += 1
    print("HATA hiç ortak ölçüm yok")
if starts:
    print("başlama farkı %.0f ms" % (1000 * (max(starts.values()) - min(starts.values()))))
if len(set(lines.values())) != 1:
    wrong += 1
    print("HATA dizilişler farklı", lines)
if len(set(results.values())) > 1:
    wrong += 1
    print("HATA sonuçlar farklı", results)
skins = [re.search(r"DERI (-?\d+) (\S+)", t) for t in texts]
skins = [(m[1], [float(v) for v in m[2].split(",")]) for m in skins if m]
if skins:
    gap = max(abs(a - b) for one in skins for a, b in zip(one[1], skins[0][1]))
    same = len({k for k, _ in skins}) == 1 and gap < .02
    wrong += not same
    print("%s yolun haritası %d telefonda aynı, aşınma en çok %.3f farklı (en aşınmış yer %.2f)" % ("tamam" if same else "HATA", len(skins), gap, max(skins[0][1])))
print("sonuç", next(iter(results.values()), "-"), "| hava", sky)
print("%d hata" % wrong)
sys.exit(wrong > 0)
