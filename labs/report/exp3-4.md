# Exp 3 e Exp 4: router Linux, router comercial e NAT

## Corpo

**Bancadas.** A Exp 3 foi feita na bancada 6 (172.16.60.0/24 e 172.16.61.0/24, 04/12). A Exp 4 começou na bancada 6 (passo 3) e foi repetida a 07/12 nas bancadas 7 (172.16.70/71) e 8 (172.16.80/81), porque a bancada 6 não estava livre. Os endereços seguem o mesmo esquema com Y = 6, 7 ou 8. Os MACs de cada bancada estão no Anexo B1.

### Exp 3: tuxY4 como router Linux

**Arquitetura e objetivo.** O tuxY4 liga-se às duas bridges: eth1 = .Y0.254 na bridgeY0 e eth2 = .Y1.253 na bridgeY1. Com forwarding ativo, passa a encaminhar entre as duas sub-redes. O objetivo é ver o que muda e o que se mantém num salto L3.

**Comandos principais** (lista completa no Anexo B2):
```bash
# tux64
ifconfig eth2 172.16.61.253/24
sysctl net.ipv4.ip_forward=1
sysctl net.ipv4.icmp_echo_ignore_broadcasts=0
iptables -P FORWARD ACCEPT; iptables -F FORWARD
# tux63 e tux62
route add -net 172.16.61.0/24 gw 172.16.60.254   # tux63
route add -net 172.16.60.0/24 gw 172.16.61.253   # tux62
```

**Que rotas há e o que significam?**
- O tux63 tem a rota ligada 172.16.60.0/24 (gateway 0.0.0.0, flag U). Tem também 172.16.61.0/24 via .60.254 (flags UG): "para a rede 61, entregar ao tux64".
- O tux62 tem o caso simétrico: 172.16.61.0/24 ligada e 172.16.60.0/24 via .61.253.
- O tux64 só tem duas rotas ligadas, uma por interface. Não precisa de rotas estáticas porque está diretamente ligado às duas redes.
- Os três tuxes mantêm a rota default da eth0 para a rede do laboratório.
- Os TTL confirmam as rotas (`exp3_tux3_pings`):
  - o ping a .61.253 (o outro IP do tux64) volta com TTL 64 (fr. 24). É o próprio tux64 que responde, sem encaminhar;
  - o ping a .61.1 (tux62) volta com TTL 63 (fr. 36): houve um salto, no tux64.

**Que informação tem uma entrada da tabela de encaminhamento?**
- Uma entrada tem a forma `<prefixo, máscara → gateway, interface>`, com flags (U, G, H) e métrica.
- Para escolher a rota, usa-se o *longest prefix match*.
- Se a entrada tem gateway, a trama vai para o MAC do gateway. Se não tem, vai diretamente para o MAC do destino.

**Que mensagens ARP se observam e porquê?** Com as tabelas ARP limpas, um ping tux63 → tux62 gera dois pares ARP independentes, um em cada bridge:
- **bridge60** (`exp3-if_e1_tux4`):
  - fr. 1: o tux63 (8c:90:2d:fd:9a:47) pergunta em broadcast *Who has 172.16.60.254?*. Pergunta pelo gateway e **não** pelo tux62, porque o destino está fora da sua rede;
  - fr. 2: o tux64.eth1 responde que está em ec:75:0c:c2:17:49.
- **bridge61** (`exp3-if_e2_tux4`):
  - fr. 23: o tux64.eth2 (ec:75:0c:c2:3d:00) pergunta *Who has 172.16.61.1?* para entregar o pacote;
  - fr. 24: o tux62 responde que está em 8c:90:2d:fd:a6:09.
- Cerca de 5 s depois aparecem ARPs no sentido inverso, enviados em **unicast** (e1 fr. 11–12, e2 fr. 35–36). É a verificação de vizinhança do Linux (NUD), que confirma a entrada em cache sem broadcast.

