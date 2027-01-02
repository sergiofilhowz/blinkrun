#include <dirent.h>
#include <fts.h>
#include <glob.h>
#include <sys/stat.h>

static inline int room_of(const struct stat *one) { return (int)one->st_size; }
