// The names of Mach ports that a program has, and which rights to them. Nothing is sent: `mach_msg` isn't here.
#include <mach/mach_port.h>
#include <mach/kern_return.h>
#include <stdlib.h>
#include <string.h>

// What a name stands for. The rights to send to a port have the name of the one to receive from it, and a right to send once has its
// own, with `of` for the port's. Once nobody receives from a port, all names of it are dead.
struct port {
    mach_port_name_t name, of;
    mach_port_type_t type;
    mach_port_urefs_t sends, dead;
    mach_port_mscount_t made;
    mach_port_msgcount_t limit, once;
    int guarded;
    mach_port_context_t guard;
};
static struct port *ports;
static size_t count, room;
// The names that others give out, of threads and of the host, are below this one.
#define FIRST 0x10003
static mach_port_name_t next = FIRST;

static struct port *port_of(mach_port_name_t name) {
    for (size_t i = 0; i < count; i++)
        if (ports[i].name == name) return &ports[i];
    return 0;
}
static struct port *receiver(mach_port_name_t name, kern_return_t *why) {
    struct port *p = port_of(name);
    *why = !p || p->type & MACH_PORT_TYPE_DEAD_NAME ? KERN_INVALID_NAME : p->type & MACH_PORT_TYPE_RECEIVE ? KERN_SUCCESS : KERN_INVALID_RIGHT;
    return *why ? 0 : p;
}
static struct port *add(mach_port_type_t type) {
    if (count == room) ports = realloc(ports, (room = room ? 2 * room : 16) * sizeof *ports);
    struct port *p = &ports[count++];
    memset(p, 0, sizeof *p);
    p->name = next;
    p->type = type;
    next += 0x100;
    return p;
}
static void forget(struct port *p) { *p = ports[--count]; }

kern_return_t mach_port_allocate(ipc_space_t task, mach_port_right_t right, mach_port_name_t *name) {
    if (right != MACH_PORT_RIGHT_RECEIVE && right != MACH_PORT_RIGHT_PORT_SET && right != MACH_PORT_RIGHT_DEAD_NAME) return KERN_INVALID_VALUE;
    struct port *p = add(MACH_PORT_TYPE(right));
    p->dead = right == MACH_PORT_RIGHT_DEAD_NAME;
    p->limit = MACH_PORT_QLIMIT_DEFAULT;
    *name = p->name;
    return KERN_SUCCESS;
}

// Nobody receives from it any more.
static void close_port(struct port *p) {
    mach_port_name_t name = p->name;
    mach_port_urefs_t sends = p->sends;
    for (size_t i = 0; i < count; i++) {
        if (ports[i].of != name) continue;
        ports[i].type = MACH_PORT_TYPE_DEAD_NAME;
        ports[i].of = 0;
        ports[i].dead = 1;
    }
    if (!sends) {
        forget(p);
        return;
    }
    memset(p, 0, sizeof *p);
    p->name = name;
    p->type = MACH_PORT_TYPE_DEAD_NAME;
    p->dead = sends;
}

static kern_return_t add_sends(struct port *p, mach_port_delta_t by) {
    if (by < 0 && (mach_port_urefs_t)-by > p->sends) return KERN_INVALID_VALUE;
    p->sends += (mach_port_urefs_t)by;
    p->type = p->sends ? p->type | MACH_PORT_TYPE_SEND : p->type & ~MACH_PORT_TYPE_SEND;
    if (!p->type) forget(p);
    return KERN_SUCCESS;
}
static kern_return_t add_dead(struct port *p, mach_port_delta_t by) {
    if (by < 0 && (mach_port_urefs_t)-by > p->dead) return KERN_INVALID_VALUE;
    p->dead += (mach_port_urefs_t)by;
    if (!p->dead) forget(p);
    return KERN_SUCCESS;
}
static kern_return_t use_once(struct port *p) {
    struct port *of = port_of(p->of);
    if (of) of->once--;
    forget(p);
    return KERN_SUCCESS;
}

kern_return_t mach_port_deallocate(ipc_space_t task, mach_port_name_t name) {
    if (name < FIRST || name == MACH_PORT_DEAD) return KERN_SUCCESS;
    struct port *p = port_of(name);
    if (!p) return KERN_INVALID_NAME;
    if (p->type & MACH_PORT_TYPE_SEND) return add_sends(p, -1);
    if (p->type & MACH_PORT_TYPE_SEND_ONCE) return use_once(p);
    if (p->type & MACH_PORT_TYPE_DEAD_NAME) return add_dead(p, -1);
    if (p->type & MACH_PORT_TYPE_RECEIVE) return KERN_INVALID_RIGHT;
    forget(p);
    return KERN_SUCCESS;
}

