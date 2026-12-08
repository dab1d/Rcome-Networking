#!/bin/bash
# Exp 6: extrai os campos TCP/FTP/DNS das capturas grandes para TSV (uma passagem por ficheiro)
# e confirma o desvio de relógio entre tux82 e tux83 pelo TSval do servidor (172.16.1.10).
# Uso: ./extrai.sh [dir_saida]   (por omissão /tmp/rcom-exp6)
set -e
CAP="$(dirname "$0")/../../captures/exp6"
OUT="${1:-/tmp/rcom-exp6}"; mkdir -p "$OUT"
F="-e frame.number -e frame.time_epoch -e ip.src -e ip.dst -e tcp.srcport -e tcp.dstport -e tcp.flags.str
 -e tcp.seq -e tcp.ack -e tcp.len -e tcp.window_size_value -e tcp.window_size
 -e tcp.analysis.retransmission -e tcp.analysis.fast_retransmission -e tcp.analysis.duplicate_ack
 -e tcp.analysis.lost_segment -e tcp.analysis.zero_window -e tcp.analysis.window_full
 -e tcp.analysis.out_of_order -e tcp.options.sack_le -e tcp.options.mss_val -e tcp.options.wscale.shift
 -e ftp.request.command -e ftp.request.arg -e ftp.response.code -e ftp.response.arg
 -e dns.qry.name -e dns.a -e tcp.analysis.bytes_in_flight -e frame.len"
for h in 82 83; do
  tshark -n -r "$CAP/exp6-tux$h-ftp-rcom-iso-abortado.pcapng" -Y "tcp || dns" -T fields -E separator=/t $F > "$OUT/tux$h.tsv" &
done
wait
# débito por segundo (Statistics > I/O Graph em texto)
tshark -n -r "$CAP/exp6-tux83-ftp-rcom-iso-abortado.pcapng" -q -z io,stat,1,"SUM(tcp.len)tcp.len && tcp.srcport==45337","COUNT(tcp.analysis.zero_window)tcp.analysis.zero_window"
tshark -n -r "$CAP/exp6-tux82-ftp-rcom-iso-abortado.pcapng" -q -z io,stat,1,"SUM(tcp.len)tcp.len && tcp.srcport==39555","COUNT(tcp.analysis.zero_window)tcp.analysis.zero_window"
# relógio: TSval (ms) do servidor no SYN-ACK da ligação de controlo em cada captura.
# Ambos os clientes saem pelo NAT do RC com o mesmo IP, logo o servidor usa o mesmo offset de TSval.
for h in 82 83; do
  tshark -n -r "$CAP/exp6-tux$h-ftp-rcom-iso-abortado.pcapng" -c 2000 \
    -Y "ip.src==172.16.1.10 && tcp.flags.syn==1 && tcp.srcport==21" \
    -T fields -e frame.number -e frame.time_epoch -e tcp.options.timestamp.tsval | sed "s/^/tux$h\t/"
done | awk -F'\t' '{d[$1]=$4/1000-$3} END{printf "desvio de relógio tux83-tux82 = %.3f s\n", d["tux82"]-d["tux83"]}'