**Que ICMP se observam e porquê?** Aparecem apenas Echo Request (tipo 8) e Echo Reply (tipo 0), com seq 1–4 e o mesmo id 0x424c nas duas interfaces. Não há Redirects nem erros: cada host tem a rota correta e o tux64 encaminha para uma interface diferente da de entrada.

**Que IPs e MACs têm os pacotes ICMP e porquê?**

| Troço | MAC origem → destino | IP origem → destino | TTL |
|---|---|---|---|
| bridge60, pedido (e1 fr. 3) | tux63 9a:47 → tux64.eth1 17:49 | 172.16.60.1 → 172.16.61.1 | 64 |
| bridge61, pedido (e2 fr. 25) | tux64.eth2 3d:00 → tux62 a6:09 | 172.16.60.1 → 172.16.61.1 | **63** |
| bridge61, resposta (e2 fr. 26) | tux62 a6:09 → tux64.eth2 3d:00 | 172.16.61.1 → 172.16.60.1 | 64 |
| bridge60, resposta (e1 fr. 4) | tux64.eth1 17:49 → tux63 9a:47 | 172.16.61.1 → 172.16.60.1 | **63** |

- Os IPs mantêm-se de ponta a ponta, porque identificam os extremos da comunicação (L3).
- Os MACs mudam em cada bridge, porque só têm significado na ligação local (L2). O router reescreve o cabeçalho Ethernet e decrementa o TTL em 1 (RFC 1812 §5.3.1).

### Exp 4: router comercial (MikroTik), rotas estáticas, ICMP Redirect e NAT

**Arquitetura e objetivo.**
- O RC liga a ether2 à bridgeY1 (.Y1.254) e a ether1 à rede do laboratório 172.16.1.0/24 (172.16.1.Y1). É aí que estão o servidor FTP 172.16.1.10 e a saída para a Internet.
- Objetivos:
  1. rotas estáticas entre 3 redes;
  2. o efeito do ICMP Redirect;
  3. o NAT.

**Comandos principais** (Anexo B2):
```text
/system reset-configuration no-defaults=yes
/ip address add address=172.16.Y1.254/24 interface=ether2
/ip address add address=172.16.1.Y1/24  interface=ether1
/ip route add dst-address=172.16.Y0.0/24 gateway=172.16.Y1.253
/ip route add dst-address=0.0.0.0/0 gateway=172.16.1.254
/ip firewall nat add chain=srcnat action=masquerade out-interface=ether1
/ip firewall nat disable 0          # passo 6: NAT desligado
```
```bash
route add -net 172.16.1.0/24 gw 172.16.Y0.254                     # tuxY3 (+ Y1.0 via Y0.254)
route add -net 172.16.1.0/24 gw 172.16.Y1.254                     # tuxY4 e tuxY2
sysctl net.ipv4.conf.eth1.accept_redirects=0; sysctl net.ipv4.conf.all.accept_redirects=0  # tuxY2
```

**Como se configura uma rota estática no router comercial?**
- O comando é `/ip route add dst-address=<rede>/<máscara> gateway=<next hop>`, e verifica-se com `/ip route print`. Aparece com a flag **S**; as redes ligadas aparecem como **DAC**.
- O gateway tem de estar numa rede ligada ao RC: aqui é .Y1.253, o tuxY4.
- Verificação (passo 3), feita no tuxY3:
  - o ping ao RC (.61.254) responde com TTL 63 (`exp4-passo3-pings-good`, fr. 45);
  - o MAC de destino é o do tux64.eth1 (ec:75:0c:c2:17:49), não o do RC.
- O pedido chega ao RC pelo tux64, e a resposta só volta graças à rota estática do RC para .60.0/24.