kern_return_t mach_port_mod_refs(ipc_space_t task, mach_port_name_t name, mach_port_right_t right, mach_port_delta_t by) {
    if (!MACH_PORT_VALID(name) && (right == MACH_PORT_RIGHT_SEND || right == MACH_PORT_RIGHT_SEND_ONCE)) return KERN_SUCCESS;
    struct port *p = port_of(name);
    if (right >= MACH_PORT_RIGHT_LABELH) return KERN_INVALID_VALUE;
    if (!p) return KERN_INVALID_NAME;
    if (!(p->type & MACH_PORT_TYPE(right))) return KERN_INVALID_RIGHT;
    if (right == MACH_PORT_RIGHT_SEND) return add_sends(p, by);
    if (right == MACH_PORT_RIGHT_DEAD_NAME) return add_dead(p, by);
    if (!by) return KERN_SUCCESS;
    if (by != -1) return KERN_INVALID_VALUE;
    if (right == MACH_PORT_RIGHT_SEND_ONCE) return use_once(p);
    if (p->guarded) return KERN_INVALID_RIGHT;
    close_port(p);
    return KERN_SUCCESS;
}

kern_return_t mach_port_destroy(ipc_space_t task, mach_port_name_t name) {
    if (!MACH_PORT_VALID(name)) return KERN_SUCCESS;
    struct port *p = port_of(name);
    if (!p) return KERN_INVALID_NAME;
    if (p->type & MACH_PORT_TYPE_SEND_ONCE) return use_once(p);
    p->sends = 0;
    close_port(p);
    return KERN_SUCCESS;
}

kern_return_t mach_port_destruct(ipc_space_t task, mach_port_name_t name, mach_port_delta_t by, mach_port_context_t guard) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (!p) return why;
    if (by > 0) return KERN_INVALID_VALUE;
    if (p->guarded && p->guard != guard) return KERN_INVALID_ARGUMENT;
    if ((mach_port_urefs_t)-by > p->sends) return KERN_INVALID_RIGHT;
    p->sends -= (mach_port_urefs_t)-by;
    close_port(p);
    return KERN_SUCCESS;
}

kern_return_t mach_port_get_refs(ipc_space_t task, mach_port_name_t name, mach_port_right_t right, mach_port_urefs_t *refs) {
    if (right >= MACH_PORT_RIGHT_LABELH) return KERN_INVALID_VALUE;
    if (!MACH_PORT_VALID(name) && (right == MACH_PORT_RIGHT_SEND || right == MACH_PORT_RIGHT_SEND_ONCE)) {
        *refs = 1;
        return KERN_SUCCESS;
    }
    struct port *p = port_of(name);
    if (!p) return KERN_INVALID_NAME;
    *refs = right == MACH_PORT_RIGHT_SEND ? p->sends : right == MACH_PORT_RIGHT_DEAD_NAME ? p->dead : (p->type & MACH_PORT_TYPE(right)) != 0;
    return KERN_SUCCESS;
}

kern_return_t mach_port_type(ipc_space_t task, mach_port_name_t name, mach_port_type_t *type) {
    struct port *p = port_of(name);
    if (!p && name != MACH_PORT_DEAD) return KERN_INVALID_NAME;
    *type = p ? p->type : MACH_PORT_TYPE_DEAD_NAME;
    return KERN_SUCCESS;
}

static kern_return_t one_more(struct port *p, mach_msg_type_name_t how) {
    if (p->type & MACH_PORT_TYPE_DEAD_NAME) return KERN_INVALID_CAPABILITY;
    if (!(p->type & (how == MACH_MSG_TYPE_COPY_SEND ? MACH_PORT_TYPE_SEND : MACH_PORT_TYPE_RECEIVE))) return KERN_INVALID_RIGHT;
    p->made += how == MACH_MSG_TYPE_MAKE_SEND;
    return add_sends(p, 1);
}

