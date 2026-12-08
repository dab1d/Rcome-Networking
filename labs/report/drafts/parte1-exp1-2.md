# Parte 1 (aplicação de download) + Exp 1 + Exp 2

> Rascunho para o relatório do Lab 2. O `## Corpo` vai para o texto principal (~2,5 páginas). O resto vai para anexo.
> Convenção de citação: `ficheiro#frame`. Os caminhos são relativos a `labs/captures/`.

## Corpo

### 1. Parte 1: aplicação de download FTP

**Objetivo.** A aplicação `download` descarrega um único ficheiro de um servidor FTP (RFC 959). O URL segue o RFC 1738: `ftp://[<user>:<password>@]<host>/<url-path>`. Usa sempre o modo passivo. O ficheiro fica no diretório atual. Se falhar, a aplicação indica a fase em que falhou.

**Arquitetura.** O código está todo em `ftp/main.c` (166 linhas, C99, só com a libc e os sockets BSD). Compila-se com `make` (`gcc -Wall -Wextra`). O `main` percorre as fases do caso de uso por ordem. Em cada fase, um código de resposta inesperado chama `die(fase, resposta)`. Esta função imprime `erro na fase [<fase>]: <última linha do servidor>` e termina com o código 1.

| Fase | O que faz | Respostas aceites |
|---|---|---|
| URL | `parse_url`: confirma o prefixo `ftp://` e separa `user:pass@` (usa o último `@`), `host` e `path`. O nome local é o *basename* do caminho. Sem credenciais, usa `anonymous`/`anonymous`. | — |
| `dns` | `gethostbyname(host)` → `h_addr` → `inet_ntoa`. | — |
| `ligação` | `socket(AF_INET, SOCK_STREAM)` + `connect` à porta 21. O socket é envolvido num `FILE*` (`fdopen`) para ler as respostas linha a linha. | `220` |
| `login` | `USER`. Se a resposta for `331`, segue-se `PASS`. | `230` |
| `type`/`pasv` | `TYPE I` (binário) e `PASV`. A resposta `(h1,h2,h3,h4,p1,p2)` dá o IP de dados e a porta `p1·256+p2`. Abre-se a 2.ª ligação TCP. | `200`, `227` |
| `retr` | `RETR <path>`. | `150` ou `125` |
| `transferência` | Lê o socket de dados até EOF (`read` devolve 0 quando o servidor fecha) e grava com `fwrite`. Lê a resposta final e envia `QUIT`. | `226` ou `250` |

As respostas com várias linhas (`ddd-` … `ddd `) são tratadas em `read_reply`. A função lê até aparecer uma linha com o mesmo código seguido de espaço, como define o RFC 959 (§4.2). Os comandos acabam em `\r\n` (Telnet NVT). Por segurança, a password aparece mascarada (`****`) no output.

**Download bem-sucedido (Anexo A1, A2).** Captura `exp6/exp6-tux83-ftp-teste-txt-completo.pcapng`, feita no tux83 (bancada 8) contra `ftp.netlab.fe.up.pt`, com `rcom:rcom` e o ficheiro `teste.txt`. As 31 tramas FTP mostram o caso de uso completo em 43,5 ms:

- **#1023–1024:** a query DNS `A ftp.netlab.fe.up.pt` é respondida com **172.16.1.10**. É o `gethostbyname`.
- **#1025–1027:** 3-way handshake da ligação de controlo, **172.16.80.1:59400 → 172.16.1.10:21**.
- **#1029:** `220 ProFTPD Server (Debian)`.
- **#1031 → #1033 → #1034 → #1045:** `USER rcom` → `331`, `PASS rcom` → `230`.
- **#1046–1047:** `TYPE I` → `200`.
- **#1048–1049:** `PASV` → `227 Entering Passive Mode (172,16,1,10,155,59)`, ou seja, a porta 155·256+59 = **39739**.
- **#1050–1052:** handshake da **2.ª ligação TCP** (59400 ≠ 56776 → 39739). Fica aberta **antes** do `RETR`, como no código.
- **#1053–1054:** `RETR /var/ftp/pub/pub/teste.txt` → `150 … (6 bytes)`.
- **#1055:** 6 bytes de dados. **#1056:** o servidor fecha os dados com FIN, o que no cliente aparece como o EOF.
- **#1060:** `226 Transfer complete`. **#1062–1066:** `QUIT` → `221` e fecho da ligação de controlo.