**Que caminhos seguem os pacotes com e sem ICMP Redirect, e porquê?** Teste: o tuxY2 faz ping ao tuxY3 usando o RC como gateway para .Y0.0/24.
- **Redirects desligados** (`exp4-passo4-tux82-redirects-off`, bancada 8; repetido em `…tux72…`, bancada 7):
  - **pedido:** o tux82 (ec:75:0c:c2:3c:f2) envia **sempre para o MAC do RC**, 74:4d:28:eb:24:28 (fr. 2, 5, 7…). O RC reencaminha para o tux84 pela mesma interface;
  - **resposta:** vem **diretamente do tux84.eth2** (8c:86:dd:84:da:a6), com TTL 63 (fr. 3). Isto acontece porque o tux83 responde pela sua própria rota via tux84;
  - o caminho é **assimétrico**: pedido tux82 → RC → tux84 → tux83; resposta tux83 → tux84 → tux82;
  - o RC envia ICMP Redirect (fr. 8, 17, 35: tipo 5, código 1, gateway 172.16.81.253), mas o tux82 ignora-o e o seq 13 (fr. 37) ainda vai para o RC;
  - na bancada 7 o comportamento é idêntico (Redirects em fr. 6, 12, 20, 38).
- **Redirects ligados** (`exp4-passo4-tux82-redirects-on`):
  - fr. 114: o seq 1 vai para o RC;
  - fr. 115: o RC reencaminha-o para o tux84 com TTL 63;
  - **fr. 119:** Redirect 172.16.81.254 → 172.16.81.1, *Redirect for host*, gateway **172.16.81.253**, com o cabeçalho do pedido seq 2 embutido;
  - a partir do seq 3 (fr. 121), o tux82 envia diretamente para 8c:86:dd:84:da:a6 (tux84) e o RC deixa de estar no caminho;
  - fr. 136–137: o tux82 faz ARP a .81.253 para confirmar o novo vizinho.
- **Porquê:**
  - o RC recebe o pacote na ether2 e o próximo salto (.81.253) sai pela mesma interface, na mesma sub-rede da origem. Estas são as condições do RFC 1812 §5.2.7.2 e do RFC 792 para gerar um Redirect;
  - o Redirect é sempre enviado; `accept_redirects` só decide se o **host** o aplica;
  - o tux guarda o novo caminho como exceção na cache de rotas, e não na tabela que `route -n` mostra.

**Como se configura o NAT no router comercial?**
- O comando é `/ip firewall nat add chain=srcnat action=masquerade out-interface=ether1`.
- A configuração de fábrica já tem uma regra masquerade na posição 0, que se desliga com `/ip firewall nat disable 0`.
- `masquerade` é um `srcnat` que usa automaticamente o IP atual da interface de saída.

**O que faz o NAT?**
- Nos pacotes que saem pela ether1, o NAT troca o IP de origem privado (172.16.Y0.x) pelo IP do RC na rede do laboratório (172.16.1.Y1). Em NAPT troca também a porta, ou o *identifier* no caso do ICMP. A tradução fica registada numa tabela.
- Nas respostas, o NAT faz a operação inversa (RFC 3022). Assim, várias máquinas com endereços privados partilham um único endereço "exterior".
- Com o NAT ativo (configuração de fábrica), o ping ao FTP funciona:
  - bancada 7: `exp4-passo3-tux73-pings-bancada7`, fr. 50–59, 4/4 respostas com TTL 62;
  - bancada 8: `exp4-passo3-tux83-pings`, fr. 43–49, 3/3 respostas com TTL 62.
- TTL 62 = 64 − 2 saltos (tuxY4 e RC). O tux só vê o seu próprio IP, porque a tradução acontece depois dele.

**O que acontece quando o tuxY3 pinga o servidor FTP com o NAT desligado, e porquê?**
- Em `exp4-passo7-tux83-ping-ftp-sem-nat` aparecem 16 Echo Request (fr. 15–39, seq 1–16) de 172.16.80.1 para 172.16.1.10, todos para o MAC do tux84.eth1 (8c:86:dd:84:c0:2e). Não há **nenhum** Echo Reply nem erro ICMP.
- Sem NAT, o pedido chega ao servidor com origem privada 172.16.80.1.
- A resposta perde-se: o servidor, ou o seu gateway 172.16.1.254, não tem rota para 172.16.80.0/24. Essa rota existe apenas no RC, que nada anuncia. Como não há erro, quem pinga só vê timeout.
- Ligar o NAT resolve: a origem passa a ser 172.16.1.81, que está na rede do servidor.

