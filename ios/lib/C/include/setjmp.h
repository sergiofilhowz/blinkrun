#pragma once
// The registers that a call keeps, the stack, and where to go on
typedef unsigned long jmp_buf[8];
typedef unsigned long sigjmp_buf[8];
int setjmp(jmp_buf);
int _setjmp(jmp_buf);
_Noreturn void longjmp(jmp_buf, int);
_Noreturn void _longjmp(jmp_buf, int);
#define setjmp setjmp
#define sigsetjmp(buf, save) setjmp(buf)
#define siglongjmp longjmp
