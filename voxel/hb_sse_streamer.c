#define _POSIX_C_SOURCE 200809L

#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define MAX_CLIENTS     32
#define MAX_LINE_LEN    4096
#define BEAT_DELAY_NS   850000000L

typedef struct {
    int fd;
    int active;
} ClientSlot;

static ClientSlot g_clients[MAX_CLIENTS];
static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static volatile sig_atomic_t g_running = 1;
static const char *g_cmd = "./hb_octree_recall";

static void handle_sigint(int sig) {
    (void)sig;
    g_running = 0;
}

static void sleep_ns(long ns) {
    struct timespec req, rem;
    req.tv_sec = ns / 1000000000L;
    req.tv_nsec = ns % 1000000000L;
    while (nanosleep(&req, &rem) == -1 && errno == EINTR && g_running) {
        req = rem;
    }
}

static int send_all(int fd, const char *buf, size_t len) {
    size_t sent = 0;
    while (sent < len) {
        ssize_t n = send(fd, buf + sent, len - sent, MSG_NOSIGNAL);
        if (n <= 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        sent += (size_t)n;
    }
    return 0;
}

static void broadcast_sse_line(const char *line) {
    size_t len = strlen(line);
    while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r')) {
        len--;
    }
    if (len == 0) return;

    char frame[MAX_LINE_LEN + 64];
    int flen = snprintf(frame, sizeof(frame), "data: %.*s\n\n", (int)len, line);
    if (flen <= 0 || (size_t)flen >= sizeof(frame)) return;

    pthread_mutex_lock(&g_lock);
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (!g_clients[i].active) continue;
        if (send_all(g_clients[i].fd, frame, (size_t)flen) < 0) {
            close(g_clients[i].fd);
            g_clients[i].fd = -1;
            g_clients[i].active = 0;
        }
    }
    pthread_mutex_unlock(&g_lock);
}

static void *producer_thread(void *arg) {
    (void)arg;
    char line[MAX_LINE_LEN];

    while (g_running) {
        FILE *fp = popen(g_cmd, "r");
        if (!fp) {
            sleep_ns(1000000000L);
            continue;
        }

        while (g_running && fgets(line, sizeof(line), fp) != NULL) {
            broadcast_sse_line(line);
            if (strstr(line, "\"type\":\"beat\"") != NULL) {
                sleep_ns(BEAT_DELAY_NS);
            }
        }

        pclose(fp);
    }
    return NULL;
}

static int register_client(int fd) {
    pthread_mutex_lock(&g_lock);
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (!g_clients[i].active) {
            g_clients[i].fd = fd;
            g_clients[i].active = 1;
            pthread_mutex_unlock(&g_lock);
            return 0;
        }
    }
    pthread_mutex_unlock(&g_lock);
    return -1;
}

static void *client_thread(void *arg) {
    int fd = *(int *)arg;
    free(arg);

    char req[2048];
    ssize_t r = recv(fd, req, sizeof(req) - 1, 0);
    if (r <= 0) {
        close(fd);
        return NULL;
    }
    req[r] = '\0';

    if (strncmp(req, "GET /events", 11) != 0) {
        const char *not_found =
            "HTTP/1.1 404 Not Found\r\n"
            "Access-Control-Allow-Origin: *\r\n"
            "Content-Length: 9\r\n"
            "Connection: close\r\n\r\nNot Found";
        send_all(fd, not_found, strlen(not_found));
        close(fd);
        return NULL;
    }

    const char *headers =
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: text/event-stream\r\n"
        "Cache-Control: no-cache\r\n"
        "Connection: keep-alive\r\n"
        "Access-Control-Allow-Origin: *\r\n\r\n"
        ": connected to hb_sse_streamer\n\n";

    if (send_all(fd, headers, strlen(headers)) < 0) {
        close(fd);
        return NULL;
    }

    if (register_client(fd) < 0) {
        close(fd);
        return NULL;
    }

    while (g_running) {
        pthread_mutex_lock(&g_lock);
        int still_active = 0;
        for (int i = 0; i < MAX_CLIENTS; i++) {
            if (g_clients[i].active && g_clients[i].fd == fd) {
                still_active = 1;
                break;
            }
        }
        pthread_mutex_unlock(&g_lock);
        if (!still_active) break;
        sleep_ns(500000000L);
    }

    return NULL;
}

int main(int argc, char **argv) {
    uint16_t port = 8088;
    if (argc > 1) port = (uint16_t)atoi(argv[1]);
    if (argc > 2) g_cmd = argv[2];

    signal(SIGINT, handle_sigint);
    signal(SIGTERM, handle_sigint);

    for (int i = 0; i < MAX_CLIENTS; i++) {
        g_clients[i].fd = -1;
        g_clients[i].active = 0;
    }

    int srv = socket(AF_INET, SOCK_STREAM, 0);
    if (srv < 0) {
        perror("socket");
        return 1;
    }

    int opt = 1;
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = htons(port);

    if (bind(srv, (struct sockaddr *)&addr, sizeof(addr)) < 0) {
        perror("bind");
        close(srv);
        return 1;
    }

    if (listen(srv, 64) < 0) {
        perror("listen");
        close(srv);
        return 1;
    }

    fprintf(stderr, "SSE streamer listening on http://127.0.0.1:%u/events (source: %s)\n",
            (unsigned)port, g_cmd);

    pthread_t prod_tid;
    pthread_create(&prod_tid, NULL, producer_thread, NULL);

    while (g_running) {
        int cfd = accept(srv, NULL, NULL);
        if (cfd < 0) {
            if (errno == EINTR) continue;
            break;
        }
        int *pfd = malloc(sizeof(int));
        if (!pfd) {
            close(cfd);
            continue;
        }
        *pfd = cfd;
        pthread_t ctid;
        pthread_create(&ctid, NULL, client_thread, pfd);
        pthread_detach(ctid);
    }

    close(srv);
    pthread_join(prod_tid, NULL);
    return 0;
}
