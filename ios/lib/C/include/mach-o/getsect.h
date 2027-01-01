#pragma once
#include <mach-o/loader.h>
#include <stdint.h>
char *getsectdata(const char *segname, const char *sectname, unsigned long *size);
const struct section_64 *getsectbyname(const char *segname, const char *sectname);
uint8_t *getsectiondata(const struct mach_header_64 *mhp, const char *segname, const char *sectname, unsigned long *size);
const struct segment_command_64 *getsegbyname(const char *segname);
uint8_t *getsegmentdata(const struct mach_header_64 *mhp, const char *segname, unsigned long *size);
unsigned long get_end(void);
unsigned long get_etext(void);
unsigned long get_edata(void);