// Here a program is all there is, so the port `from` is named as it is for itself.
kern_return_t mach_port_insert_right(ipc_space_t task, mach_port_name_t name, mach_port_t from, mach_msg_type_name_t how) {
    if (how < MACH_MSG_TYPE_MOVE_RECEIVE || how > MACH_MSG_TYPE_MAKE_SEND_ONCE || !MACH_PORT_VALID(name) != !MACH_PORT_VALID(from)) return KERN_INVALID_VALUE;
    struct port *p = port_of(from);
    if (!p) return KERN_INVALID_NAME;
    if (how == MACH_MSG_TYPE_MAKE_SEND || how == MACH_MSG_TYPE_COPY_SEND) return name == from ? one_more(p, how) : KERN_RIGHT_EXISTS;
    return KERN_NAME_EXISTS;
}

kern_return_t mach_port_extract_right(ipc_space_t task, mach_port_name_t name, mach_msg_type_name_t how, mach_port_t *out, mach_msg_type_name_t *kind) {
    struct port *p = port_of(name);
    if (!p) return KERN_INVALID_NAME;
    if (how == MACH_MSG_TYPE_MAKE_SEND_ONCE) {
        if (!(p->type & MACH_PORT_TYPE_RECEIVE)) return KERN_INVALID_RIGHT;
        p->once++;
        struct port *one = add(MACH_PORT_TYPE_SEND_ONCE);
        one->of = name;
        *out = one->name;
        *kind = MACH_MSG_TYPE_MOVE_SEND_ONCE;
        return KERN_SUCCESS;
    }
    if (how != MACH_MSG_TYPE_MAKE_SEND && how != MACH_MSG_TYPE_COPY_SEND) return KERN_INVALID_VALUE;
    kern_return_t why = one_more(p, how);
    if (why) return why;
    *out = name;
    *kind = MACH_MSG_TYPE_MOVE_SEND;
    return KERN_SUCCESS;
}

kern_return_t mach_port_set_mscount(ipc_space_t task, mach_port_name_t name, mach_port_mscount_t made) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (p) p->made = made;
    return why;
}

kern_return_t mach_port_guard(ipc_space_t task, mach_port_name_t name, mach_port_context_t guard, boolean_t strict) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (!p) return why;
    if (p->guarded) return KERN_INVALID_ARGUMENT;
    p->guarded = 1;
    p->guard = guard;
    return KERN_SUCCESS;
}
kern_return_t mach_port_unguard(ipc_space_t task, mach_port_name_t name, mach_port_context_t guard) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (!p) return why;
    if (!p->guarded || p->guard != guard) return KERN_INVALID_ARGUMENT;
    p->guarded = 0;
    return KERN_SUCCESS;
}

kern_return_t mach_port_get_attributes(ipc_space_read_t task, mach_port_name_t name, mach_port_flavor_t what, mach_port_info_t out, mach_msg_type_number_t *n) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (!p) return MACH_PORT_VALID(name) ? why : KERN_INVALID_RIGHT;
    if (what == MACH_PORT_LIMITS_INFO && *n >= MACH_PORT_LIMITS_INFO_COUNT) {
        *(mach_port_limits_t *)out = (mach_port_limits_t){p->limit};
        *n = MACH_PORT_LIMITS_INFO_COUNT;
    } else if (what == MACH_PORT_RECEIVE_STATUS && *n >= MACH_PORT_RECEIVE_STATUS_COUNT) {
        *(mach_port_status_t *)out = (mach_port_status_t){.mps_mscount = p->made, .mps_qlimit = p->limit, .mps_sorights = p->once, .mps_srights = p->sends > 0};
        *n = MACH_PORT_RECEIVE_STATUS_COUNT;
    } else return KERN_FAILURE;
    return KERN_SUCCESS;
}
kern_return_t mach_port_set_attributes(ipc_space_t task, mach_port_name_t name, mach_port_flavor_t what, mach_port_info_t from, mach_msg_type_number_t n) {
    kern_return_t why;
    struct port *p = receiver(name, &why);
    if (!p) return why;
    if (what != MACH_PORT_LIMITS_INFO || n < MACH_PORT_LIMITS_INFO_COUNT) return KERN_FAILURE;
    mach_port_msgcount_t limit = ((mach_port_limits_t *)from)->mpl_qlimit;
    if (limit > MACH_PORT_QLIMIT_MAX) return KERN_INVALID_VALUE;
    p->limit = limit;
    return KERN_SUCCESS;
}
