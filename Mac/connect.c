// Local permission boundary for one blueutil operation. Never pair or disconnect.
#include <ctype.h>
#include <errno.h>
#include <signal.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static int valid_address(const char *s) {
    if (strlen(s) != 17) return 0;
    for (int i = 0; i < 17; ++i) {
        if (i % 3 == 2 ? s[i] != ':' : !isxdigit((unsigned char)s[i])) return 0;
    }
    return 1;
}

int main(int argc, char **argv) {
    if (argc != 3 || !valid_address(argv[2])) return 64;
    int connect = strcmp(argv[1], "--connect") == 0;
    if (!connect && strcmp(argv[1], "--is-connected") != 0) return 64;
    const char *bin = access("/opt/homebrew/bin/blueutil", X_OK) == 0
        ? "/opt/homebrew/bin/blueutil" : "/usr/local/bin/blueutil";
    pid_t child = fork();
    if (child < 0) return 1;
    if (child == 0) {
        execl(bin, bin, argv[1], argv[2], (char *)NULL);
        _exit(127);
    }

    // Leave time for the first Bluetooth prompt on a status check.
    int ticks = connect ? 85 : 900;
    int st = 0;
    for (int i = 0; i < ticks + 5; ++i) {
        pid_t result = waitpid(child, &st, WNOHANG);
        if (result == child) return WIFEXITED(st) ? WEXITSTATUS(st) : 1;
        if (result < 0 && errno != EINTR) return 1;
        if (i == ticks) kill(child, SIGTERM);
        usleep(100000);
    }
    kill(child, SIGKILL);
    while (waitpid(child, &st, 0) < 0 && errno == EINTR) {}
    return 124;
}
