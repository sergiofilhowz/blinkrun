import Darwin
import Darwin.Mach
let me = mach_task_self_
func refs(_ n: mach_port_name_t) -> String {
    (0..<5).map { k in var c: mach_port_urefs_t = 77; let r = mach_port_get_refs(me, n, mach_port_right_t(k), &c); return "\(r):\(c)" }.joined(separator: " ")
}
func type(_ n: mach_port_name_t) -> String { var t: mach_port_type_t = 0; let r = mach_port_type(me, n, &t); return "\(r):\(String(t & 0x1f0000, radix: 16))" }
func status(_ n: mach_port_name_t) -> String {
    var s = mach_port_status(), c = mach_msg_type_number_t(MemoryLayout<mach_port_status>.size / 4)
    let r = withUnsafeMutablePointer(to: &s) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(c)) { mach_port_get_attributes(me, n, MACH_PORT_RECEIVE_STATUS, $0, &c) } }
    return "\(r) ms\(s.mps_mscount) q\(s.mps_qlimit) m\(s.mps_msgcount) so\(s.mps_sorights) s\(s.mps_srights) c\(c)"
}
var a: mach_port_name_t = 0
print("alloc", mach_port_allocate(me, MACH_PORT_RIGHT_RECEIVE, &a), a != 0, refs(a), type(a), status(a))
let MAKE = mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND), COPY = mach_msg_type_name_t(MACH_MSG_TYPE_COPY_SEND)
print("copy without", mach_port_insert_right(me, a, a, COPY))
print("make", mach_port_insert_right(me, a, a, MAKE), refs(a), type(a), status(a))
print("copy", mach_port_insert_right(me, a, a, COPY), refs(a), status(a))
var once: mach_port_name_t = 0, kind: mach_msg_type_name_t = 0
print("once", mach_port_extract_right(me, a, mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND_ONCE), &once, &kind), once != a, kind, refs(once), type(once), status(a))
var sent: mach_port_name_t = 0
print("extract send", mach_port_extract_right(me, a, MAKE, &sent, &kind), sent == a, kind, refs(a), status(a))
print("drop", mach_port_deallocate(me, a), refs(a)); print("mod", mach_port_mod_refs(me, a, MACH_PORT_RIGHT_SEND, 3), refs(a), mach_port_mod_refs(me, a, MACH_PORT_RIGHT_SEND, -9), mach_port_mod_refs(me, a, MACH_PORT_RIGHT_SEND_ONCE, 1))
print("ms", mach_port_set_mscount(me, a, 7), status(a))
print("guard", mach_port_guard(me, a, 42, 0), mach_port_guard(me, a, 42, 0), status(a))
print("unguard", mach_port_unguard(me, a, 42), mach_port_guard(me, a, 5, 0))
print("destruct", mach_port_destruct(me, a, -1, 5), refs(a), type(a), refs(once), type(once), status(a))
print("dead", mach_port_insert_right(me, a, a, COPY), mach_port_insert_right(me, a, a, MAKE), mach_port_guard(me, a, 1, 0), mach_port_set_mscount(me, a, 1))
while mach_port_deallocate(me, a) == 0 { print("gone one", refs(a)) }
print("none", mach_port_deallocate(me, a), refs(a), type(a), mach_port_insert_right(me, a, a, COPY), status(a), mach_port_deallocate(me, once), mach_port_deallocate(me, once))
for n in [0, 0xffffffff] as [mach_port_name_t] { print(n, mach_port_deallocate(me, n), refs(n), type(n), mach_port_insert_right(me, n, n, COPY), mach_port_insert_right(me, n, n, MAKE), status(n), mach_port_mod_refs(me, n, 0, 1)) }
var d: mach_port_name_t = 0, s: mach_port_name_t = 0, x: mach_port_name_t = 0
print("dead name", mach_port_allocate(me, MACH_PORT_RIGHT_DEAD_NAME, &d), refs(d), type(d), "set", mach_port_allocate(me, MACH_PORT_RIGHT_PORT_SET, &s), refs(s), type(s), mach_port_allocate(me, 9, &x), mach_port_allocate(me, MACH_PORT_RIGHT_SEND, &x))
print(mach_port_deallocate(me, d), mach_port_deallocate(me, s), mach_port_mod_refs(me, s, MACH_PORT_RIGHT_PORT_SET, -1), refs(s))
var b: mach_port_name_t = 0; _ = mach_port_allocate(me, MACH_PORT_RIGHT_RECEIVE, &b)
print("receive", mach_port_deallocate(me, b), mach_port_mod_refs(me, b, MACH_PORT_RIGHT_RECEIVE, 1), mach_port_mod_refs(me, b, MACH_PORT_RIGHT_RECEIVE, -1), refs(b), a != b)
var l = mach_port_limits(mpl_qlimit: 9); _ = mach_port_allocate(me, MACH_PORT_RIGHT_RECEIVE, &b)
print("limit", withUnsafeMutablePointer(to: &l) { $0.withMemoryRebound(to: integer_t.self, capacity: 1) { mach_port_set_attributes(me, b, MACH_PORT_LIMITS_INFO, $0, 1) } }, status(b))
print("once by insert", mach_port_insert_right(me, b, b, mach_msg_type_name_t(MACH_MSG_TYPE_MAKE_SEND_ONCE)), mach_port_insert_right(me, b, a, MAKE), mach_port_destruct(me, b, 0, 1 - 1), refs(b))
