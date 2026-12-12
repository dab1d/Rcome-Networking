#!/usr/bin/env bash
# Gera os excertos de logs dos anexos (report/logs/*.txt) a partir das capturas.
# Uso: report/scripts/logs.sh   (de qualquer pasta)
set -eu   # sem pipefail: o head corta o tshark de propósito
cd "$(dirname "$0")/../.."          # labs/
C=captures; O=report/logs; mkdir -p "$O"

# Tramas de uma captura: nº | origem > destino | TTL | protocolo | info
# $1 captura (sem .pcapng), $2 filtro de visualização, $3 'mac' para juntar os MACs
ex() {
  local f="$C/$1.pcapng" flt="$2" mode="${3:-ip}"
  echo "## $1.pcapng"
  tshark -r "$f" -Y "$flt" -T fields -E separator='|' \
    -e frame.number -e eth.src -e eth.dst -e ip.src -e ip.dst -e ip.ttl -e _ws.col.Protocol -e _ws.col.Info |
  awk -F'|' -v m="$mode" '{
      for (i=4;i<=6;i++) sub(/,.*/,"",$i)               # ICMP com datagrama embutido: só o IP de fora
      info=$8; sub(/ \(request in .*/,"",info); sub(/ \(reply in .*/,"",info)
      gsub(/, ttl=[0-9]+/,"",info); sub(/seq=[0-9]+\/[0-9]+/,"&",info)
      if (match(info,/seq=[0-9]+\/[0-9]+/)) { s=substr(info,RSTART,RLENGTH); sub(/\/.*/,"",s); info=substr(info,1,RSTART-1) s substr(info,RSTART+RLENGTH) }
      gsub(/  +/," ",info)
      src=$4; dst=$5; if (src=="") { src=$2; dst=$3 }      # tramas sem IP (ARP, STP): MACs
      if (m=="mac" && $4!="") { src=$2 " " $4; dst=$3 " " $5 }
      w=(m=="mac")?31:15; lim=(m=="mac")?48:70
      if (length(info)>lim) info=substr(info,1,lim) "..."
      printf "%5s  %-" w "s > %-" w "s %3s %-5s %s\n",$1,src,dst,$6,$7,info }'
  echo
}

ex exp1/arp-request-exp1-tux3 'frame.number in {13..18} || frame.number in {31, 32}' mac > "$O/exp1.txt"

{ ex exp2/ex2_tux3 'frame.number==1'
  ex exp2/exp2-tux2-enviar-bc 'frame.number in {1, 2}'
  ex exp2/exp2-tux4-receber-bc-3 'icmp' | head -5; echo
  echo "## exp2/exp2-tux3-a-n-receber-bc-2.pcapng (protocolos de toda a captura)"
  tshark -r "$C/exp2/exp2-tux3-a-n-receber-bc-2.pcapng" -T fields -e _ws.col.Protocol | sort | uniq -c |
    awk '{printf "  %-6s %s tramas\n",$2,$1} END{print "  ICMP   0 tramas"}'; } > "$O/exp2.txt"

{ ex exp3/exp3-if_e1_tux4 'frame.number in {1..4}' mac
  ex exp3/exp3-if_e2_tux4 'frame.number in {23..26}' mac; } > "$O/exp3.txt"

{ ex exp4/exp4-passo3-pings-good 'frame.number in {45, 46}' mac
  ex exp4/exp4-passo4-tux82-redirects-off 'icmp && frame.number in {2..8}' mac
  ex exp4/exp4-passo4-tux82-redirects-on 'icmp && frame.number in {114..122}' mac
  ex exp4/exp4-passo3-tux83-pings 'frame.number in {43, 44}'
  ex exp4/exp4-passo7-tux83-ping-ftp-sem-nat 'icmp && frame.number in {15..25}'; } > "$O/exp4.txt"

ex exp5/exp5-tux83-dns-nifeup-google 'frame.number in {970..977}' > "$O/exp5.txt"

{ ex exp6/exp6-3-dupack-fast-retransmit 'frame.number in {13..17} || frame.number in {29..33} || frame.number==39'
  ex exp6/exp6-4-fim-rst-426-fin 'frame.number in {8..13}'; } > "$O/exp6.txt"

wc -l "$O"/*.txt
