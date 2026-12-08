#!/usr/bin/env python3
"""Exp 6: gráficos de débito a partir dos TSV de extrai.sh.
Uso: python3 graficos.py [dir_tsv]   (por omissão /tmp/rcom-exp6)
Gera ../img/exp6-debito.png e ../img/exp6-inicio.png e imprime o débito por segundo."""
import csv, sys, os, collections
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

D = sys.argv[1] if len(sys.argv) > 1 else "/tmp/rcom-exp6"
IMG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "img")
# início de cada captura (capinfos "Earliest packet time") e porta de dados do servidor (PASV)
CAPS = {"tux83": (1796685972.358217235, "45337", "#257de0"),
        "tux82": (1796685612.314830063, "39555", "#f47230")}

def load(h):
    t0, port, _ = CAPS[h]
    data, acks = [], []  # data: (t, seq, len) servidor->cliente ; acks: (t, ack, win)
    for r in csv.reader(open(f"{D}/{h}.tsv"), delimiter="\t"):
        if r[4] == port and r[9]:
            data.append((float(r[1]) - t0, int(r[7]), int(r[9])))
        elif r[5] == port and r[8] and r[11]:
            acks.append((float(r[1]) - t0, int(r[8]), int(r[11])))
    return data, acks

def rate(data, w):
    b = collections.Counter()
    for t, _, l in data: b[int(t // w)] += l
    ks = range(min(b), max(b) + 1)
    return [k * w for k in ks], [b[k] / w / 1e6 for k in ks]

flows = {h: load(h) for h in CAPS}
assert all(flows[h][0] for h in CAPS), "TSV sem dados da ligação de dados"

for h, (data, _) in flows.items():
    x, y = rate(data, 1.0)
    print(h, "MB/s por segundo:", ", ".join(f"{a:.0f}s={b:.1f}" for a, b in zip(x, y)))

# 1) débito no tempo, cada ligação no relógio da sua captura (mesmo eixo y)
fig, axs = plt.subplots(2, 1, figsize=(8, 5.2), sharey=True)
for ax, h in zip(axs, ("tux83", "tux82")):
    x, y = rate(flows[h][0], 0.1)
    ax.plot(x, y, color=CAPS[h][2], lw=2)
    ax.set_title(f"{h}: ligação de dados (porta {CAPS[h][1]}), janelas de 100 ms", fontsize=10, loc="left")
    ax.set_ylabel("MB/s"); ax.grid(alpha=.3); ax.set_ylim(0, 90)
axs[0].axvspan(10.25, 19.2, color="#999999", alpha=.15)
axs[0].annotate("queda para ~40 MB/s (fluxo concorrente)", (10.3, 82), fontsize=9)
axs[1].set_xlabel("tempo desde o início da captura (s)")
fig.tight_layout(); fig.savefig(f"{IMG}/exp6-debito.png", dpi=150)

# 2) início da ligação: nº de sequência recebido e limite da janela anunciada (ack+win)
fig, axs = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, h in zip(axs, ("tux83", "tux82")):
    data, acks = flows[h]
    s0 = data[0][0]
    d = [(t - s0, (s + l) / 1e3) for t, s, l in data if t - s0 < 0.8]
    a = [(t - s0, (k + w) / 1e3) for t, k, w in acks if t - s0 < 0.8 and t >= s0]
    ax.step([p[0] for p in a], [p[1] for p in a], where="post", color="#666666", lw=1.2, label="ack + janela anunciada")
    ax.plot([p[0] for p in d], [p[1] for p in d], ".", ms=3, color=CAPS[h][2], label="último byte recebido")
    ax.set_title(h, fontsize=10, loc="left"); ax.set_xlabel("s desde o 1.º segmento de dados")
    ax.set_yscale("log"); ax.set_ylim(5, max(p[1] for p in d) * 2); ax.grid(alpha=.3)  # log: vê-se o IW e a paragem a ~100 kB
axs[0].set_ylabel("kB (escala log)"); axs[0].legend(fontsize=8, loc="upper left")
fig.tight_layout(); fig.savefig(f"{IMG}/exp6-inicio.png", dpi=150)
