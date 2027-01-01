#pragma once
struct mach_header_64;
char ***_NSGetArgv(void);
int *_NSGetArgc(void);
char ***_NSGetEnviron(void);
char **_NSGetProgname(void);
struct mach_header_64 *_NSGetMachExecuteHeader(void);
