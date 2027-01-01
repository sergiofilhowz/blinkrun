// swift-nio's module in C of this name: what event loop a thread runs. In C it is in variables of each thread, and a thread is a stack here.

import Darwin

private func made() -> pthread_key_t {
    var key = pthread_key_t()
    pthread_key_create(&key, nil)
    return key
}
private let id = made(), loop = made()

public func c_nio_posix_get_el_id() -> UInt { return UInt(bitPattern: pthread_getspecific(id)) }
public func c_nio_posix_set_el_id(_ to: UInt) { pthread_setspecific(id, UnsafeRawPointer(bitPattern: to)) }
public func c_nio_posix_get_el_ptr() -> UnsafeMutableRawPointer! { return pthread_getspecific(loop) }
public func c_nio_posix_set_el_ptr(_ to: UnsafeMutableRawPointer!) { pthread_setspecific(loop, to) }
