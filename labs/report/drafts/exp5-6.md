# Exp 5 (DNS) e Exp 6 (ligações TCP)

## Corpo

### Exp 5 — DNS

**Objetivo.** Configurar o resolvedor DNS nos tux e observar a resolução de um nome antes do `ping`.

**Comandos.**
```bash
echo "nameserver 10.227.20.3" > /etc/resolv.conf   # services.netlab.fe.up.pt
ping nifeup.com
```

**Como se configura o DNS num host?** Em Linux, o resolvedor da libc (`gethostbyname`/`getaddrinfo`) lê o servidor em `/etc/resolv.conf`. Basta uma linha `nameserver 10.227.20.3`. Não é preciso reiniciar nada. O `ping` e a nossa aplicação `download` passam a aceitar nomes. A captura confirma o efeito: todas as queries vão para 10.227.20.3, porta UDP 53 (`exp5-tux83-dns-nifeup-google.pcapng`, frames 970/971).

**Que pacotes troca o DNS e que informação transportam?** Cada resolução é um par query/resposta UDP com o mesmo *Transaction ID* (RFC 1035 §4.1). Para `ping nifeup.com` vimos três pares (`exp5-…pcapng`):

| Frames | Pergunta | Resposta |
|---|---|---|
| 970 → 972 | `nifeup.com` tipo **A**, ID 0xcc1f, 72 B | 2 RR A: 188.114.97.5 e 188.114.96.5, TTL 26 s, 104 B, 0,64 ms |
| 971 → 973 | `nifeup.com` tipo **AAAA**, ID 0x7813 | 2 RR AAAA: 2a06:98c1:3120::5 e 2a06:98c1:3121::5 |
| 976 → 977 | `5.97.114.188.in-addr.arpa` tipo **PTR** | **NXDOMAIN** (rcode 3), sem respostas, 1 RR SOA de `darl.ns.cloudflare.com` na secção *authority* |

- A query leva o nome, o tipo (A=1, AAAA=28, PTR=12) e a classe IN, com a flag **RD=1** (recursão pedida).
- A resposta repete a pergunta e junta *resource records* (nome, tipo, classe, TTL, dados). Tem **RA=1** (o servidor faz recursão) e **AA=0**: o 10.227.20.3 não é autoritativo para `nifeup.com`. É o servidor local que resolve iterativamente por nós e guarda em cache (TTL baixo, 26 s; resposta em 0,6 ms).
- A libc pede A e AAAA em paralelo, pela mesma porta de origem (52380). O `ping` usa o primeiro endereço A (frame 974, eco para 188.114.97.5). Depois faz a pesquisa inversa (PTR) para escrever o nome na saída. A resposta negativa traz o SOA para a cache negativa (RFC 2308).
- Na Exp 6 a aplicação `download` resolve `ftp.netlab.fe.up.pt` → **172.16.1.10** da mesma forma (`exp6-tux83-ftp-rcom-iso-abortado.pcapng`, frames 264/265).

### Exp 6 — Ligações TCP com a aplicação FTP

**Objetivo.** Correr o `download` no tux83 e observar as ligações TCP: as fases, o ARQ e o controlo de congestionamento. A seguir, ver o efeito de um segundo download (tux82) no débito.

**Comandos.**
```bash
./download ftp://rcom:rcom@ftp.netlab.fe.up.pt/pub/pub/ubuntu-26.04-desktop-amd64.iso   # tux83, depois tux82
./download ftp://rcom:rcom@ftp.netlab.fe.up.pt/pub/pub/teste.txt                        # download completo
# análise: report/scripts/extrai.sh (tshark -z io,stat) e report/scripts/graficos.py
```

**Quantas ligações TCP abre a aplicação?** Duas por download (passive mode, RFC 959 §4.1.2):
- **controlo:** tux83 172.16.80.1:44488 → 172.16.1.10:**21** (frame 266);
- **dados:** tux83 :35616 → :**45337**, a porta anunciada no `227 Entering Passive Mode (172,16,1,10,177,25)` (frame 279). 177·256+25 = 45337. O SYN segue logo a seguir (frame 280).

