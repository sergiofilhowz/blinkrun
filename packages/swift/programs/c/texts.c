// string.h, ctype.h and strings.h
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wctype.h>
#include <strings.h>

static int sign(int x) { return (x > 0) - (x < 0); }

int main(void) {
    char room[64] = "abc";
    printf("%zu %zu ", strlen(room), strnlen("abcdef", 4)), puts(strcat(room, "def"));
    printf("%d %d %d %d\n", sign(strcmp("a", "b")), sign(strcmp("b", "a")), sign(strcmp("\xff", "a")), strcmp("", ""));
    printf("%d %d %d\n", strncmp("abcx", "abcy", 3), sign(strncmp("abcx", "abcy", 9)), sign(memcmp("a\0b", "a\0c", 3)));
    printf("%d %d\n", strcasecmp("Hello", "hELLO"), sign(strncasecmp("abZ", "ABa", 3)));
    printf("%s %s %s\n", strchr("a/b/c", '/'), strrchr("a/b/c", '/'), strchr("abc", 'x') ? "?" : "none");
    printf("%s %s\n", strstr("a needle in hay", "needle"), strpbrk("key=value", "=:"));
    printf("%zu %zu\n", strspn("112233x", "123"), strcspn("abc,def", ",;"));
    memset(room, '-', sizeof room), strncpy(room, "ab", 4), room[6] = 0;
    printf("%d %d %s\n", room[2], room[3], room + 4);
    memcpy(room, "0123456789", 11), memmove(room + 2, room, 6);
    printf("%s ", room), memmove(room, room + 2, 6), puts(room);
    printf("%s\n", (char *)memchr("abcdef", 'd', 6));
    char list[] = "one,two,,three", *rest;
    for (char *w = strtok_r(list, ",", &rest); w; w = strtok_r(NULL, ",", &rest)) printf("[%s]", w);
    char pairs[] = "a=1;b=;c", *at = pairs, *one;
    while ((one = strsep(&at, ";"))) printf("(%s)", one);
    puts("");
    char *copy = strdup("copied"), *part = strndup("partial", 4);
    printf("%s %s\n", copy, part);
    free(copy), free(part);
    int kinds[6] = { 0 };
    for (int c = 0; c < 128; c++)
        kinds[0] += !!isalpha(c), kinds[1] += !!isdigit(c), kinds[2] += !!isspace(c), kinds[3] += !!ispunct(c), kinds[4] += !!isprint(c), kinds[5] += !!isxdigit(c);
    for (int i = 0; i < 6; i++) printf("%d ", kinds[i]);
    printf("%c%c%c\n", toupper('a'), tolower('Q'), toupper('1'));
    printf("%s %s\n", strerror(2), strerror(22));
    printf("%d %d %d %d %d\n", !!iswalnum(L'7'), !!iswalnum(L'-'), !!iswpunct(L'-'), !!iswctype(L'a', wctype("upper")), !!iswctype(L'a', wctype("xdigit")));
    return 0;
}
