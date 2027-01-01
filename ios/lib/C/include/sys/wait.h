#pragma once
#include <_types.h>
#define WNOHANG 1
#define WUNTRACED 2
#define WEXITED 0x04
#define WSTOPPED 0x08
#define WCONTINUED 0x10
#define WNOWAIT 0x20
#define WCOREDUMP(s) ((s) & 0200)
#define WIFCONTINUED(s) (((s) & 0177) == 0177 && ((s) >> 8) == 0x13)
typedef enum { P_ALL, P_PID, P_PGID } idtype_t;
#define WEXITSTATUS(s) (((s) & 0xff00) >> 8)
#define WTERMSIG(s) ((s) & 0x7f)
#define WIFEXITED(s) (WTERMSIG(s) == 0)
#define WIFSIGNALED(s) (WTERMSIG(s) != 0177 && WTERMSIG(s) != 0)
#define WIFSTOPPED(s) (((s) & 0177) == 0177 && ((s) >> 8) != 0x13)
#define WSTOPSIG(s) WEXITSTATUS(s)
pid_t wait(int *);
pid_t waitpid(pid_t, int *, int);