No tux82 é igual: a porta 21 e a porta de dados 39555 = 154·256+131 (`exp6-1-controlo-ftp-porta21.pcapng`, frame 16).

**Em que ligação vai a informação de controlo?** Na ligação da porta 21. Lá passam, em texto ASCII, `220`, `USER rcom`/`331`, `PASS rcom`/`230`, `TYPE I`/`200`, `PASV`/`227`, `RETR …`/`150 (6518974464 bytes)` (frames 269–284) e, no fim, `426` ou `226`/`QUIT`/`221`. A ligação de dados só leva o conteúdo do ficheiro. Nota: a password vai em claro (frame 274).

**Fases de uma ligação TCP.**
1. **Estabelecimento (3-way handshake):** SYN → SYN-ACK → ACK. No SYN (frame 280) e no SYN-ACK (281) negoceiam-se as opções **MSS=1460**, **SACK_PERM**, **timestamps** e **window scale** (cliente ×1024, shift 10; servidor ×128, shift 7; RFC 7323). Os SYN consomem um número de sequência.
2. **Transferência de dados:** segmentos com `seq`/`len` e ACKs cumulativos (frames 285 em diante).
3. **Terminação.** Num download completo é normal (`exp6-tux83-ftp-teste-txt-completo.pcapng`): o servidor fecha os dados com FIN (frame 1056), o cliente responde FIN,ACK (1058), segue-se `226` (1060), `QUIT`/`221` (1062/1063) e FIN nos dois sentidos no controlo (1064–1066). No download abortado (Ctrl-C) o cliente fecha o socket de dados com dados por ler. O kernel envia então **RST** (frame 84993, ack=761 944 841, ou seja ~762 MB recebidos) e FIN no controlo (84994). O servidor responde `426 Connection closed; transfer aborted` e FIN (84995/84996). Como o socket já está fechado, o cliente responde com RST (84997/84998). A mesma sequência aparece no tux82 em `exp6-4-fim-rst-426-fin.pcapng`, frames 8–13.

**Como funciona o ARQ do TCP? Campos relevantes?** O TCP usa um ARQ de janela deslizante. Os campos que contam são **Sequence Number** (byte), **Acknowledgment Number** (próximo byte esperado, cumulativo), **Window** (×fator de escala) e as opções **SACK** e **timestamps** (estas dão o RTT para o RTO). A perda deteta-se por ACKs duplicados ou por timeout. No tux82 (`exp6-3-dupack-fast-retransmit.pcapng`):
- O frame 13 confirma ack=195 481. O frame 14 chega com seq=237 473: perdeu-se um bloco de ~42 kB.
- O recetor repete **ack=195 481** em 7 ACKs duplicados (frames 15–29). Cada um traz blocos **SACK** a dizer o que já chegou (ex.: frame 19: SLE=249 057–SRE=331 593 e 237 473–247 609).
- No frame 32 o servidor faz **fast retransmit** de seq=195 481. Os frames 34, 36 e 38 preenchem só os buracos indicados pelo SACK (RFC 2018). O ACK salta para 580 649 (frame 39).

No total (Anexo C2), o tux83 teve 36 segmentos perdidos, 204 dup ACKs e 15 fast retransmits em 762 MB. Só houve 1 retransmissão por temporizador: no frame 300, ~7 ms depois do envio. Não houve timeouts de RTO longos.

**Controlo de congestionamento: como funciona e como evoluiu o débito?** O emissor limita os bytes em voo a min(cwnd, rwnd). A `cwnd` é interna ao emissor e não aparece em nenhum campo. O que se vê no recetor é a janela anunciada (`Window`×escala) e o efeito da `cwnd` no débito. Nos slides, o TCP (Reno) faz *slow start* (×2 por RTT) até ao limiar e depois AIMD: +1 MSS por RTT; com 3 dup ACKs, cwnd/2; com timeout, 1 MSS. O servidor é Linux (ProFTPD/Debian) e usa, por omissão, **CUBIC** (RFC 9438): β=0,7 e crescimento cúbico. Com RTT pequeno, comporta-se como Reno (região *Reno-friendly*, §4.3).

