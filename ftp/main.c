// download ftp://[<user>:<password>@]<host>/<url-path>   (RFC 1738 URL, RFC 959 FTP)
#include <arpa/inet.h>
#include <netdb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

#define FTP_PORT 21
#define MAX 1024

struct url {
    char user[MAX], pass[MAX], host[MAX], path[MAX], file[MAX];
};

static void die(const char *stage, const char *msg) {
    fprintf(stderr, "erro na fase [%s]: %s\n", stage, msg);
    exit(1);
}

// ftp://[user:pass@]host/path -> struct url. Devolve 0 se for válido.
static int parse_url(const char *s, struct url *u) {
    if (strncmp(s, "ftp://", 6) != 0) return -1;
    s += 6;
    const char *slash = strchr(s, '/');
    if (!slash || !slash[1]) return -1;  // falta o caminho do ficheiro

    char auth[MAX];
    size_t n = slash - s;
    if (n == 0 || n >= sizeof auth) return -1;
    memcpy(auth, s, n);
    auth[n] = '\0';

    char *at = strrchr(auth, '@');
    char *host = auth;
    strcpy(u->user, "anonymous");
    strcpy(u->pass, "anonymous");
    if (at) {
        *at = '\0';
        host = at + 1;
        char *colon = strchr(auth, ':');
        if (colon) {
            *colon = '\0';
            snprintf(u->pass, sizeof u->pass, "%s", colon + 1);
        }
        snprintf(u->user, sizeof u->user, "%s", auth);
    }
    if (!*host) return -1;
    snprintf(u->host, sizeof u->host, "%s", host);
    snprintf(u->path, sizeof u->path, "%s", slash + 1);

    const char *base = strrchr(u->path, '/');
    snprintf(u->file, sizeof u->file, "%s", base ? base + 1 : u->path);
    return u->file[0] ? 0 : -1;
}

static int tcp_connect(const char *ip, int port) {
    struct sockaddr_in addr = {0};
    addr.sin_family = AF_INET;
    addr.sin_port = htons(port);
    addr.sin_addr.s_addr = inet_addr(ip);

    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    if (connect(fd, (struct sockaddr *)&addr, sizeof addr) < 0) {
        close(fd);
        return -1;
    }
    return fd;
}

// Lê uma resposta completa (incluindo as multi-linha "ddd-") e devolve o código.
// A última linha fica em `last`.
static int read_reply(FILE *ctrl, char *last) {
    char line[MAX];
    if (!fgets(line, sizeof line, ctrl)) return -1;
    printf("< %s", line);
    int code = atoi(line);
    if (line[3] == '-') {
        // multi-linha: termina na linha que começa por "ddd " com o mesmo código
        do {
            if (!fgets(line, sizeof line, ctrl)) return -1;
            printf("< %s", line);
        } while (!(atoi(line) == code && line[3] == ' '));
    }
    if (last) strcpy(last, line);
    return code;
}

// Envia "cmd arg\r\n" e devolve o código da resposta.
static int command(int fd, FILE *ctrl, const char *cmd, const char *arg, char *last) {
    char buf[MAX + 16];
    int n = arg ? snprintf(buf, sizeof buf, "%s %s\r\n", cmd, arg)
                : snprintf(buf, sizeof buf, "%s\r\n", cmd);
    printf("> %s %s\n", cmd, strcmp(cmd, "PASS") == 0 ? "****" : (arg ? arg : ""));
    if (write(fd, buf, n) != n) return -1;
    return read_reply(ctrl, last);
}

int main(int argc, char **argv) {
    struct url u;
    if (argc != 2 || parse_url(argv[1], &u) != 0) {
        fprintf(stderr, "uso: %s ftp://[<user>:<password>@]<host>/<url-path>\n", argv[0]);
        return 1;
    }

    // 1. DNS + ligação de controlo
    struct hostent *h = gethostbyname(u.host);
    if (!h) die("dns", "não foi possível resolver o host");
    char ip[INET_ADDRSTRLEN];
    strcpy(ip, inet_ntoa(*(struct in_addr *)h->h_addr));
    printf("host: %s  ip: %s\n", u.host, ip);

    int ctrl_fd = tcp_connect(ip, FTP_PORT);
    if (ctrl_fd < 0) die("ligação", "connect à porta 21 falhou");
    FILE *ctrl = fdopen(ctrl_fd, "r");
    char line[MAX];
    if (read_reply(ctrl, line) != 220) die("ligação", "o servidor não respondeu com 220");

    // 2. login (331 = pede password; 230 = já entrou)
    int code = command(ctrl_fd, ctrl, "USER", u.user, line);
    if (code == 331) code = command(ctrl_fd, ctrl, "PASS", u.pass, line);
    if (code != 230) die("login", line);

    // 3. modo binário + passivo
    if (command(ctrl_fd, ctrl, "TYPE", "I", line) != 200) die("type", line);
    if (command(ctrl_fd, ctrl, "PASV", NULL, line) != 227) die("pasv", line);
    int h1, h2, h3, h4, p1, p2;
    char *paren = strchr(line, '(');
    if (!paren || sscanf(paren, "(%d,%d,%d,%d,%d,%d)", &h1, &h2, &h3, &h4, &p1, &p2) != 6)
        die("pasv", "resposta 227 mal formada");
    char data_ip[32];
    snprintf(data_ip, sizeof data_ip, "%d.%d.%d.%d", h1, h2, h3, h4);
    int data_port = p1 * 256 + p2;
    printf("ligação de dados: %s:%d\n", data_ip, data_port);

    int data_fd = tcp_connect(data_ip, data_port);
    if (data_fd < 0) die("pasv", "connect à porta de dados falhou");

    // 4. pedir o ficheiro (125/150 = vai começar a transferência)
    code = command(ctrl_fd, ctrl, "RETR", u.path, line);
    if (code != 150 && code != 125) die("retr", line);

    // 5. guardar no diretório atual até o servidor fechar a ligação de dados
    FILE *out = fopen(u.file, "wb");
    if (!out) die("ficheiro", "não foi possível criar o ficheiro local");
    char buf[8192];
    ssize_t n;
    long total = 0;
    while ((n = read(data_fd, buf, sizeof buf)) > 0) {
        fwrite(buf, 1, n, out);
        total += n;
    }
    fclose(out);
    close(data_fd);
    if (n < 0) die("transferência", "erro a ler a ligação de dados");

    code = read_reply(ctrl, line);
    if (code != 226 && code != 250) die("transferência", line);
    command(ctrl_fd, ctrl, "QUIT", NULL, NULL);
    fclose(ctrl);

    printf("ok: %s (%ld bytes)\n", u.file, total);
    return 0;
}
