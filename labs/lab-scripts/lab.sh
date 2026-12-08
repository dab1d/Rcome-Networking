#!/usr/bin/env bash
# RCOM Lab 2 — configura cada tux e grava os logs para o relatório.
#
#   sudo ./lab.sh tux3 | tux4 | tux2    configura IPs, rotas e sysctl (topologia final, Exp 4–6)
#   ./lab.sh switch | rc                imprime os comandos para colar no GTKTerm
#   sudo ./lab.sh check                 route -n, arp, ping salto a salto     (qualquer tux)
#   sudo ./lab.sh redirects             teste dos ICMP redirects, 3 fases     (tux2)
#   sudo ./lab.sh nat                   ping ao FTP com e sem NAT             (tux3)
#   sudo ./lab.sh clean                 apaga IPs/rotas do lab (volta ao início)
#
# Tudo o que corre fica em logs/<host>-<comando>-<hora>.log.
set -u

# ===================== PREENCHER NA AULA =====================
NA=172.16.60          # rede A (tuxY3 + tuxY4.e1), sem o último octeto
NB=172.16.61          # rede B (tuxY2 + tuxY4.e2 + RC.ether2)
MASK=24
BRA=bridge60; BRB=bridge61
T3=$NA.1; T4A=$NA.254; T4B=$NB.253; T2=$NB.1; RCB=$NB.254
RCLAB=172.16.1.61     # RC ether1 = 172.16.1.Y1
LAB=172.16.1.0/24; LABGW=172.16.1.254; FTP=172.16.1.10; DNS=10.227.20.3
E1=if_e1; E2=if_e2    # nomes das placas nos tuxes
# portas do switch onde entra cada cabo
P3=ether3; P4A=ether4; P4B=ether5; P2=ether2; PRC=ether7
# =============================================================

cmd=${1:-}
mkdir -p "$(dirname "$0")/logs"
log="$(dirname "$0")/logs/$(hostname)-${cmd:-help}-$(date +%H%M%S).log"

run() { echo "\$ $*"; "$@" 2>&1; echo; }          # mostra o comando e o resultado
need_root() { [ "$(id -u)" -eq 0 ] || { echo "corre com sudo"; exit 1; }; }
up() { run ifconfig "$1" up; run ifconfig "$1" "$2/$MASK"; }
route_add() { route -n | grep -q "^${1%/*} .*${2}" || run route add -net "$1" gw "$2"; }
show() { run ip -br addr; run route -n; run arp -n; }

tux3() {
  up $E1 $T3
  route_add $NB.0/$MASK $T4A
  route_add $LAB $T4A
  echo "nameserver $DNS" > /etc/resolv.conf
  show
}
tux4() {
  up $E1 $T4A; up $E2 $T4B
  run sysctl net.ipv4.ip_forward=1
  run sysctl net.ipv4.icmp_echo_ignore_broadcasts=0
  run iptables -P FORWARD ACCEPT; run iptables -F FORWARD
  route_add $LAB $RCB
  echo "nameserver $DNS" > /etc/resolv.conf
  show
}
tux2() {
  up $E1 $T2
  route_add $NA.0/$MASK $T4B
  route_add $LAB $RCB
  echo "nameserver $DNS" > /etc/resolv.conf
  show
}

switch() { cat <<EOF
# --- colar no switch (GTKTerm /dev/ttyS0 115200, admin sem password) ---
/system reset-configuration no-defaults=yes
/interface bridge add name=$BRA
/interface bridge add name=$BRB
/interface bridge port remove [find interface=$P3]
/interface bridge port add bridge=$BRA interface=$P3
/interface bridge port remove [find interface=$P4A]
/interface bridge port add bridge=$BRA interface=$P4A
/interface bridge port remove [find interface=$P2]
/interface bridge port add bridge=$BRB interface=$P2
/interface bridge port remove [find interface=$P4B]
/interface bridge port add bridge=$BRB interface=$P4B
/interface bridge port remove [find interface=$PRC]
/interface bridge port add bridge=$BRB interface=$PRC
/interface bridge port print brief
EOF
}
rc() { cat <<EOF
# --- colar no RC (ether1 -> painel PY.24, ether2 -> switch $PRC) ---
/system reset-configuration no-defaults=yes
/ip address add address=$RCLAB/24 interface=ether1
/ip address add address=$RCB/$MASK interface=ether2
/ip route add dst-address=0.0.0.0/0 gateway=$LABGW
/ip route add dst-address=$NA.0/$MASK gateway=$T4B
/ip firewall nat add chain=srcnat action=masquerade out-interface=ether1
/ip address print
/ip route print
/ip firewall nat print
EOF
}

check() {
  show
  for ip in $T3 $T4A $T4B $T2 $RCB $RCLAB $FTP; do run ping -c 2 -W 1 "$ip"; done
  run traceroute -n "$FTP"
}

redirects() {   # tuxY2
  echo "### fase a: redirects recusados, rota para a rede A pelo RC"
  run sysctl net.ipv4.conf.$E1.accept_redirects=0 net.ipv4.conf.all.accept_redirects=0
  run route del -net $NA.0/$MASK gw $T4B; run route add -net $NA.0/$MASK gw $RCB
  run ip route flush cache
  run ping -c 5 $T3; run traceroute -n $T3; run ip route get $T3
  echo "### fase b: rota pelo tuxY4"
  run route del -net $NA.0/$MASK gw $RCB; run route add -net $NA.0/$MASK gw $T4B
  run traceroute -n $T3
  echo "### fase c: redirects aceites, rota pelo RC"
  run sysctl net.ipv4.conf.$E1.accept_redirects=1 net.ipv4.conf.all.accept_redirects=1
  run route del -net $NA.0/$MASK gw $T4B; run route add -net $NA.0/$MASK gw $RCB
  run ip route flush cache
  run ping -c 5 $T3; run traceroute -n $T3; run ip route get $T3
  echo "### repor a rota pelo tuxY4"
  run route del -net $NA.0/$MASK gw $RCB; run route add -net $NA.0/$MASK gw $T4B
  run route -n
}

nat() {   # tuxY3
  run ping -c 4 $FTP
  read -rp ">>> no RC: /ip firewall nat disable 0   — Enter quando estiver feito " _
  run ping -c 4 -W 1 $FTP
  read -rp ">>> no RC: /ip firewall nat enable 0    — Enter quando estiver feito " _
  run ping -c 4 $FTP
}

clean() {
  for n in "$NA.0/$MASK" "$NB.0/$MASK" "$LAB"; do route del -net "$n" 2>/dev/null; done
  for i in $E1 $E2; do ip addr flush dev "$i" 2>/dev/null; done
  ip neigh flush all; show
}

case $cmd in
  tux3|tux4|tux2|check|redirects|nat|clean) need_root; { echo "# $(date) $(hostname) $cmd"; $cmd; } 2>&1 | tee "$log"; echo "log: $log" ;;
  switch|rc) $cmd ;;
  *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//' ;;
esac
