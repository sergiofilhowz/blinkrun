#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct { int32_t x, y; } small_point;
typedef struct { double x, y, z, w, v; } large_point;
typedef struct { uint8_t a; float b; uint16_t c; int64_t d; } mixed;
typedef union { int32_t i; float f; uint8_t bytes[4]; } either;
struct flags { unsigned on : 1; unsigned level : 5; int shift : 4; };

enum color { COLOR_RED, COLOR_GREEN = 5, COLOR_BLUE };
typedef int (*reducer)(int, int);
typedef void (*visitor)(void *context, const char *name, int value);
typedef struct node { struct node *next; int value; } node;

#define SHAPES_MAX 128
#define SHAPES_NAME "shapes"

extern int shapes_made;
extern const char *const shapes_words[3];

int add(int a, int b);
double scale(double by, float also);
small_point swap(small_point p);
large_point grow(large_point p, double by);
mixed mix(mixed m, int by);
either either_of(float f);
struct flags flags_of(int level);
char *greet(const char *name);
int fold(const int *values, size_t count, int first, reducer with);
reducer best(bool greatest);
void visit(void *context, visitor each);
enum color next_color(enum color c);
node *push(node *list, int value);
void free_list(node *list);
int64_t many(int8_t a, uint8_t b, int16_t c, uint16_t d, int32_t e, uint32_t f, int64_t g, uint64_t h, double i);
void say(const char *text);
bool is_even(unsigned n);
void fill(int *values, int count);