Confirma-se que o FTP usa **controlo fora de banda**: os comandos vão pela porta 21 e o ficheiro por outra ligação. A password segue **em claro** (#1034), o que é uma limitação do próprio FTP.

**Testes de erro** (registados na sessão de 05/12):
- password errada → `[login] 530`;
- ficheiro inexistente → `[retr] 550`;
- host inválido → `[dns]`;
- tamanho exato confirmado em `ftp.bit.nl/speedtest/10mb.bin`.

---

### 2. Exp 1: configurar uma rede IP (bancada 3)

**Arquitetura e objetivo.** O tux33 (172.16.30.1) e o tux34 (172.16.30.254) estão ligados ao switch MikroTik, na bridge por omissão, ambos na `172.16.30.0/24`. O objetivo é observar a resolução ARP e o ping numa só sub-rede.

**Comandos principais** (lista completa no Anexo A3):
```
ifconfig if_e1 up; ifconfig if_e1 172.16.30.1/24      # tux33 (.254 no tux34)
route -n; arp -a; arp -d 172.16.30.254; ping 172.16.30.254
```

Captura `exp1/arp-request-exp1-tux3.pcapng` (40 tramas, 24,8 s, no if_e1 do tux33). Endereços: tux33 = `8c:90:2d:fd:a6:12`, tux34 = `ec:75:0c:c2:26:49`.

**Q1. O que são os pacotes ARP e para que servem?** O ARP (RFC 826) traduz um IP de um vizinho na mesma rede para o seu MAC. O tux33 apagou a entrada com `arp -d` e, por isso, antes do 1.º ping teve de perguntar quem tem 172.16.30.254 (#13). O tux34 respondeu (#14). O par ficou guardado na cache, que se vê no `arp -n` (Anexo A4).

**Q2. Que MAC e IP levam os pacotes ARP e porquê?**
- **Request (#13):**
  - Ethernet: `8c:…:a6:12 → ff:ff:ff:ff:ff:ff`;
  - *sender* 172.16.30.1 / `8c:…:a6:12`;
  - *target* 172.16.30.254 / `00:00:00:00:00:00`.

  Vai em **broadcast** porque o tux33 não sabe a quem perguntar. O MAC alvo vai a zeros porque é o valor desconhecido.
- **Reply (#14):**
  - Ethernet: `ec:…:26:49 → 8c:…:a6:12`, em **unicast**;
  - *sender* 172.16.30.254 / `ec:…:26:49`.

  O tux34 já conhece o MAC do tux33, que vinha no campo *sender* do request.
- **#31–32:** o tux34 pergunta "Who has 172.16.30.1?" em **unicast**. Não é descoberta: é a verificação periódica que o Linux faz às entradas da cache (estado NUD *probe*). A diferença está no MAC de destino, que é unicast e não `ff:…`.

**Q3. Que pacotes gera o ping?** O ping gera ICMP **Echo Request** (tipo 8) e **Echo Reply** (tipo 0). Na captura há 9 pares (seq 1–9, #15–#40) com o mesmo `id=0x401a`, cerca de 1 por segundo, e o reply chega ~0,2 ms depois. Antes do 1.º request aparecem os ARP (#13–14).

**Q4. Que MAC e IP levam os pacotes do ping?** O request (#15) vai de 172.16.30.1 para 172.16.30.254, com `8c:…:a6:12 → ec:…:26:49`. O reply troca os dois. Os endereços IP e MAC são os dos próprios hosts, porque a entrega é direta, na mesma sub-rede, e o TTL fica a 64 (não há routers).

**Q5. Como se sabe se uma trama é ARP, IP ou ICMP?** Pelo campo **EtherType** do cabeçalho Ethernet II: `0x0806` = ARP (#13) e `0x0800` = IPv4 (#15). Dentro do IP, o campo **Protocol** = 1 identifica o ICMP (#15). Se o campo tiver valor ≤ 1500, é um *length* IEEE 802.3, seguido de LLC. É o caso do STP do switch (#1, DSAP 0x42), em que o Wireshark não mostra EtherType.

**Q6. Como se sabe o comprimento de uma trama?** O comprimento vem nos metadados da captura (`frame.len`), e não no cabeçalho Ethernet II, que não tem campo de comprimento. Ao nível IP há o *Total Length*.
- **#15:** 98 B = 14 (Ethernet) + 84 (IP *Total Length*) = 20 (IP) + 8 (ICMP) + 56 (dados).
- **ARP enviado (#13):** 42 B = 14 + 28.
- **ARP recebido (#14):** 60 B, com 18 B de *padding*, porque o mínimo Ethernet é 60 B sem FCS (46 B de dados, RFC 894).

O tux vê os seus próprios envios antes de a placa acrescentar o *padding*, e o FCS (4 B) nunca é capturado.

**Q7. O que é a interface loopback e porque é importante?** A `lo` (127.0.0.1/8) é uma interface virtual: tudo o que lá se envia volta à própria máquina, sem passar pela placa. Serve para testar a pilha TCP/IP sem rede e para os serviços locais comunicarem entre si (cliente e servidor no mesmo host). Também dá um endereço que está sempre ativo. Não aparece nas capturas porque o Wireshark só escutou o if_e1.

---

### 3. Exp 2: duas bridges no switch (bancada 6)

**Arquitetura e objetivo.**

| Host | IP | MAC | Porta do switch | Bridge |
|---|---|---|---|---|
| tux63 | 172.16.60.1 | `8c:90:2d:fd:9a:47` | ether3 | bridge60 |
| tux64 | 172.16.60.254 | `ec:75:0c:c2:17:49` | ether4 | bridge60 |
| tux62 | 172.16.61.1 | `8c:90:2d:fd:a6:09` | ether2 | bridge61 |

O objetivo é partir o switch físico em dois switches lógicos e verificar que cada um forma um domínio de broadcast separado.

**Q1. Como se configura a bridge60?** Na consola série do switch (comandos no Anexo A5):
1. `/interface bridge add name=bridge60`;
2. para cada porta, `/interface bridge port remove [find interface=etherN]`, para a tirar da `bridge` por omissão;
3. `/interface bridge port add bridge=bridge60 interface=etherN`, para a adicionar à nova bridge;
4. `/interface bridge port print brief`, para confirmar.

Cada porta só pode estar numa bridge de cada vez, por isso o `remove` vem antes do `add`.

As capturas mostram que a configuração ficou aplicada:
- O LLDP/CDP do switch anuncia a porta como `60/ether3` (`exp2/ex2_tux3`#6–7) e `60/ether4` (`exp2/exp2_tux4`#24). Na Exp 1, com a bridge por omissão, era `bridge/ether8` (`exp1`#3–4).
- Cada bridge corre o seu próprio (R)STP, com **Root Bridge** diferente:
  - na porta do tux63, `32768/0/c4:ad:34:1c:8b:e5` (`ex2_tux3`#1);
  - na porta do tux62, `32768/0/c4:ad:34:1c:8b:e4` (`exp2-tux2-enviar-bc`#2).

**Unicast dentro da bridge.**
- O ping tux64 → tux63 tem resposta (`exp2_tux4`#1–22, 10 pares, TTL 64).
- No passo 5, o tux63 fez ping ao tux62 (172.16.61.1) e **nenhuma** trama para .61.1 aparece no if_e1 (`ex2_tux3`: só há ICMP entre .60.1 e .60.254). Sem rota para a 172.16.61.0/24, o pacote segue pela *default route* da rede de gestão (`if_mng`, 10.227.20.254; Anexo A4) e não tem resposta.

**Q2. Quantos domínios de broadcast há e como se conclui pelos logs?** Há **dois**, um por bridge.
- **Dentro da bridge60:**
  - O `ping -b 172.16.60.255` do tux63 (IP dst .60.255, MAC dst `ff:ff:ff:ff:ff:ff`, `exp2-tux3-a-enviar-bc`#2) chega ao tux64 com o mesmo `id=0x15c1` (`exp2-tux4-receber-bc-3`#1–136, 136 tramas).
  - O broadcast do tux64 (`id=0x12e4`, `exp2-tux4-enviar-bc`#1–19) chega ao tux63 (`exp2-tux3-a-receber-bc-4`#9…, mesmo id e seq).
- **Entre bridges:** o tux62 envia `ping -b 172.16.61.255` (`exp2-tux2-enviar-bc`#1, seq 87–96, 14:49:46–14:49:57). No mesmo intervalo, a captura do tux63 (`exp2-tux3-a-n-receber-bc-2`, 14:49:21–14:50:03, 25 tramas) **só tem tráfego do próprio switch**: STP, CDP, LLDP e MNDP. Não aparece nenhum ICMP. O switch não passa tramas de uma bridge para a outra. Só um router (Exp 3) liga os dois domínios.

Nenhum broadcast teve resposta (0 Echo Reply nas capturas `*-bc*`). O Linux ignora o ping a broadcast por omissão (`net.ipv4.icmp_echo_ignore_broadcasts=1`, uma proteção contra o ataque Smurf). Só na Exp 3 o guia manda pôr este valor a 0. A prova de que o broadcast chega é, por isso, a **receção** do request, e não a resposta.

## Anexos

### Anexo A1: comando e output da aplicação (download bem-sucedido)

```
$ make
gcc -Wall -Wextra -o download main.c
$ ./download ftp://rcom:rcom@ftp.netlab.fe.up.pt/<caminho>/teste.txt
host: ftp.netlab.fe.up.pt  ip: 172.16.1.10
< 220 ProFTPD Server (Debian) [::ffff:172.16.1.10]
> USER rcom
< 331 Password required for rcom
> PASS ****
< 230 User rcom logged in
> TYPE I
< 200 Type set to I
> PASV
< 227 Entering Passive Mode (172,16,1,10,155,59).
ligação de dados: 172.16.1.10:39739
> RETR /var/ftp/pub/pub/teste.txt
< 150 Opening BINARY mode data connection for /var/ftp/pub/pub/teste.txt (6 bytes)
< 226 Transfer complete
> QUIT
< 221 Goodbye.
ok: teste.txt (6 bytes)
```

> **Reconstruído** a partir da captura e do código (os `printf` de `main.c`). O URL exato não ficou registado: o `RETR` com `/var/ftp/…` indica que foi usado um caminho absoluto (`…fe.up.pt//var/ftp/pub/pub/teste.txt`). **Substituir por um print real do terminal.**

### Anexo A2: tramas FTP da captura `exp6/exp6-tux83-ftp-teste-txt-completo.pcapng`

Filtro do Wireshark: `ip.addr==172.16.1.10 || dns.qry.name contains "netlab"`. A captura é *Linux cooked* (SLL, interface "any"), por isso não tem cabeçalho Ethernet nem MACs.

| # | t (s) | Origem → Destino | Info |
|---|---|---|---|
| 1023 | 18,1658 | 10.227.20.83 → 10.227.20.3 | DNS A ftp.netlab.fe.up.pt |
| 1024 | 18,1665 | 10.227.20.3 → 10.227.20.83 | resposta A 172.16.1.10 |
| 1025 | 18,1667 | .80.1:59400 → .1.10:21 | SYN (MSS 1460, WS 1024) |
| 1026 | 18,1673 | .1.10:21 → .80.1:59400 | SYN, ACK |
| 1027 | 18,1673 | → | ACK |
| 1029 | 18,1724 | ← | 220 ProFTPD Server (Debian) |
| 1031 | 18,1726 | → | USER rcom |
| 1033 | 18,1733 | ← | 331 Password required for rcom |
| 1034 | 18,1734 | → | PASS rcom |
| 1045 | 18,2058 | ← | 230 User rcom logged in |
| 1046 | 18,2060 | → | TYPE I |
| 1047 | 18,2066 | ← | 200 Type set to I |
| 1048 | 18,2066 | → | PASV |
| 1049 | 18,2071 | ← | 227 Entering Passive Mode (172,16,1,10,155,59) |
| 1050–1052 | 18,2072 | .80.1:56776 ↔ .1.10:39739 | SYN / SYN,ACK / ACK (ligação de dados) |
| 1053 | 18,2079 | → :21 | RETR /var/ftp/pub/pub/teste.txt |
| 1054 | 18,2084 | ← :21 | 150 Opening BINARY mode data connection (6 bytes) |
| 1055 | 18,2084 | :39739 → :56776 | FTP-DATA 6 bytes |
| 1056–1059 | 18,2084–18,2092 | dados | FIN,ACK (servidor) / ACK / FIN,ACK (cliente) / ACK |
| 1060 | 18,2092 | ← :21 | 226 Transfer complete |
| 1062 | 18,2093 | → :21 | QUIT |
| 1063 | 18,2098 | ← :21 | 221 Goodbye. |
| 1064–1066 | 18,2098–18,2102 | controlo | FIN,ACK / FIN,ACK / ACK |

Totais: controlo 23 tramas (1949 B, 43,5 ms); dados 8 tramas (566 B, 2,0 ms).

> Pôr aqui o print do Wireshark, com o filtro acima, pedido pelo guia ("print-screen of Wireshark logs showing the FTP packets").

### Anexo A3: comandos da Exp 1 (tux33/tux34)

```bash
# tux33
ifconfig if_e1 up
ifconfig if_e1 172.16.30.1/24
# tux34
ifconfig if_e1 up
ifconfig if_e1 172.16.30.254/24
# tux33
ifconfig                 # anotar IP/MAC
route -n ; arp -a
arp -d 172.16.30.254
# Wireshark em if_e1, depois:
ping 172.16.30.254
```

### Anexo A4: tabelas do tux33 (Exp 1) — `labs/Screenshot from 2026-12-02 12-13-22.png`

```
arp -n:   172.16.30.254   ether  ec:75:0c:c2:26:49  C  if_e1
          (+ 10 entradas da rede de gestão 10.227.20.0/24 em if_mng)
route -n: 0.0.0.0      10.227.20.254  0.0.0.0        UG  if_mng
          10.227.20.0  0.0.0.0        255.255.255.0  U   if_mng
          169.254.0.0  0.0.0.0        255.255.0.0    U   if_mng
          172.16.30.0  0.0.0.0        255.255.255.0  U   if_e1
          172.17.0.0   0.0.0.0        255.255.0.0    U   docker0
```

### Anexo A5: comandos da Exp 2 (switch MikroTik CRS326-24G-2S+, RouterOS 7.1.1)

```
/system reset-configuration
/interface bridge add name=bridge60
/interface bridge add name=bridge61
/interface bridge port remove [find interface=ether3]
/interface bridge port add bridge=bridge60 interface=ether3   # tux63
/interface bridge port remove [find interface=ether4]
/interface bridge port add bridge=bridge60 interface=ether4   # tux64
/interface bridge port remove [find interface=ether2]
/interface bridge port add bridge=bridge61 interface=ether2   # tux62
/interface bridge port print brief
```
```bash
# tux62
ifconfig if_e1 up
ifconfig if_e1 172.16.61.1/24
# tux63
ping 172.16.60.254
ping 172.16.61.1
ping -b 172.16.60.255
# tux62
ping -b 172.16.61.255
```

### Anexo A6: resumo das capturas da Exp 1 e da Exp 2

| Ficheiro | Tramas | Duração | Conteúdo relevante |
|---|---|---|---|
| exp1/arp-request-exp1-tux3 | 40 | 24,8 s | 4 ARP (#13, #14, #31, #32), 18 ICMP (9 pares), 13 STP, CDP, LLDP, MNDP, 2 mDNS (IPv6 0x86dd e IPv4) |
| exp2/ex2_tux3 | 59 | 68,1 s | 14 ICMP .60.1↔.60.254, 4 ARP unicast (#37–40), 35 STP |
| exp2/exp2_tux4 | 26 | 9,2 s | 20 ICMP, 4 ARP unicast (#11–14) |
| exp2/exp2-tux3-a-enviar-bc | 598 | 390 s | 381 ICMP → .60.255 (id 0x15c1), 196 STP |
| exp2/exp2-tux4-receber-bc-3 | 140 | 138 s | 136 ICMP de .60.1 → .60.255 (id 0x15c1) |
| exp2/exp2-tux4-enviar-bc | 19 | 16,3 s | 17 ICMP → .60.255 (id 0x12e4) |
| exp2/exp2-tux3-a-receber-bc-4 | 30 | 29,0 s | 15 ICMP de .60.254 → .60.255 (id 0x12e4) |
| exp2/exp2-tux2-enviar-bc | 16 | 10,8 s | 10 ICMP → .61.255 (id 0x26df), STP com root …8b:e4 |
| exp2/exp2-tux3-a-n-receber-bc-2 | 25 | 42,0 s | 0 ICMP; só STP/MNDP/CDP/LLDP |
| exp2/exp2-tux4-n-receber-bc-1 | 2 | 0,6 µs | só MNDP + CDP (ver Divergências) |

Comando usado para extrair os dados:
`tshark -r <f> -T fields -e frame.number -e frame.len -e eth.src -e eth.dst -e eth.type -e _ws.col.Info`

## Divergências

1. **Código RARP.**
   - O guia (slide "Demultiplexing") diz **0x8053**.
   - Os slides teóricos (Network-Layer, slide 25) dizem **0x8035**.
   - O valor correto (registo IANA, RFC 903) é **0x8035**: o guia tem uma gralha.
2. **Loopback na tabela de rotas.**
   - Os slides (Network-Layer) mostram `127.0.0.0 … 255.0.0.0 U … lo` no `route -n`.
   - No tux33 essa linha **não aparece** (Anexo A4). Os Linux atuais põem a rota do loopback na tabela `local` (`ip route show table local`), que o `route -n` não mostra.
3. **Nomes das interfaces.**
   - O wiki (sessão de 02/12 e página do Lab 2) e o guia usam `eth0`/`eth1`.
   - Os tuxes do lab usam **`if_e1`** e **`if_mng`** (captura "on interface if_e1"; Anexo A4).
4. **Nome da bridge nas capturas.**
   - O CDP/LLDP anuncia a porta como `60/ether3`, e não como `bridge60/ether3`. Na Exp 1 aparecia `bridge/ether8`, ou seja, `<nome da bridge>/<porta>`.
   - O grupo confirma que as bridges eram **`bridgeY0`** e **`bridgeY1`** (ex.: `bridge60`). A etiqueta `60/ether3` no LLDP não corresponde ao nome configurado; não se aprofunda.
5. **Prova fraca do "não recebe" no tux64.**
   - `exp2-tux4-n-receber-bc-1` tem só 2 tramas em 0,6 µs (14:49:32,367), **antes** da janela gravada do broadcast do tux62 (14:49:46–57).
   - O ping do tux62 já corria (seq 87 a 14:49:46 ⇒ começou ~14:48:20), mas a captura do tux64 é curta demais para provar alguma coisa.
   - A conclusão dos 2 domínios assenta na captura do tux63 (`-n-receber-bc-2`), que cobre toda a janela. Se possível, repetir a captura no tux64.
6. **Ping a broadcast sem resposta.**
   - O wiki (Lab 2, Exp 2) e o guia dizem "chega ao tux4", mas nunca referem que **não há reply**.
   - As capturas confirmam 0 replies. É o comportamento esperado com `icmp_echo_ignore_broadcasts=1`, que o guia só desliga na Exp 3. Não é uma falha.
7. **Tamanho das tramas enviadas vs recebidas.**
   - A teoria (RFC 894; slides MAC-Sublayer, "minimum frame size") impõe um mínimo de 64 B com FCS (60 B sem FCS).
   - As tramas **enviadas** pelo próprio tux aparecem com 42 B (`exp1`#13, #32): são capturadas antes do *padding* da placa.
   - As **recebidas** aparecem com 60 B. Não é uma contradição, mas convém explicar.
8. **RFC 1738 vs implementação.**
   - O RFC 1738 §3.2 diz que o `url-path` deve ser enviado como uma sequência de `CWD <seg>` seguida de `RETR <nome>`, e que os `%xx` devem ser descodificados.
   - A aplicação envia o caminho inteiro num só `RETR` e não descodifica `%xx`.
   - Com o ProFTPD/vsftpd funciona, mas é uma simplificação. Pelo RFC, o caminho é relativo ao diretório de login, e o `//var/...` usado no teste só funciona porque o servidor aceita caminhos absolutos.
   - O RFC também sugere o e-mail como password anónima; a aplicação usa `anonymous`.
9. **Wiki desatualizado.**
   - A sessão de 05/12 diz que o `main.c` "ainda não teve commit". Já está no commit `55eb1e0`.
   - A sessão de 02/12 diz que o `main.c` "ainda está vazio".
10. **Exemplo do guia.** O URL `ftp.up.pt/.../arch-0.8-base-i686.iso` já não existe (dá `550`, segundo o wiki de 05/12).
11. **RFC 894 (texto).** A frase sobre o máximo diz "minimum length … is 1500 octets". É uma gralha no próprio RFC: quer dizer *maximum*.

## Fontes

**Código e capturas (repo `networking`):**
- `ftp/main.c`, `ftp/Makefile` (commit `55eb1e0`)
- `labs/1.md` (índice de capturas e perguntas)
- `labs/Screenshot from 2026-12-02 12-13-22.png` (`arp -n` e `route -n` do tux33)
- `labs/captures/exp1/arp-request-exp1-tux3.pcapng`
- `labs/captures/exp2/*.pcapng` (9 ficheiros)
- `labs/captures/exp6/exp6-tux83-ftp-teste-txt-completo.pcapng`

**Wiki (`~/Desktop/2Y2S/ESOF/vault/wiki/courses/rcom/`):**
- `RCOM Lab 2 — Configuração de Rede.md`
- `RCOM Session — Lab 2 Exp 1 e 2, ARP, Gateway e Bridges (2026-12-02).md`
- `RCOM Session — Lab 2 Exp 2 a 4, Bridges, Router Linux e RC (2026-12-04).md`
- `RCOM Session — Capturas no Relatório e Aplicação FTP (2026-12-05).md`
- `FTP e Sockets em C.md`, `ARP, DHCP e NAT.md`, `VLANs e 802.1Q.md`, `Ethernet — Hubs, Bridges e Switches.md`

**Moodle (`~/Desktop/2Y2S/ESOF/vault/.raw/rcom-moodle-2026/`):**
- `Lab 2 - Computer Network Configuration/Lab 2 - Guide v7.2 EN (2026-11-27).pdf` (slides 5, 7–10, 23, 27–28, 46–50)
- `Slides das aulas teóricas/Network-Layer.pdf` (Demultiplexing, Loopback, ARP)
- `Slides das aulas teóricas/MAC-Sublayer.pdf` (tamanho mínimo da trama, bridges/switches, VLANs)

**RFCs e documentação:**
- RFC 959, *File Transfer Protocol*: https://www.rfc-editor.org/rfc/rfc959
- RFC 1738, *Uniform Resource Locators* (§3.1, §3.2): https://www.rfc-editor.org/rfc/rfc1738
- RFC 826, *An Ethernet Address Resolution Protocol*: https://www.rfc-editor.org/rfc/rfc826
- RFC 894, *IP over Ethernet* (46/1500 octetos, Type 0x0800, *padding*): https://www.rfc-editor.org/rfc/rfc894
- RFC 903, *RARP* (0x8035): https://www.rfc-editor.org/rfc/rfc903
- RFC 792, *ICMP* (Echo tipos 8/0): https://www.rfc-editor.org/rfc/rfc792
- MikroTik RouterOS, *Bridging and Switching* (`/interface bridge`, `port add`, auto-mac, `protocol-mode=rstp` por omissão): https://help.mikrotik.com/docs/spaces/ROS/pages/328068/Bridging+and+Switching

**Livros:**
- J. Kurose, K. Ross, *Computer Networking: A Top-Down Approach*, 8.ª ed., Pearson, 2021: cap. 6 (§6.4.1 ARP, §6.4.2 Ethernet, §6.4.3 switches, §6.4.4 VLANs). O FTP só aparece na 6.ª ed., §2.3.
- A. Tanenbaum, D. Wetherall, *Computer Networks*, 5.ª ed., Pearson, 2011: §4.3 (Ethernet), §4.8 (bridges/switches, VLANs), §5.6.4 (ARP).
