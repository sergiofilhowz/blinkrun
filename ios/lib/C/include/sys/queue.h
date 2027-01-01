#pragma once
// Lists whose links are in what is listed: see queue(3).
// One way, with the first
#define SLIST_HEAD(name, type) \
    struct name { \
        struct type *slh_first; \
    }
#define SLIST_HEAD_INITIALIZER(head) {NULL}
#define SLIST_ENTRY(type) \
    struct { \
        struct type *sle_next; \
    }
#define SLIST_FIRST(head) ((head)->slh_first)
#define SLIST_EMPTY(head) (SLIST_FIRST(head) == NULL)
#define SLIST_NEXT(it, field) ((it)->field.sle_next)
#define SLIST_INIT(head) do { SLIST_FIRST(head) = NULL; } while (0)
#define SLIST_FOREACH(var, head, field) for ((var) = SLIST_FIRST(head); (var); (var) = SLIST_NEXT(var, field))
#define SLIST_FOREACH_SAFE(var, head, field, next) \
    for ((var) = SLIST_FIRST(head); (var) && ((next) = SLIST_NEXT(var, field), 1); (var) = (next))
#define SLIST_INSERT_HEAD(head, it, field) \
    do { \
        SLIST_NEXT(it, field) = SLIST_FIRST(head); \
        SLIST_FIRST(head) = (it); \
    } while (0)
#define SLIST_INSERT_AFTER(after, it, field) \
    do { \
        SLIST_NEXT(it, field) = SLIST_NEXT(after, field); \
        SLIST_NEXT(after, field) = (it); \
    } while (0)
#define SLIST_REMOVE_HEAD(head, field) do { SLIST_FIRST(head) = SLIST_NEXT(SLIST_FIRST(head), field); } while (0)
#define SLIST_REMOVE_AFTER(it, field) do { SLIST_NEXT(it, field) = SLIST_NEXT(SLIST_NEXT(it, field), field); } while (0)
#define SLIST_REMOVE(head, it, type, field) \
    do { \
        if (SLIST_FIRST(head) == (it)) SLIST_REMOVE_HEAD(head, field); \
        else { \
            struct type *__at = SLIST_FIRST(head); \
            while (SLIST_NEXT(__at, field) != (it)) __at = SLIST_NEXT(__at, field); \
            SLIST_REMOVE_AFTER(__at, field); \
        } \
    } while (0)

// One way, with the first and the last
#define STAILQ_HEAD(name, type) \
    struct name { \
        struct type *stqh_first; \
        struct type **stqh_last; \
    }
#define STAILQ_HEAD_INITIALIZER(head) {NULL, &(head).stqh_first}
#define STAILQ_ENTRY(type) \
    struct { \
        struct type *stqe_next; \
    }
#define STAILQ_FIRST(head) ((head)->stqh_first)
#define STAILQ_EMPTY(head) (STAILQ_FIRST(head) == NULL)
#define STAILQ_NEXT(it, field) ((it)->field.stqe_next)
#define STAILQ_INIT(head) \
    do { \
        STAILQ_FIRST(head) = NULL; \
        (head)->stqh_last = &STAILQ_FIRST(head); \
    } while (0)
#define STAILQ_LAST(head, type, field) \
    (STAILQ_EMPTY(head) ? NULL : (struct type *)(void *)((char *)((head)->stqh_last) - __builtin_offsetof(struct type, field)))
#define STAILQ_FOREACH(var, head, field) for ((var) = STAILQ_FIRST(head); (var); (var) = STAILQ_NEXT(var, field))
#define STAILQ_FOREACH_SAFE(var, head, field, next) \
    for ((var) = STAILQ_FIRST(head); (var) && ((next) = STAILQ_NEXT(var, field), 1); (var) = (next))
#define STAILQ_INSERT_HEAD(head, it, field) \
    do { \
        if ((STAILQ_NEXT(it, field) = STAILQ_FIRST(head)) == NULL) (head)->stqh_last = &STAILQ_NEXT(it, field); \
        STAILQ_FIRST(head) = (it); \
    } while (0)
#define STAILQ_INSERT_TAIL(head, it, field) \
    do { \
        STAILQ_NEXT(it, field) = NULL; \
        *(head)->stqh_last = (it); \
        (head)->stqh_last = &STAILQ_NEXT(it, field); \
    } while (0)
#define STAILQ_INSERT_AFTER(head, after, it, field) \
    do { \
        if ((STAILQ_NEXT(it, field) = STAILQ_NEXT(after, field)) == NULL) (head)->stqh_last = &STAILQ_NEXT(it, field); \
        STAILQ_NEXT(after, field) = (it); \
    } while (0)
#define STAILQ_REMOVE_HEAD(head, field) \
    do { \
        if ((STAILQ_FIRST(head) = STAILQ_NEXT(STAILQ_FIRST(head), field)) == NULL) (head)->stqh_last = &STAILQ_FIRST(head); \
    } while (0)
