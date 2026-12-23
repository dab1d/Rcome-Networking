# Lab 2

## Índice de capturas

Ficheiros em `captures/expN/`. Exp 1 é da bancada 3 (`172.16.30.0/24`). Exp 2–3 e o passo 3 da Exp 4 são da bancada 6 (`172.16.60.0/24` e `172.16.61.0/24`). O resto da Exp 4 foi repetido nas bancadas 7 (`172.16.70/71`) e 8 (`172.16.80/81`). Exp 5–6 são da bancada 8.

| Exp | Ficheiro | Onde | O que mostra |
|---|---|---|---|
| 1 | [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng) | tux3 | ARP request/reply entre .1 e .254 e os pings tux3 → tux4 |
| 2 | [exp2_tux4](captures/exp2/exp2_tux4.pcapng) | tux4 | ping tux4 (.60.254) → tux3 (.60.1) na bridge60 |
| 2 | [ex2_tux3](captures/exp2/ex2_tux3.pcapng) | tux3 | o mesmo ping visto do lado do tux3 (replies) |
| 2 | [exp2-tux4-enviar-bc](captures/exp2/exp2-tux4-enviar-bc.pcapng) | tux4 | tux4 envia o broadcast `ping -b 172.16.60.255` |
| 2 | [exp2-tux3-a-receber-bc-4](captures/exp2/exp2-tux3-a-receber-bc-4.pcapng) | tux3 | tux3 recebe esse broadcast (mesma bridge) |
| 2 | [exp2-tux3-a-enviar-bc](captures/exp2/exp2-tux3-a-enviar-bc.pcapng) | tux4 | tux3 envia o broadcast para 172.16.60.255 |
| 2 | [exp2-tux4-receber-bc-3](captures/exp2/exp2-tux4-receber-bc-3.pcapng) | tux4 | tux4 recebe o broadcast do tux3 |
| 2 | [exp2-tux2-enviar-bc](captures/exp2/exp2-tux2-enviar-bc.pcapng) | tux2 | tux2 envia o broadcast para 172.16.61.255 (bridge61) |
| 2 | [exp2-tux4-n-receber-bc-1](captures/exp2/exp2-tux4-n-receber-bc-1.pcapng) | tux5 | tux4 **não** recebe o broadcast do tux2 (só MNDP/CDP) |
| 2 | [exp2-tux3-a-n-receber-bc-2](captures/exp2/exp2-tux3-a-n-receber-bc-2.pcapng) | tux3 | tux3 **não** recebe o broadcast do tux2 (só STP/LLDP/CDP) |
| 3 | [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) | tux3 | pings tux3 → tux4.eth2 (.61.253, ttl 64) e → tux2 (.61.1, ttl 63) |
| 3 | [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) | tux4 eth1 | ping tux3 → tux2 na bridge60: ARP .60.1/.60.254, replies com ttl 63 |
| 3 | [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng) | tux4 eth2 | o mesmo ping na bridge61: ARP .61.253/.61.1, requests com ttl 63 |
| 4 | [exp4-passo3-pings-good](captures/exp4/exp4-passo3-pings-good.pcapng) | tux3 | passo 3: ping tux3 → RC (.61.254, ttl 63, através do tux4) |
| 4 | [exp4-passo3-tux73-pings-bancada7](captures/exp4/exp4-passo3-tux73-pings-bancada7.pcapng) | tux73 | passo 3 na bancada 7, mais o ping ao FTP 172.16.1.10 (fr. 50–59, ttl 62, com o NAT de fábrica) |
| 4 | [exp4-passo3-tux83-pings](captures/exp4/exp4-passo3-tux83-pings.pcapng) | tux83 | o mesmo na bancada 8 (FTP em fr. 43–49, ttl 62) |
| 4 | [exp4-passo4-tux72-redirects-off-bancada7](captures/exp4/exp4-passo4-tux72-redirects-off-bancada7.pcapng) | tux72 | redirects off: pedidos → RC, respostas ← tux74, Redirect ignorado (fr. 6, 12, 20, 38) |
| 4 | [exp4-passo4-tux82-redirects-off](captures/exp4/exp4-passo4-tux82-redirects-off.pcapng) | tux82 | o mesmo na bancada 8 (Redirect em fr. 8, 17, 35) |
| 4 | [exp4-passo4-tux82-redirects-on](captures/exp4/exp4-passo4-tux82-redirects-on.pcapng) | tux82 | redirects on: 1.º pedido via RC → Redirect (fr. 119) → pedidos diretos ao tux84 (fr. 121+) |
| 4 | [exp4-passo7-tux83-ping-ftp-sem-nat](captures/exp4/exp4-passo7-tux83-ping-ftp-sem-nat.pcapng) | tux83 | passo 7: 16 Echo Request ao FTP sem NAT, 0 respostas (fr. 15–39) |
| 5 | [exp5-tux83-dns-nifeup-google](captures/exp5/exp5-tux83-dns-nifeup-google.pcapng) | tux83 | queries/respostas DNS de `ping nifeup.com` (+ ruído `google.com`, fr. 1174/1175) |
| 6 | [exp6-tux83-ftp-teste-txt-completo](captures/exp6/exp6-tux83-ftp-teste-txt-completo.pcapng) | tux83 | download completo do `teste.txt`: DNS, controlo :21, PASV, dados, FIN, `226`/`QUIT` (fr. 1023–1066) |
| 6 | [exp6-tux33-ftp-teste-txt-basico](captures/exp6/exp6-tux33-ftp-teste-txt-basico.pcapng) | tux33 | **usado no relatório (Parte 1, Fig. 2, Anexo B2):** download de `teste.txt` a 11/12 na bancada 3 (rede 172.16.35.0/24: o professor trocou os IPs para ver se nos sabíamos adaptar): controlo :21 (fr. 21–34), PASV → 39241, dados (fr. 35–44), `226`/`QUIT`/FIN (fr. 45–51); TTL 62. Veio do mail para mim de 11/12 (`exp6.basico.pcapng`) |
| 6 | [exp6-1-controlo-ftp-porta21](captures/exp6/exp6-1-controlo-ftp-porta21.pcapng) | tux82 | recorte: ligação de controlo à porta 21, PASV → porta de dados 39555 (fr. 16) |
| 6 | [exp6-2-inicio-handshakes-zerowindow](captures/exp6/exp6-2-inicio-handshakes-zerowindow.pcapng) | tux82 | recorte: handshakes e ZeroWindow no arranque (fr. 45–48) |
| 6 | [exp6-3-dupack-fast-retransmit](captures/exp6/exp6-3-dupack-fast-retransmit.pcapng) | tux82 | recorte: dup ACKs e fast retransmit (só depois do 7.º dup ACK, fr. 32) |
| 6 | [exp6-4-fim-rst-426-fin](captures/exp6/exp6-4-fim-rst-426-fin.pcapng) | tux82 | recorte: fim do download abortado (RST, `426`, FIN) |
| 6 | [exp6-5-debito-por-100ms](captures/exp6/exp6-5-debito-por-100ms.csv) | tux82 | CSV `t_s,MB_por_s`: débito da ligação de dados em janelas de 100 ms |
| 6 | `exp6-tux83-ftp-rcom-iso-abortado.pcapng` | tux83 | download do ISO abortado; é o `salvar-t6.pcapng` (770 MB, fora do git; em `~/Downloads` e no Drive). O do tux82 já não existe, só os recortes `exp6-1…4` |
| 6 | `exp6-grande3.pcapng` · `david123.pcapng` | tux33/tux32 | **downloads simultâneos** de 11/12 na bancada 3 (o tux32 começa 11 s depois); 19 MB e 2,2 GB, fora do git, em `~/Downloads` (o `david123` também no Drive) |
| 6 | [exp6-6-debito-simultaneo-por-100ms](captures/exp6/exp6-6-debito-simultaneo-por-100ms.csv) | tux33/tux32 | débito das duas ligações no mesmo eixo de tempo; gerado por `report/scripts/simultaneo.py` |