## Anexos

### Anexo B1: MACs por bancada (retirados das capturas)

| Bancada | tuxY3 | tuxY4.eth1 | tuxY4.eth2 | tuxY2 | RC.ether2 |
|---|---|---|---|---|---|
| 6 | 8c:90:2d:fd:9a:47 | ec:75:0c:c2:17:49 | ec:75:0c:c2:3d:00 | 8c:90:2d:fd:a6:09 | — |
| 7 | ec:75:0c:c2:3c:ab | ec:75:0c:c2:26:6a | ec:75:0c:c2:2d:ca | ec:75:0c:c2:3c:d1 | 74:4d:28:eb:18:d0 |
| 8 | ec:75:0c:c2:51:c1 | 8c:86:dd:84:c0:2e | 8c:86:dd:84:da:a6 | ec:75:0c:c2:3c:f2 | 74:4d:28:eb:24:28 |

### Anexo B2: comandos completos

**Exp 3 (bancada 6).**
- tux64:
  ```bash
  ifconfig eth1 172.16.60.254/24; ifconfig eth2 172.16.61.253/24
  sysctl net.ipv4.ip_forward=1; sysctl net.ipv4.icmp_echo_ignore_broadcasts=0
  iptables -P FORWARD ACCEPT; iptables -F FORWARD
  ```
- No switch, a eth2 do tux64 entra na bridge61:
  ```text
  /interface bridge port remove [find interface=etherN]
  /interface bridge port add bridge=bridge61 interface=etherN
  ```
- tux63: `route add -net 172.16.61.0/24 gw 172.16.60.254`
- tux62: `route add -net 172.16.60.0/24 gw 172.16.61.253`
- Antes do passo 10: `arp -d <ip>` (ou `ip neigh flush all`) nos três tuxes.

**Exp 4: rotas (tabela da sessão de 04/12, bancada 6).**

| Máquina | Destino → gateway |
|---|---|
| tuxY3 | Y1.0/24 → Y0.254 · 1.0/24 → Y0.254 |
| tuxY4 | 1.0/24 → Y1.254 |
| tuxY2 | Y0.0/24 → Y1.253 · 1.0/24 → Y1.254 |
| RC | Y0.0/24 → Y1.253 (estática); Y1.0 e 1.0 são DAC |

**Exp 4, passo 4 (tuxY2).**
```bash
sysctl net.ipv4.conf.eth1.accept_redirects=0
sysctl net.ipv4.conf.all.accept_redirects=0
route del -net 172.16.Y0.0/24 gw 172.16.Y1.253
route add -net 172.16.Y0.0/24 gw 172.16.Y1.254
ping 172.16.Y0.1 ; traceroute 172.16.Y0.1
route del -net 172.16.Y0.0/24 gw 172.16.Y1.254
route add -net 172.16.Y0.0/24 gw 172.16.Y1.253 ; traceroute 172.16.Y0.1
# redirects ligados, sem rota via tuxY4:
sysctl net.ipv4.conf.eth1.accept_redirects=1; sysctl net.ipv4.conf.all.accept_redirects=1
route del -net 172.16.Y0.0/24 gw 172.16.Y1.253
ping 172.16.Y0.1 ; ip route get 172.16.Y0.1     # mostra a exceção "redirected"
```

**Exp 4, passos 5 a 7.** No tuxY3, `ping 172.16.1.10`; no RC, `/ip firewall nat disable 0` (e `enable 0` para repor).

### Anexo B3: tabela de frames das capturas usadas

