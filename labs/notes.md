# Lab 2

## Índice de capturas

Ficheiros em `captures/expN/`. Exp 1 é da bancada 3 (`172.16.30.0/24`). Exp 2–4 são da bancada 6 (`172.16.60.0/24` e `172.16.61.0/24`).

| Exp | Ficheiro | Onde | O que mostra |
|---|---|---|---|
| 1 | [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng) | tux3 | ARP request/reply entre .1 e .254 e os pings tux3 → tux4 |
| 2 | [exp2_tux4](captures/exp2/exp2_tux4.pcapng) | tux4 | ping tux4 (.60.254) → tux3 (.60.1) na bridge60 |
| 2 | [ex2_tux3](captures/exp2/ex2_tux3.pcapng) | tux3 | o mesmo ping visto do lado do tux3 (replies) |
| 2 | [exp2-tux4-enviar-bc](captures/exp2/exp2-tux4-enviar-bc.pcapng) | tux4 | tux4 envia o broadcast `ping -b 172.16.60.255` |
| 2 | [exp2-tux3-a-receber-bc-4](captures/exp2/exp2-tux3-a-receber-bc-4.pcapng) | tux3 | tux3 recebe esse broadcast (mesma bridge) |
| 2 | [exp2-tux3-a-enviar-bc](captures/exp2/exp2-tux3-a-enviar-bc.pcapng) | tux3 | tux3 envia o broadcast para 172.16.60.255 |
| 2 | [exp2-tux4-receber-bc-3](captures/exp2/exp2-tux4-receber-bc-3.pcapng) | tux4 | tux4 recebe o broadcast do tux3 |
| 2 | [exp2-tux2-enviar-bc](captures/exp2/exp2-tux2-enviar-bc.pcapng) | tux2 | tux2 envia o broadcast para 172.16.61.255 (bridge61) |
| 2 | [exp2-tux4-n-receber-bc-1](captures/exp2/exp2-tux4-n-receber-bc-1.pcapng) | tux4 | tux4 **não** recebe o broadcast do tux2 (só MNDP/CDP) |
| 2 | [exp2-tux3-a-n-receber-bc-2](captures/exp2/exp2-tux3-a-n-receber-bc-2.pcapng) | tux3 | tux3 **não** recebe o broadcast do tux2 (só STP/LLDP/CDP) |
| 3 | [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) | tux3 | pings tux3 → tux4.eth2 (.61.253, ttl 64) e → tux2 (.61.1, ttl 63) |
| 3 | [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) | tux4 eth1 | ping tux3 → tux2 na bridge60: ARP .60.1/.60.254, replies com ttl 63 |
| 3 | [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng) | tux4 eth2 | o mesmo ping na bridge61: ARP .61.253/.61.1, requests com ttl 63 |
| 4 | [exp4-passo3-pings-good](captures/exp4/exp4-passo3-pings-good.pcapng) | tux3 | passo 3: ping tux3 → RC (.61.254, ttl 63, através do tux4) |

## Exp 1

> Captura: [arp-request-exp1-tux3](captures/exp1/arp-request-exp1-tux3.pcapng)

### What are the ARP packets and what are they used for?
    Os ARP (Address Resolution Protocol) packets mapeiam os IP (layer 3) para endereços MAC (layer 2) desconhecidos numa mesma rede local.

### What are the MAC and IP addresses of ARP packets and why?

    O endereço MAC é o indentificador único atribuido a cada adaptador de rede.
    O endereço IP é  indentificador único atribuido a um dispositivo especifico atribuido numa rede de computadores para permitir que outros computadores comuniquem com ele.

### What packets does the ping command generate?


### What are the MAC and IP addresses of the ping packets?

### How to determine if a receiving Ethernet frame is ARP, IP, ICMP?

### How to determine the length of a receiving frame?

### What is the loopback interface and why is it important?

![arp e route no Tux33](img/exp1-tux33-arp-route.png)

## Exp 2

> Capturas: [exp2_tux4](captures/exp2/exp2_tux4.pcapng) · [ex2_tux3](captures/exp2/ex2_tux3.pcapng)

### How to configure bridgeY0?

### How many broadcast domains are there? How can you conclude it from the logs?

> Mesma bridge (recebe): [exp2-tux4-enviar-bc](captures/exp2/exp2-tux4-enviar-bc.pcapng) → [exp2-tux3-a-receber-bc-4](captures/exp2/exp2-tux3-a-receber-bc-4.pcapng) · [exp2-tux3-a-enviar-bc](captures/exp2/exp2-tux3-a-enviar-bc.pcapng) → [exp2-tux4-receber-bc-3](captures/exp2/exp2-tux4-receber-bc-3.pcapng)
>
> Outra bridge (não recebe): [exp2-tux2-enviar-bc](captures/exp2/exp2-tux2-enviar-bc.pcapng) → [exp2-tux4-n-receber-bc-1](captures/exp2/exp2-tux4-n-receber-bc-1.pcapng) · [exp2-tux3-a-n-receber-bc-2](captures/exp2/exp2-tux3-a-n-receber-bc-2.pcapng)

## Exp 3

### What routes are there in the tuxes? What are their meaning?

> Captura: [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) (ttl 64 até ao tux4, ttl 63 até ao tux2)

### What information does an entry of the forwarding table contain?

### What ARP messages, and associated MAC addresses, are observed and why?

> Capturas: [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng)

### What ICMP packets are observed and why?

> Capturas: [exp3_tux3_pings](captures/exp3/exp3_tux3_pings.pcapng) · [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng)

### What are the IP and MAC addresses associated to ICMP packets and why?

> Capturas: [exp3-if_e1_tux4](captures/exp3/exp3-if_e1_tux4.pcapng) · [exp3-if_e2_tux4](captures/exp3/exp3-if_e2_tux4.pcapng) (o IP mantém-se de ponta a ponta, o MAC muda em cada bridge)

## Exp 4

### How to configure a static route in a commercial router?

> Captura: [exp4-passo3-pings-good](captures/exp4/exp4-passo3-pings-good.pcapng)

### What are the paths followed by the packets, with and without ICMP redirect enabled, in the experiments carried out and why?

### How to configure NAT in a commercial router?

### What does NAT do?

### What happens when tuxY3 pings the FTP server with the NAT disabled? Why?

## Exp 5

### How to configure the DNS service in a host?

### What packets are exchanged by DNS and what information is transported?

## Exp 6

### How many TCP connections are opened by your FTP application?

### In what connection is transported the FTP control information?

### What are the phases of a TCP connection?

### How does the ARQ TCP mechanism work? What are the relevant TCP fields? What relevant information can be observed in the logs?

### How does the TCP congestion control mechanism work? What are the relevant fields? How did the throughput of the data connection evolve along the time? Is it according to the TCP congestion control mechanism?

### Is the throughput of a TCP data connection disturbed by the appearance of a second TCP connection? How?