## Outros ficheiros

| Ficheiro | O que é |
|---|---|
| [../README.md](../README.md) | descrição do projeto (cliente FTP + Lab 2) |
| [../ftp/main.c](../ftp/main.c) · [../ftp/Makefile](../ftp/Makefile) | aplicação `download` (URL RFC 1738 → FTP passivo); `make` gera `ftp/download` (ignorado no git) |
| [lab-scripts/lab.sh](lab-scripts/lab.sh) | configura cada tux (`tux3/tux4/tux2`), imprime comandos do switch/RC, `check`, `redirects`, `nat`, `clean`; grava logs em `logs/` |
| [img/exp1-tux33-arp-route.png](img/exp1-tux33-arp-route.png) | screenshot de `arp`/`route` no tux33 (Exp 1) |
| [guia-rapido/guia.tex](guia-rapido/guia.tex) · [guia.pdf](guia-rapido/guia.pdf) | guia rápido para a aula |
| [report/relatorio.tex](report/relatorio.tex) · [relatorio.pdf](report/relatorio.pdf) | relatório final, com a estrutura do guião (s. 23): em cada Exp, objetivo/arquitetura, comandos, logs e respostas; corpo de 7 páginas; lista de ficheiros usados no Anexo D |
| [report/drafts/parte1-exp1-2.md](report/drafts/parte1-exp1-2.md) | rascunho: aplicação FTP + Exp 1–2 (Anexos A) |
| [report/drafts/exp3-4.md](report/drafts/exp3-4.md) | rascunho: Exp 3–4, MACs por bancada, tabela de frames (Anexos B) |
| [report/drafts/exp5-6.md](report/drafts/exp5-6.md) | rascunho: Exp 5–6, débito, TSval, divergências (Anexos C) |
| [report/scripts/extrai.sh](report/scripts/extrai.sh) | `tshark` das capturas grandes da Exp 6 → TSV em `/tmp/rcom-exp6` + desvio de relógio tux82/tux83 |
| [report/scripts/graficos.py](report/scripts/graficos.py) | lê os TSV e gera `report/img/exp6-debito.png` e `exp6-inicio.png` |
| [report/scripts/logs.sh](report/scripts/logs.sh) | `tshark` das tramas citadas → `report/logs/exp1..6.txt` (Anexo E do relatório) |
| [report/img/topologia-guiao.png](report/img/topologia-guiao.png) | topologia recortada do guião (s. 20), Figura 1 |
| [report/scripts/rtt.py](report/scripts/rtt.py) | RTT da ligação de dados pelos timestamps TCP → `report/img/exp6-rtt.png` |
| [report/img/](report/img/) | `exp6-rtt.png` (Fig. 3), `exp6-debito.png` (Fig. 4), `exp6-inicio.png` (Anexo B6) |
| [report/img/a1-a2-tux33-download-wireshark.png](report/img/a1-a2-tux33-download-wireshark.png) | print do tux33 (11/12): terminal do `./download` + Wireshark com as tramas FTP (Anexo B2) |
| [report/img/exp6-tux33-wireshark-ftp.png](report/img/exp6-tux33-wireshark-ftp.png) | recorte da lista de pacotes desse print (Fig. 2, Parte 1) |

