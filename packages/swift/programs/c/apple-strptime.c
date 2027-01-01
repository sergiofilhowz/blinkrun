#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static void run(const char *text, const char *format) {
    struct tm t;
    memset(&t, 0, sizeof t);
    t.tm_year = -1, t.tm_mon = -1, t.tm_mday = -1, t.tm_hour = -1, t.tm_min = -1, t.tm_sec = -1, t.tm_wday = -1, t.tm_yday = -1, t.tm_isdst = -1, t.tm_gmtoff = -1;
    const char *end = strptime(text, format, &t);
    printf("[%s] [%s] %s%s%s", text, format, end ? "<" : "nil", end ? end : "", end ? ">" : "");
    if (end) printf(" y%d m%d d%d %d:%d:%d w%d j%d dst%d %ld", t.tm_year, t.tm_mon, t.tm_mday, t.tm_hour, t.tm_min, t.tm_sec, t.tm_wday, t.tm_yday, t.tm_isdst, t.tm_gmtoff);
    printf("\n");
}
int main(void) {
    setenv("TZ", "America/New_York", 1);
    tzset();
    run("2024-02-29 01:02:03", "%Y-%m-%d %T");
    run("2024-02-29T01:02:03Z", "%Y-%m-%dT%H:%M:%SZ");
    run("2024-02-29T01:02:03+0530", "%Y-%m-%dT%H:%M:%S%z");
    run("2024-02-29T01:02:03+05:30x", "%Y-%m-%dT%H:%M:%S%z");
    run("-0800", "%z"); run("Z", "%z"); run("+05", "%z"); run("+0560", "%z"); run("+1500", "%z"); run("UTC", "%z"); run(" +0100", "%z");
    run("GMT", "%Z"); run("UTC", "%Z"); run("EST", "%Z"); run("EDT", "%Z"); run("PST", "%Z"); run("gmt", "%Z"); run("GMTx", "%Z"); run("", "%Z");
    run("Thu, 29 Feb 2024 23:59:60 GMT", "%a, %d %b %Y %H:%M:%S %Z");
    run("thursday 29 FEBRUARY 2024", "%A %d %B %Y"); run("Thur", "%a"); run("Mars", "%b"); run("sep 3", "%h %e");
    run("02/29/24", "%D"); run("02/29/24", "%x"); run("2024-2-9", "%F"); run("9-Feb-2024", "%v");
    run("11:22:33", "%X"); run("11:22", "%R"); run("11:22:33 PM", "%r"); run("12:00 am", "%I:%M %p"); run("12:00 PM", "%I:%M %p"); run("13:00 PM", "%I:%M %p"); run("1 x", "%I %p"); run("PM 3", "%p %I");
    run("0", "%I"); run("12", "%l"); run(" 7", "%k"); run(" 7", "%l"); run("24", "%H"); run("23", "%H"); run("60", "%M"); run("61", "%S"); run("60", "%S"); run("62", "%S");
    run("366", "%j"); run("0", "%j"); run("367", "%j"); run("60 2024", "%j %Y"); run("2024 60", "%Y %j"); run("2023 60", "%Y %j");
    run("68", "%y"); run("69", "%y"); run("5", "%y"); run("20 24", "%C %y"); run("19", "%C"); run("24 20", "%y %C"); run("19 99", "%C%y");
    run("0", "%m"); run("12", "%m"); run("13", "%m"); run("0", "%d"); run("31", "%d"); run("32", "%d"); run("2023-02-31", "%Y-%m-%d");
    run("1700000000", "%s"); run("-5", "%s"); run("x", "%s"); run("99999999999999999999", "%s");
    run("3", "%u"); run("7", "%u"); run("0", "%u"); run("0", "%w"); run("6", "%w"); run("7", "%w"); run("53", "%U"); run("54", "%W"); run("2024 09 4", "%Y %U %w"); run("2024 09 4", "%Y %W %u"); run("2024 09 Thu", "%Y %U %a");
    run("a   b", "a b"); run("a b", "a   b"); run("ab", "a b"); run("  5", "%d"); run("5  ", "%d "); run("5  ", "%d%n"); run("5  x", "%d%tx"); run("100%", "100%%"); run("x", "%%"); run("abc", "abd"); run("ABC", "abc");
    run("2024", "%EY"); run("24", "%Oy"); run("x", "%Q"); run("12345", "%Y"); run("20240229", "%Y%m%d"); run("010203", "%H%M%S"); run("-5", "%Y"); run("0005", "%Y"); run("0", "%Y"); run("99999", "%Y");
    run("Thu Feb 29 01:02:03 2024", "%c"); run("Thu Feb 29 01:02:03 EST 2024", "%+"); run("", ""); run("rest", ""); run("", "%d"); run("2024-02-29", "%Y-%m-%d rest"); run("2024 w", "%G w"); run("24 2024", "%g %Y"); run("09", "%V"); run("10:20", "%H:%M%");
    run("-12345", "%Y"); run("x", "%Y"); run("", "%Y"); run("-123", "%y"); run("-", "%C"); run("+", "%z"); run("+12", "%y"); run("2024-01-01 EST", "%F %Z"); run("3 2024 12", "%d %Y %m"); run("2024 5 Mon", "%Y %j %a");
    run("+5", "%Y"); run("x", "%V"); run("54", "%V"); run("0", "%V"); run("5", "%C"); run("18", "%C"); run("99", "%C"); run("-1", "%y"); run("-1", "%d"); run("-1", "%H"); run("+1", "%H"); run("- 5", "%Y");
    run("2024 09", "%Y %U"); run("2024 09", "%Y %W"); run("2024 00 0", "%Y %U %w"); run("2023 00 6", "%Y %U %w"); run("2024 53 1", "%Y %W %u");
    run("1970-01-01 00:00:00 +0000", "%Y-%m-%d %H:%M:%S %z"); run("1969-12-31 23:59:59 +0000", "%Y-%m-%d %H:%M:%S %z"); run("1899-06-01 00:00:00 +0000", "%Y-%m-%d %H:%M:%S %z"); run("1901-06-01 00:00:00 +0000", "%Y-%m-%d %H:%M:%S %z");
    run("2024-07-01 10:00 -0400", "%F %R %z"); run("2024-07-01 GMT", "%F %Z"); run("10:00 +0200", "%R %z"); run("1700000000 +0100", "%s %z"); run("1700000000 2020", "%s %Y"); run("2020 1700000000", "%Y %s");
    run("a.m.", "%p"); run("Am", "%p"); run("am", "%P"); run("AMx", "%p"); run("7", "%E"); run("7", "%Ed"); run("7", "%5d"); run("7", "%-d"); run("x y", "x%ty"); run("May", "%B"); run("may 5", "%b %d"); run("Maybe", "%B"); run("Sund", "%A");
    run("2024 Feb", "%Y %b"); run("Feb 29", "%b %d"); run("2024 29", "%Y %d"); run("2100-02-29", "%Y-%m-%d"); run("2000-12-31", "%Y-%m-%d");
}
