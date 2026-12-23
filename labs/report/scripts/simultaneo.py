#!/usr/bin/env python3
"""Exp 6: débito de dois downloads simultâneos (tux33 e tux32), no mesmo eixo de tempo.

Uso: simultaneo.py                       desenha a partir do CSV
     simultaneo.py <tux33.pcapng> <tux32.pcapng>   refaz o CSV e desenha
O tempo usa a hora de cada captura; os relógios batem a ~1 ms (TSval do servidor, Anexo B7).
"""
import collections, csv, os, subprocess, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
CSV = os.path.join(HERE, "../../captures/exp6/exp6-6-debito-simultaneo-por-100ms.csv")
PNG = os.path.join(HERE, "../img/exp6-debito-simultaneo.png")
PORTS = ("44599", "37371")   # portas de dados do servidor (respostas 227)

def load(cap, port):
    out = subprocess.run(["tshark", "-n", "-r", cap, "-Y", f"tcp.srcport=={port} && tcp.len>0",
                          "-T", "fields", "-e", "frame.time_epoch", "-e", "tcp.len"],
                         capture_output=True, text=True, check=True).stdout
    return [(float(t), int(n)) for t, n in (l.split("\t") for l in out.splitlines())]

if len(sys.argv) == 3:
    flows = [load(c, p) for c, p in zip(sys.argv[1:], PORTS)]
    t0 = flows[0][0][0]                  # t=0: 1.º segmento de dados do tux33
    bins = [collections.Counter() for _ in flows]
    for b, f in zip(bins, flows):
        for t, n in f:
            b[int((t - t0) * 10)] += n
    with open(CSV, "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["t_s", "tux33_MB_s", "tux32_MB_s"])
        for k in range(max(map(max, bins)) + 1):
            w.writerow([f"{k/10:.1f}"] + [f"{b[k]/1e5:.2f}" for b in bins])

rows = [tuple(map(float, r)) for r in list(csv.reader(open(CSV)))[1:]]
t, a, b = zip(*rows)

def mean(col, lo, hi):
    v = [y for x, y in zip(t, col) if lo <= x < hi]
    return sum(v) / len(v)

for lo, hi in ((1, 11), (12, 22.5), (24, 34)):
    x, y = mean(a, lo, hi), mean(b, lo, hi)
    print(f"{lo}-{hi} s: tux33 {x:.1f}  tux32 {y:.1f}  soma {x+y:.1f} MB/s")
assert mean(a, 12, 22.5) < 0.6 * mean(a, 1, 11), "o tux33 devia descer com o 2.º download"

fig, ax = plt.subplots(figsize=(8, 3.1))
ax.axvspan(11.4, 22.8, color="#999999", alpha=.15)
ax.plot(t, a, color="#257de0", lw=2, label="tux33 (1.º download)")
ax.plot(t, b, color="#e8590c", lw=2, label="tux32 (2.º download)")
for x, s in ((5.7, "só o tux33"), (17.3, "os dois ao mesmo tempo"), (29, "só o tux32")):
    ax.text(x, 127, s, ha="center", fontsize=9)
ax.set(xlim=(0, 35), ylim=(0, 138), xlabel="tempo desde o início do 1.º download (s)", ylabel="débito (MB/s)")
ax.grid(alpha=.3)
ax.legend(loc="lower left", bbox_to_anchor=(.03, .05), fontsize=8)
fig.tight_layout()
fig.savefig(PNG, dpi=200)
