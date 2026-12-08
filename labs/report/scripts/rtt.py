#!/usr/bin/env python3
"""RTT da ligação de dados medido no recetor pelo eco dos timestamps TCP (RFC 7323).

RTT ~= (1.º segmento de dados com TSecr=V) - (1.º ACK nosso com TSval=V).
Uso: rtt.py <captura.pcapng> <porta de dados do servidor> <png de saída>
"""
import subprocess, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

cap, port, out = sys.argv[1], sys.argv[2], sys.argv[3]
fields = ["frame.time_relative", "tcp.srcport", "tcp.len",
          "tcp.options.timestamp.tsval", "tcp.options.timestamp.tsecr",
          "tcp.analysis.lost_segment"]
cmd = ["tshark", "-r", cap, "-Y", f"tcp.port=={port}", "-T", "fields",
       "-E", "separator=\t"] + sum((["-e", f] for f in fields), [])
p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)

ack_sent = {}           # TSval do cliente -> instante do 1.º ACK com esse valor
samples, losses = [], []
for line in p.stdout:
    t, sport, ln, tsval, tsecr, lost = (line.rstrip("\n").split("\t") + [""] * 6)[:6]
    if not tsval:
        continue
    t = float(t)
    if sport == port:                       # servidor -> cliente
        if lost:
            losses.append(t)
        if ln and int(ln) > 0 and tsecr:
            t0 = ack_sent.pop(int(tsecr), None)
            if t0 is not None:
                samples.append((t, (t - t0) * 1000))
    else:                                   # ACK do cliente
        ack_sent.setdefault(int(tsval), t)
p.wait()

assert samples, "sem amostras: porta errada ou captura sem timestamps?"
rtts = sorted(r for _, r in samples)
med = rtts[len(rtts) // 2]
print(f"amostras={len(samples)} mediana={med:.2f}ms p5={rtts[len(rtts)//20]:.2f} "
      f"p95={rtts[len(rtts)*19//20]:.2f} perdas={len(losses)}")

fig, ax = plt.subplots(figsize=(7, 2.6))
ax.scatter([t for t, _ in samples], [r for _, r in samples], s=1, color="#2a7ae2")
for t in losses:
    ax.axvline(t, color="#d62728", lw=0.6, alpha=0.6)
ax.set_xlabel("tempo desde o início da captura (s)")
ax.set_ylabel("RTT (ms)")
ax.set_ylim(0, rtts[int(len(rtts) * 0.995)] * 1.1)
ax.grid(alpha=0.3)
fig.tight_layout()
fig.savefig(out, dpi=200)