O que se observa no tux83 (Figura C1, `img/exp6-debito.png`; Anexo C1):
- **Início (Figura C2, `img/exp6-inicio.png`):** o primeiro voo tem 14 480 B = **10 MSS** (frames 285+287): IW10, RFC 6928. Logo a seguir, a janela anunciada cai para 2048 e 1024 B (frames 302, 304). O buffer de receção encheu com ~100 kB antes de a aplicação começar a ler. A transmissão pára ~0,12 s (frame 307 reabre a janela). Isto é **controlo de fluxo**, não de congestionamento. Com RTT ≈ 0,53 ms (SYN→SYN-ACK), o slow start dura poucos ms e não se vê com janelas de 100 ms.
- **Regime (6–10 s):** **75,0 MB/s** (≈600 Mbit/s), muito estável (74,2–75,9 por 100 ms). Há perdas esporádicas (1–5 por segundo), cada uma recuperada por fast retransmit. É o patamar de AIMD/CUBIC em que a `cwnd` oscila à volta da capacidade do gargalo. A janela anunciada mantém-se em ~8,8 MB, muito acima do BDP (75 MB/s × 0,53 ms ≈ 40 kB). Não há nenhum zero window. Logo, o débito é limitado pela rede (ou pelo servidor), não pelo recetor.
- Sim, está de acordo com o mecanismo: perdas → redução multiplicativa → recuperação rápida, sem regressar a slow start (não houve RTO).

**Uma segunda ligação TCP perturba o débito? Como?** Sim. Aos **10,25 s** o débito do tux83 cai, no mesmo quarto de segundo, de 75 para **32–37 MB/s** (100 ms: 74,1 → 65,3 → 37,2 → 32,4). Nessa transição há uma rajada de perdas e fast retransmits (frames 34 788, 39 269, 39 291, 39 524). Depois o débito estabiliza em **39–52 MB/s** (média de 1 s: 38,9–52,4) até ~19,1 s, sem novas perdas entre os 11 e os 17 s. A ligação passa a receber **cerca de metade** do gargalo de ~75 MB/s. É a partilha equitativa que se espera de dois fluxos AIMD/CUBIC no mesmo gargalo: ambos reduzem perante perdas e convergem para a mesma fatia. Sozinho, o download do tux82 fez 48–61 MB/s (média ≈ 56 MB/s; Anexo C1).

**Atenção:** a captura do tux82 que temos **não é** a do fluxo concorrente (ver Divergências). Por isso a Figura C1 mostra as duas ligações, cada uma no seu relógio, e não sobrepostas.

## Anexos

### Anexo C1 — Débito por segundo (`tshark -z io,stat,1,"SUM(tcp.len)…"`, em MB/s)

| t (s) captura tux83 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| tux83, dados :45337 | 47,5* | 75,0 | 74,9 | 74,9 | 75,0 | 46,7 | 38,9 | 45,7 | 42,2 | 39,5 | 42,0 | 52,4 | 49,5 | 41,4 | 16,3† |
| perdas (lost_segment) | 19 | 3 | 3 | 1 | 5 | 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 | 0 |
| zero window | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

| t (s) captura tux82 | 33 | 34 | 35 | 36 | 37 | 38 | 39 | 40 | 41 |
|---|---|---|---|---|---|---|---|---|---|
| tux82, dados :39555 | 20,4* | 57,9 | 54,5 | 57,3 | 56,2 | 48,1 | 61,4 | 54,9 | 1,4† |

\* intervalo com o arranque e o zero window inicial. † abortado (RST).

Figura C1 — `img/exp6-debito.png`: débito em janelas de 100 ms das duas ligações de dados (mesmo eixo y). Figura C2 — `img/exp6-inicio.png`: último byte recebido e limite `ack+janela` nos primeiros 0,8 s (escala log). Mostra o IW10 e a paragem a ~100 kB por falta de janela: 0,12 s no tux83, ~0,65 s no tux82 (no tux82 chega a **ZeroWindow**, `exp6-2-…pcapng` frames 45–48, com keep-alive/sonda de janela no frame 47).