#define STAILQ_REMOVE_HEAD_UNTIL(head, it, field) \
    do { \
        if ((STAILQ_FIRST(head) = STAILQ_NEXT(it, field)) == NULL) (head)->stqh_last = &STAILQ_FIRST(head); \
    } while (0)
#define STAILQ_REMOVE_AFTER(head, it, field) \
    do { \
        if ((STAILQ_NEXT(it, field) = STAILQ_NEXT(STAILQ_NEXT(it, field), field)) == NULL) (head)->stqh_last = &STAILQ_NEXT(it, field); \
    } while (0)
#define STAILQ_REMOVE(head, it, type, field) \
    do { \
        if (STAILQ_FIRST(head) == (it)) STAILQ_REMOVE_HEAD(head, field); \
        else { \
            struct type *__at = STAILQ_FIRST(head); \
            while (STAILQ_NEXT(__at, field) != (it)) __at = STAILQ_NEXT(__at, field); \
            STAILQ_REMOVE_AFTER(head, __at, field); \
        } \
    } while (0)
#define STAILQ_CONCAT(to, from) \
    do { \
        if (!STAILQ_EMPTY(from)) { \
            *(to)->stqh_last = (from)->stqh_first; \
            (to)->stqh_last = (from)->stqh_last; \
            STAILQ_INIT(from); \
        } \
    } while (0)
#define STAILQ_SWAP(a, b, type) \
    do { \
        struct type *__first = STAILQ_FIRST(a), **__last = (a)->stqh_last; \
        STAILQ_FIRST(a) = STAILQ_FIRST(b); \
        (a)->stqh_last = (b)->stqh_last; \
        STAILQ_FIRST(b) = __first; \
        (b)->stqh_last = __last; \
        if (STAILQ_EMPTY(a)) (a)->stqh_last = &STAILQ_FIRST(a); \
        if (STAILQ_EMPTY(b)) (b)->stqh_last = &STAILQ_FIRST(b); \
    } while (0)

// Both ways, with the first
#define LIST_HEAD(name, type) \
    struct name { \
        struct type *lh_first; \
    }
#define LIST_HEAD_INITIALIZER(head) {NULL}
#define LIST_ENTRY(type) \
    struct { \
        struct type *le_next; \
        struct type **le_prev; \
    }
#define LIST_FIRST(head) ((head)->lh_first)
#define LIST_EMPTY(head) (LIST_FIRST(head) == NULL)
#define LIST_NEXT(it, field) ((it)->field.le_next)
#define LIST_INIT(head) do { LIST_FIRST(head) = NULL; } while (0)
#define LIST_FOREACH(var, head, field) for ((var) = LIST_FIRST(head); (var); (var) = LIST_NEXT(var, field))
#define LIST_FOREACH_SAFE(var, head, field, next) \
    for ((var) = LIST_FIRST(head); (var) && ((next) = LIST_NEXT(var, field), 1); (var) = (next))
#define LIST_INSERT_HEAD(head, it, field) \
    do { \
        if ((LIST_NEXT(it, field) = LIST_FIRST(head)) != NULL) LIST_FIRST(head)->field.le_prev = &LIST_NEXT(it, field); \
        LIST_FIRST(head) = (it); \
        (it)->field.le_prev = &LIST_FIRST(head); \
    } while (0)
#define LIST_INSERT_AFTER(after, it, field) \
    do { \
        if ((LIST_NEXT(it, field) = LIST_NEXT(after, field)) != NULL) LIST_NEXT(after, field)->field.le_prev = &LIST_NEXT(it, field); \
        LIST_NEXT(after, field) = (it); \
        (it)->field.le_prev = &LIST_NEXT(after, field); \
    } while (0)
#define LIST_INSERT_BEFORE(before, it, field) \
    do { \
        (it)->field.le_prev = (before)->field.le_prev; \
        LIST_NEXT(it, field) = (before); \
        *(before)->field.le_prev = (it); \
        (before)->field.le_prev = &LIST_NEXT(it, field); \
    } while (0)
#define LIST_REMOVE(it, field) \
    do { \
        if (LIST_NEXT(it, field) != NULL) LIST_NEXT(it, field)->field.le_prev = (it)->field.le_prev; \
        *(it)->field.le_prev = LIST_NEXT(it, field); \
    } while (0)
#define LIST_SWAP(a, b, type, field) \
    do { \
        struct type *__first = LIST_FIRST(a); \
        LIST_FIRST(a) = LIST_FIRST(b); \
        LIST_FIRST(b) = __first; \
        if (LIST_FIRST(a) != NULL) LIST_FIRST(a)->field.le_prev = &LIST_FIRST(a); \
        if (LIST_FIRST(b) != NULL) LIST_FIRST(b)->field.le_prev = &LIST_FIRST(b); \
    } while (0)

// Both ways, with the first and the last. The pointer before an entry begins as a head does, which is how the one before is found.
#define TAILQ_HEAD(name, type) \
    struct name { \
        struct type *tqh_first; \
        struct type **tqh_last; \
    }
