#pragma once
#include <_types.h>
struct passwd {
    char *pw_name;
    char *pw_passwd;
    uid_t pw_uid;
    gid_t pw_gid;
    time_t pw_change;
    char *pw_class;
    char *pw_gecos;
    char *pw_dir;
    char *pw_shell;
    time_t pw_expire;
};
struct passwd *getpwuid(uid_t);
struct passwd *getpwnam(const char *);
int getpwuid_r(uid_t, struct passwd *, char *, size_t, struct passwd **);
int getpwnam_r(const char *, struct passwd *, char *, size_t, struct passwd **);
#define _PATH_PWD "/etc"
#define _PATH_PASSWD "/etc/passwd"
struct passwd *getpwent(void);
void setpwent(void);
void endpwent(void);
char *user_from_uid(uid_t, int);