### Anexo C2 — Contagens da análise TCP do Wireshark (ligação de dados)

| | tux83 (:45337) | tux82 (:39555) |
|---|---|---|
| Duração dos dados | 14,7 s (frames 280–84993) | 8,4 s |
| Bytes recebidos (último ack) | 761 944 841 | 412 015 369 |
| Segmentos servidor→cliente / ACKs | 48 501 / 35 212 | 17 033 / 16 309 |
| Segmentos perdidos (antes do recetor) | 36 | 100 |
| Dup ACKs / ACKs com SACK | 204 / 236 | 171 / 285 |
| Fast retransmit / outras retransmissões | 15 / 1 | 40 / 2 |
| Zero window | 0 | 2 |
| Janela anunciada em regime | ~8,8 MB (8634×1024) | ~3,1 MB |
| TTL dos pacotes do servidor | 62 (RC + tux84) | 63 (só RC) |

Os segmentos capturados chegam a 62 264 B, apesar de MSS=1460. É o GRO da placa/kernel do recetor, que junta segmentos antes do Wireshark. Por isso, "1 segmento" na captura são vários na rede.

### Anexo C3 — Verificação do relógio entre capturas

Os dois clientes saem pelo NAT do RC com o mesmo IP. O servidor usa o mesmo *offset* de TSval para ambos (Linux: o *offset* depende só do par de endereços) e o TSval avança a 1 kHz (8 394 ms em 8,394 s no tux82).

| Captura | Frame (SYN-ACK porta 21) | Hora da captura | TSval do servidor |
|---|---|---|---|
| tux82 | 1753 | 23:20:45,2989 | 2 623 960 880 |
| tux83 | 267 | 23:26:17,5564 | 2 624 293 144 |
| tux83 txt completo | 1026 | 23:01:34,4033 | 2 622 809 975 |

Δcaptura (tux83 − tux82) = 332,258 s. ΔTSval = 332,264 s. Os relógios diferem ~6 ms, não 337 s. O download capturado no tux82 terminou (TSval 2 623 969 274) **~329 s antes** da queda do tux83 (TSval ≈ 2 624 298 200). `scripts/extrai.sh` refaz este cálculo.

## Divergências

1. **Hipótese dos 337 s de atraso do tux82 — refutada pelos logs.** Os TSval do servidor (Anexo C3) mostram os relógios do tux82 e do tux83 alinhados a ±10 ms. O download do tux82 capturado (23:20:45–23:20:53) foi **5,5 min antes** do download do tux83 (23:26:17–23:26:32). O deslocamento de +337 s faz coincidir o arranque do tux82 só a ±0,35 s da queda (o débito a sério do tux82 começa a 10,6 s, a queda é a 10,2 s), e o fim do tux82 cairia a 17,8 s, com o tux83 ainda a 40 MB/s até 19,1 s. O fluxo concorrente existiu, mas não está em nenhuma captura que temos. Pode ter sido um segundo download no tux82 sem captura ou tráfego de outra bancada no mesmo servidor/RC.
2. **"O tux83 sozinho estava limitado pelo recetor (zero window)" — refutado.** Em regime não há nenhum zero window no tux83 (io,stat col. zero window = 0 em todos os segundos). A janela anunciada fica em ~8,8 MB ≫ BDP. Os zero window existem só no arranque, sobretudo no tux82 (`exp6-2`, frames 46/48). O patamar de 75 MB/s é um limite da rede ou do servidor. Hipótese: o RC MikroTik a fazer NAT ou o encaminhamento no tux84 (o tux83 passa por 2 routers, TTL 62).
3. **Slides (Reno/AIMD, cwnd inicial = 1 MSS) vs Linux (CUBIC, IW10).** O primeiro voo tem 10 MSS (RFC 6928), não 1. O servidor Linux usa CUBIC (RFC 9438, β=0,7 em vez de 0,5; slow start com HyStart++). Com RTT ≈ 0,5 ms, o CUBIC está na região Reno-friendly e o comportamento médio fica igual ao AIMD. O dente de serra não se vê: cada janela de 100 ms tem ~200 RTT.
4. **Slow start invisível.** O guia e o wiki dizem para observar slow start e depois AIMD no IO Graph. No arranque domina o **controlo de fluxo**: o buffer de receção encheu a ~100 kB antes de a aplicação ler, e a transmissão parou 0,12 s (tux83) e 0,65 s (tux82). Depois disso o débito sobe ao máximo em poucos ms.
5. **Fast retransmit "após 3 dup ACKs" (slides).** No `exp6-3` o fast retransmit só sai depois do 7.º dup ACK (frame 32). O Linux usa SACK e RACK (RFC 8985), que contam bytes/tempo em vez de 3 duplicados. O frame 300 (tux83) é uma retransmissão ~7 ms depois do envio, provavelmente uma *tail loss probe*, não um RTO clássico.
6. **Tamanho dos segmentos > MSS** na captura (GRO). Não viola o protocolo: é um artefacto de captura no recetor.
7. **Topologia da Exp 5.** O guia põe a Exp 5 na rede da Exp 6, mas a captura mostra o tux83 a sair pela interface 10.227.20.83 (o ping a 188.114.97.5 volta com TTL 54 sem passar pelo tux84/RC). O DNS funciona igual. Na Exp 6, os dados FTP passam pela rede 172.16.80.0/24 e o DNS pela 10.227.20.0/24.
8. **Ruído na Exp 5.** Há queries a `google.com` (frames 1174/1175, 6 RR A, TTL 203) e uma ligação à porta 21 de 10.227.20.4 com RST (frame 1177) que não vêm do `ping nifeup.com`. O mesmo padrão aparece na captura do tux83 da Exp 6 (frame 62171). Parece ser um processo de fundo da bancada (a confirmar). Não usámos estes frames nas respostas.