| Ficheiro | Bancada | Frames | Conteúdo |
|---|---|---|---|
| exp3/exp3_tux3_pings | 6 | 9–15 / 23–31 / 35–43 | ping .60.254 (TTL 64), .61.253 (TTL 64), .61.1 (TTL 63) |
| exp3/exp3-if_e1_tux4 | 6 | 1–2, 3–10, 11–12 | ARP gw, ICMP (pedidos TTL 64, respostas TTL 63), ARP unicast |
| exp3/exp3-if_e2_tux4 | 6 | 23–24, 25–33, 35–36 | ARP tux62, ICMP (pedidos TTL 63, respostas TTL 64), ARP unicast |
| exp4/exp4-passo3-pings-good | 6 | 15–55 | ping .60.254, .61.253, .61.1, .61.254 (as respostas de 61.x vêm com TTL 63) |
| exp4/exp4-passo3-tux73-pings-bancada7 | 7 | 6–59 | igual ao anterior + FTP 172.16.1.10 (fr. 50–59, TTL 62) |
| exp4/exp4-passo3-tux83-pings | 8 | 6–49 | igual + FTP (fr. 43–49, TTL 62) |
| exp4/exp4-passo4-tux72-redirects-off-bancada7 | 7 | 2–44 | pedidos → RC, respostas ← tux74, Redirect ignorado (fr. 6, 12, 20, 38) |
| exp4/exp4-passo4-tux82-redirects-off | 8 | 2–38 | idem (Redirect em fr. 8, 17, 35) |
| exp4/exp4-passo4-tux82-redirects-on | 8 | 114–137 | pedido via RC → Redirect (fr. 119) → pedidos diretos ao tux84 (fr. 121+) |
| exp4/exp4-passo7-tux83-ping-ftp-sem-nat | 8 | 15–39 | 16 pedidos, 0 respostas |

### Anexo B4: Redirect (fr. 119 de `exp4-passo4-tux82-redirects-on`), campos

- **IP exterior:**
  - 172.16.81.254 → 172.16.81.1, TTL 64, DSCP CS6;
  - ICMP tipo 5, código 1 (*Redirect for host*);
  - Gateway Address 172.16.81.253.
- **Conteúdo embutido:**
  - IP 172.16.81.1 → 172.16.80.1, TTL 63, DF;
  - ICMP Echo Request id 0x3d96, seq 2.

Sugestão: incluir um print do Wireshark deste frame.

## Divergências

1. **Ping ao FTP com NAT.** O pedido dizia que não havia captura com NAT, mas as capturas do passo 3 das bancadas 7 e 8 incluem ping a 172.16.1.10 com resposta (TTL 62). Como o NAT de fábrica estava ativo, estas capturas servem de prova do passo 5. Não há registo explícito do estado do NAT nessa altura: falta um `/ip firewall nat print`. A bancada 6 não tem ping ao FTP.
2. **O Redirect aparece mesmo com os redirects "desligados".** O guia e a wiki dão a entender que, sem redirects, não há Redirect. As capturas mostram que o RC envia Redirects nos dois casos. `accept_redirects` controla apenas a **aceitação** no host (doc. ip-sysctl do kernel). Do lado do RC, quem controla o envio é o `send_redirects` (o RouterOS é baseado em Linux).
3. **O RC não envia um Redirect por pacote.**
   - Com redirects desligados, os Redirects aparecem nos seq 2, 4, 7 e 13 (bancada 7) e nos seq 3, 6 e 12 (bancada 8), com intervalos crescentes. Com redirects ligados, só o seq 2.
   - O RFC 792 sugere um Redirect por datagrama. O RFC 1812 §4.3.2.8 diz que o router SHOULD limitar a taxa de Redirects.
   - O padrão observado é compatível com o *backoff* do kernel Linux. O mecanismo exato no RouterOS não foi confirmado.