---

## Exp 1 — Configurar uma rede IP

_bancada 3_

### 1.1 What are the ARP packets and what are they used for?

_Capturas:_ [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng)

> **Resposta:** Os ARP (Address Resolution Protocol) packets mapeiam os IP (layer 3) para endereços MAC (layer 2) desconhecidos numa mesma rede local.

### 1.2 What are the MAC and IP addresses of ARP packets and why?

_Capturas:_ [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng)

> **Resposta:** O endereço MAC é o indentificador único atribuido a cada adaptador de rede.
>
> O endereço IP é  indentificador único atribuido a um dispositivo especifico atribuido numa rede de computadores para permitir que outros computadores comuniquem com ele.

### 1.3 What packets does the ping command generate?

_Capturas:_ [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng)

> **Resposta:** _por responder_

### 1.4 What are the MAC and IP addresses of the ping packets?

_Capturas:_ [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng)

> **Resposta:** _por responder_

### 1.5 How to determine if a receiving Ethernet frame is ARP, IP, ICMP?

> **Resposta:** _por responder_

### 1.6 How to determine the length of a receiving frame?

> **Resposta:** _por responder_

### 1.7 What is the loopback interface and why is it important?

> **Resposta:** _por responder_

![arp e route no Tux33](img/exp1-tux33-arp-route.png)

---

## Exp 2 — Duas bridges no switch

_bancada 6_

### 2.1 How to configure bridgeY0?

_Capturas:_ [exp2_tux4](captures/exp2/exp2_tux4.pcapng) · [ex2_tux3](captures/exp2/ex2_tux3.pcapng)

> **Resposta:** _por responder_

### 2.2 How many broadcast domains are there? How can you conclude it from the logs?

_Capturas:_ mesma bridge (recebe): [exp2-tux4-enviar-bc](captures/exp2/exp2-tux4-enviar-bc.pcapng) → [exp2-tux3-a-receber-bc-4](captures/exp2/exp2-tux3-a-receber-bc-4.pcapng) · [exp2-tux3-a-enviar-bc](captures/exp2/exp2-tux3-a-enviar-bc.pcapng) → [exp2-tux4-receber-bc-3](captures/exp2/exp2-tux4-receber-bc-3.pcapng) · outra bridge (não recebe): [exp2-tux2-enviar-bc](captures/exp2/exp2-tux2-enviar-bc.pcapng) → [exp2-tux4-n-receber-bc-1](captures/exp2/exp2-tux4-n-receber-bc-1.pcapng) · [exp2-tux3-a-n-receber-bc-2](captures/exp2/exp2-tux3-a-n-receber-bc-2.pcapng)

> **Resposta:** _por responder_

---

## Exp 3 — Router em Linux

_bancada 6_

### 3.1 What routes are there in the tuxes? What are their meaning?

_Capturas:_ [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) (ttl 64 até ao tux4, ttl 63 até ao tux2)

> **Resposta:** _por responder_

### 3.2 What information does an entry of the forwarding table contain?