#define TAILQ_HEAD_INITIALIZER(head) {NULL, &(head).tqh_first}
#define TAILQ_ENTRY(type) \
    struct { \
        struct type *tqe_next; \
        struct type **tqe_prev; \
    }
#define TAILQ_FIRST(head) ((head)->tqh_first)
#define TAILQ_EMPTY(head) (TAILQ_FIRST(head) == NULL)
#define TAILQ_NEXT(it, field) ((it)->field.tqe_next)
#define TAILQ_LAST(head, name) (*(((struct name *)((head)->tqh_last))->tqh_last))
#define TAILQ_PREV(it, name, field) (*(((struct name *)((it)->field.tqe_prev))->tqh_last))
#define TAILQ_INIT(head) \
    do { \
        TAILQ_FIRST(head) = NULL; \
        (head)->tqh_last = &TAILQ_FIRST(head); \
    } while (0)
#define TAILQ_FOREACH(var, head, field) for ((var) = TAILQ_FIRST(head); (var); (var) = TAILQ_NEXT(var, field))
#define TAILQ_FOREACH_SAFE(var, head, field, next) \
    for ((var) = TAILQ_FIRST(head); (var) && ((next) = TAILQ_NEXT(var, field), 1); (var) = (next))
#define TAILQ_FOREACH_REVERSE(var, head, name, field) for ((var) = TAILQ_LAST(head, name); (var); (var) = TAILQ_PREV(var, name, field))
#define TAILQ_FOREACH_REVERSE_SAFE(var, head, name, field, next) \
    for ((var) = TAILQ_LAST(head, name); (var) && ((next) = TAILQ_PREV(var, name, field), 1); (var) = (next))
#define TAILQ_INSERT_HEAD(head, it, field) \
    do { \
        if ((TAILQ_NEXT(it, field) = TAILQ_FIRST(head)) != NULL) TAILQ_FIRST(head)->field.tqe_prev = &TAILQ_NEXT(it, field); \
        else (head)->tqh_last = &TAILQ_NEXT(it, field); \
        TAILQ_FIRST(head) = (it); \
        (it)->field.tqe_prev = &TAILQ_FIRST(head); \
    } while (0)
#define TAILQ_INSERT_TAIL(head, it, field) \
    do { \
        TAILQ_NEXT(it, field) = NULL; \
        (it)->field.tqe_prev = (head)->tqh_last; \
        *(head)->tqh_last = (it); \
        (head)->tqh_last = &TAILQ_NEXT(it, field); \
    } while (0)
#define TAILQ_INSERT_AFTER(head, after, it, field) \
    do { \
        if ((TAILQ_NEXT(it, field) = TAILQ_NEXT(after, field)) != NULL) TAILQ_NEXT(it, field)->field.tqe_prev = &TAILQ_NEXT(it, field); \
        else (head)->tqh_last = &TAILQ_NEXT(it, field); \
        TAILQ_NEXT(after, field) = (it); \
        (it)->field.tqe_prev = &TAILQ_NEXT(after, field); \
    } while (0)
#define TAILQ_INSERT_BEFORE(before, it, field) \
    do { \
        (it)->field.tqe_prev = (before)->field.tqe_prev; \
        TAILQ_NEXT(it, field) = (before); \
        *(before)->field.tqe_prev = (it); \
        (before)->field.tqe_prev = &TAILQ_NEXT(it, field); \
    } while (0)
#define TAILQ_REMOVE(head, it, field) \
    do { \
        if (TAILQ_NEXT(it, field) != NULL) TAILQ_NEXT(it, field)->field.tqe_prev = (it)->field.tqe_prev; \
        else (head)->tqh_last = (it)->field.tqe_prev; \
        *(it)->field.tqe_prev = TAILQ_NEXT(it, field); \
    } while (0)
#define TAILQ_CONCAT(to, from, field) \
    do { \
        if (!TAILQ_EMPTY(from)) { \
            *(to)->tqh_last = (from)->tqh_first; \
            (from)->tqh_first->field.tqe_prev = (to)->tqh_last; \
            (to)->tqh_last = (from)->tqh_last; \
            TAILQ_INIT(from); \
        } \
    } while (0)
#define TAILQ_SWAP(a, b, type, field) \
    do { \
        struct type *__first = TAILQ_FIRST(a), **__last = (a)->tqh_last; \
        TAILQ_FIRST(a) = TAILQ_FIRST(b); \
        (a)->tqh_last = (b)->tqh_last; \
        TAILQ_FIRST(b) = __first; \
        (b)->tqh_last = __last; \
        if (TAILQ_FIRST(a) != NULL) TAILQ_FIRST(a)->field.tqe_prev = &TAILQ_FIRST(a); \
        else (a)->tqh_last = &TAILQ_FIRST(a); \
        if (TAILQ_FIRST(b) != NULL) TAILQ_FIRST(b)->field.tqe_prev = &TAILQ_FIRST(b); \
        else (b)->tqh_last = &TAILQ_FIRST(b); \
    } while (0)
