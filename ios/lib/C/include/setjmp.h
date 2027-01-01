#pragma once
// The registers that a call keeps, the stack, and where to go on: the first 64 bytes. The rest is there because it is on Apple's
// systems, where more is kept; a structure that holds one is as large as there.
typedef int jmp_buf[48];
typedef int sigjmp_buf[49];
int setjmp(jmp_buf);
int _setjmp(jmp_buf);
_Noreturn void longjmp(jmp_buf, int);
_Noreturn void _longjmp(jmp_buf, int);
#define setjmp setjmp
#define sigsetjmp(buf, save) setjmp(buf)
#define siglongjmp longjmp