4. **TTL dentro do Redirect.** O cabeçalho embutido traz TTL 63, isto é, depois do decremento, e não o 64 original. O RFC 792 pede "the internet header … of the original datagram". O Linux gera o Redirect depois de decrementar o TTL.
5. **Cache de redirects.** O slide 66 (Network-Layer) mostra `ip route show cache`. Desde o Linux 3.6 já não existe cache de rotas: o redirect fica como *nexthop exception* e vê-se com `ip route get <dst>`. Não houve verificação no laboratório.
6. **IP da ether1 do RC.** O texto do guia v7.2 (slide 51) usa 172.16.1.Y9, mas a figura e a wiki usam 172.16.1.Y1. Seguiu-se .Y1. Nenhuma captura mostra a ether1 para o confirmar.
7. **A configuração de fábrica do RC (bancada 8) não foi totalmente limpa.** Em `…redirects-on`, fr. 66 e 101, o RC anuncia MNDP a partir de 192.168.88.1 e CDP com *Port ID: bridge*: é a bridge e o IP de fábrica. Isto não interfere com a 81.0/24, mas contradiz o `reset-configuration no-defaults=yes` recomendado na sessão.
8. **Ruído em `…redirects-on`.** Os fr. 19–49 mostram o tux82 a fazer ARP diretamente para IPs da Canonical (91.189.91.x, 185.125.190.99). Isto significa que tinha momentaneamente uma rota sem gateway (*on-link*) que cobria esses destinos; é provavelmente um passo intermédio de `route del`/`add`. Não afeta a análise, mas deve ser explicado se o print for usado.
9. **Pedido visto pelo tux82 no caminho RC → tux84** (fr. 115). Era unicast e não lhe era destinado. A explicação mais provável é um *flooding* do switch: o MAC 8c:86:dd:84:da:a6 ainda não estava na tabela de MACs da bridge81. Não foi confirmado.

## Fontes

- **Capturas:** `labs/captures/exp3/*` e `labs/captures/exp4/*`, analisadas com `tshark` (frames citados no texto) e indexadas em `labs/1.md`.
- **Guia:** *Lab 2 — Computer Network Configuration*, guia v7.2 EN (27/11/2026), M. Ricardo, F. B. Teixeira, E. N. Almeida. Slides 11–17 (Exp 3–4) e 50–51 (MikroTik).
- **Slides teóricos de RCOM, "Network Layer":**
  - p. 32: função de forwarding;
  - p. 55–59: NAT;
  - p. 61–66: ICMP e Redirect.
- **Slides "Routing":** p. 7 (forwarding vs routing).
- **Wiki pessoal:**
  - *RCOM Lab 2 — Configuração de Rede*;
  - *RCOM Session — Lab 2 Exp 2 a 4 (2026-12-04)*, com rotas, erros do IP .0 e configuração de fábrica do RC;
  - *ICMP — Ping, Traceroute e Redirect*;
  - *ARP, DHCP e NAT*;
  - *Endereçamento IP — CIDR, Subnetting e Longest Prefix Match*.
- **RFCs:**
  - RFC 791 (IP; TTL);
  - RFC 792 (ICMP; Redirect, tipo 5);
  - RFC 1812 §4.3.2.8 (rate limiting), §5.2.7.2 (Redirect: só códigos 1/3; condições de envio) e §5.3.1 (decremento do TTL);
  - RFC 1918 (endereços privados 172.16/12);
  - RFC 3022 (NAT tradicional e NAPT).
- **Documentação:**
  - Linux kernel, *IP Sysctl*: https://docs.kernel.org/networking/ip-sysctl.html (`ip_forward`, `accept_redirects` com a combinação all/interface, `send_redirects`, `icmp_echo_ignore_broadcasts`);
  - MikroTik RouterOS, *NAT*: https://help.mikrotik.com/docs/spaces/ROS/pages/3211299/NAT (srcnat, masquerade);
  - MikroTik RouterOS, *IP Routing* (`/ip route`);
  - `man ip-route`, `man route`, `man sysctl`.
- **Livros:**
  - J. Kurose, K. Ross, *Computer Networking: A Top-Down Approach*, 8.ª ed., cap. 4 (§4.3: IPv4, endereçamento, NAT) e cap. 5 (§5.6: ICMP);
  - A. Tanenbaum, D. Wetherall, *Computer Networks*, 5.ª ed., cap. 5 (§5.6: a camada de rede na Internet: IP, NAT, ICMP).