## Fontes

- Capturas: `labs/captures/exp5/exp5-tux83-dns-nifeup-google.pcapng`; `labs/captures/exp6/exp6-tux83-ftp-rcom-iso-abortado.pcapng`, `exp6-tux82-ftp-rcom-iso-abortado.pcapng`, `exp6-tux83-ftp-teste-txt-completo.pcapng`, recortes `exp6-1…4` (tux82) e `exp6-5-debito-por-100ms.csv` (tux82, t relativo ao início da captura do tux82).
- Scripts: `report/scripts/extrai.sh` (tshark → TSV, io,stat, verificação de relógio) e `report/scripts/graficos.py` (Figuras C1 e C2).
- Guia "Lab 2 – Guide v7.2 EN (2026-11-27)", Part 2 / Exp 5 e Exp 6 (pp. 18–21).
- Slides RCOM: *Transport-Layer.pdf* (window scaling, SACK, AIMD, Slow Start, Fast Retransmission, "Congestion Control Summary (TCP Reno)"); *Application-Layer.pdf* (DNS: hierarquia, query recursiva/iterativa, RR, formato das mensagens).
- Wiki: "RCOM Lab 2 — Configuração de Rede", "RCOM Session — Capturas no Relatório e Aplicação FTP (2026-12-05)", "TCP — Cabeçalho, Ligação e Controlo de Fluxo", "TCP — Controlo de Congestionamento", "DNS — Hierarquia, Resolução e Registos", "FTP e Sockets em C".
- RFC 1034/1035 (DNS), RFC 2308 (cache negativa), RFC 959 (FTP: PASV §4.1.2, códigos 150/226/227/426 §4.2), RFC 9293 (TCP, substitui o 793), RFC 5681 (slow start, congestion avoidance, fast retransmit/recovery), RFC 2018 (SACK), RFC 7323 (window scale, timestamps), RFC 6928 (IW10), RFC 8985 (RACK-TLP), RFC 9438 (CUBIC: β=0,7, C=0,4, região Reno-friendly §4.3, default no Linux).
- Kurose & Ross, *Computer Networking: A Top-Down Approach*, 8.ª ed.: §2.4 (DNS), §3.5 (TCP), §3.7 (congestionamento, incl. CUBIC). Tanenbaum & Wetherall, *Computer Networks*, 5.ª ed.: §6.5 (TCP), §7.1 (DNS).
