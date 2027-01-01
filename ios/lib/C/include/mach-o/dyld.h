#pragma once
#include <mach-o/loader.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
// Which files the program is made of: nothing here is, and whoever asks is told that this isn't ready.
uint32_t _dyld_image_count(void);
const struct mach_header *_dyld_get_image_header(uint32_t image_index);
intptr_t _dyld_get_image_vmaddr_slide(uint32_t image_index);
const char *_dyld_get_image_name(uint32_t image_index);
void _dyld_register_func_for_add_image(void (*func)(const struct mach_header *mh, intptr_t vmaddr_slide));
void _dyld_register_func_for_remove_image(void (*func)(const struct mach_header *mh, intptr_t vmaddr_slide));
int32_t NSVersionOfRunTimeLibrary(const char *libraryName);
int32_t NSVersionOfLinkTimeLibrary(const char *libraryName);
int _NSGetExecutablePath(char *buf, uint32_t *bufsize);
bool _dyld_shared_cache_contains_path(const char *path);