> **Resposta:** _por responder_

### 3.3 What ARP messages, and associated MAC addresses, are observed and why?

_Capturas:_ [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng)

> **Resposta:** _por responder_

### 3.4 What ICMP packets are observed and why?

_Capturas:_ [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) · [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng)

> **Resposta:** _por responder_

### 3.5 What are the IP and MAC addresses associated to ICMP packets and why?

_Capturas:_ [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng) (o IP mantém-se de ponta a ponta, o MAC muda em cada bridge)

> **Resposta:** _por responder_

---

## Exp 4 — Router comercial e NAT

_bancadas 6, 7 e 8_

### 4.1 How to configure a static route in a commercial router?

_Capturas:_ [exp4-passo3-pings-good](captures/exp4/exp4-passo3-pings-good.pcapng)

> **Resposta:** _por responder_

### 4.2 What are the paths followed by the packets, with and without ICMP redirect enabled, in the experiments carried out and why?

_Capturas:_ off: [exp4-passo4-tux82-redirects-off](captures/exp4/exp4-passo4-tux82-redirects-off.pcapng) · [exp4-passo4-tux72-redirects-off-bancada7](captures/exp4/exp4-passo4-tux72-redirects-off-bancada7.pcapng) · on: [exp4-passo4-tux82-redirects-on](captures/exp4/exp4-passo4-tux82-redirects-on.pcapng)

> **Resposta:** _por responder_

### 4.3 How to configure NAT in a commercial router?

> **Resposta:** _por responder_

### 4.4 What does NAT do?

_Capturas:_ com NAT: [exp4-passo3-tux83-pings](captures/exp4/exp4-passo3-tux83-pings.pcapng) · [exp4-passo3-tux73-pings-bancada7](captures/exp4/exp4-passo3-tux73-pings-bancada7.pcapng) (FTP responde, ttl 62)

> **Resposta:** _por responder_

### 4.5 What happens when tuxY3 pings the FTP server with the NAT disabled? Why?

_Capturas:_ [exp4-passo7-tux83-ping-ftp-sem-nat](captures/exp4/exp4-passo7-tux83-ping-ftp-sem-nat.pcapng)

> **Resposta:** _por responder_

---

## Exp 5 — DNS

_bancada 8_

### 5.1 How to configure the DNS service in a host?

> **Resposta:** _por responder_

### 5.2 What packets are exchanged by DNS and what information is transported?

_Capturas:_ [exp5-tux83-dns-nifeup-google](captures/exp5/exp5-tux83-dns-nifeup-google.pcapng)

> **Resposta:** _por responder_

---

## Exp 6 — Ligações TCP (aplicação FTP)

_bancada 8_

### 6.1 How many TCP connections are opened by your FTP application?

_Capturas:_ [exp6-tux83-ftp-teste-txt-completo](captures/exp6/exp6-tux83-ftp-teste-txt-completo.pcapng)

> **Resposta:** _por responder_

### 6.2 In what connection is transported the FTP control information?

_Capturas:_ [exp6-1-controlo-ftp-porta21](captures/exp6/exp6-1-controlo-ftp-porta21.pcapng)

> **Resposta:** _por responder_

### 6.3 What are the phases of a TCP connection?

_Capturas:_ [exp6-2-inicio-handshakes-zerowindow](captures/exp6/exp6-2-inicio-handshakes-zerowindow.pcapng) · [exp6-4-fim-rst-426-fin](captures/exp6/exp6-4-fim-rst-426-fin.pcapng) · [exp6-tux83-ftp-teste-txt-completo](captures/exp6/exp6-tux83-ftp-teste-txt-completo.pcapng) (fim normal)

> **Resposta:** _por responder_

### 6.4 How does the ARQ TCP mechanism work? What are the relevant TCP fields? What relevant information can be observed in the logs?

_Capturas:_ [exp6-3-dupack-fast-retransmit](captures/exp6/exp6-3-dupack-fast-retransmit.pcapng)

> **Resposta:** _por responder_

### 6.5 How does the TCP congestion control mechanism work? What are the relevant fields? How did the throughput of the data connection evolve along the time? Is it according to the TCP congestion control mechanism?

_Capturas:_ [exp6-5-debito-por-100ms](captures/exp6/exp6-5-debito-por-100ms.csv)

> **Resposta:** _por responder_
>
> ![débito](report/img/exp6-debito.png)
> ![início](report/img/exp6-inicio.png)

### 6.6 Is the throughput of a TCP data connection disturbed by the appearance of a second TCP connection? How?

_Capturas:_ `exp6-grande3` (tux33) e `david123` (tux32), em simultâneo; ver `report/img/exp6-debito-simultaneo.png` e a Exp 6 do relatório

> **Resposta:** _por responder_
