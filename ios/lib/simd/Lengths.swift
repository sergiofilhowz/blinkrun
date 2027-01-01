// Written by simd.py

@inline(__always) public func simd_dot<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_reduce_add(x * y) }
@inline(__always) public func simd_length_squared<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_dot(x, x) }
@inline(__always) public func simd_norm_one<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_reduce_add(simd_abs(x)) }
@inline(__always) public func simd_norm_inf<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_reduce_max(simd_abs(x)) }
@inline(__always) public func simd_length<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_distance<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_length(x - y) }
@inline(__always) public func simd_normalize<T: _SIMDReal>(_ x: SIMD2<T>) -> SIMD2<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_project<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD2<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_precise_length<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_precise_distance<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_precise_length(x - y) }
@inline(__always) public func simd_precise_normalize<T: _SIMDReal>(_ x: SIMD2<T>) -> SIMD2<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_precise_project<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD2<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_fast_length<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_fast_distance<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_fast_length(x - y) }
@inline(__always) public func simd_fast_normalize<T: _SIMDReal>(_ x: SIMD2<T>) -> SIMD2<T> { x * simd_fast_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_fast_project<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD2<T> { simd_dot(x, y) * simd_fast_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_distance_squared<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_length_squared(x - y) }
@inline(__always) public func simd_reflect<T: _SIMDReal>(_ x: SIMD2<T>, _ n: SIMD2<T>) -> SIMD2<T> { let d = -2 * simd_dot(x, n); return x.addingProduct(d, n) }
@inline(__always) public func simd_refract<T: _SIMDReal>(_ x: SIMD2<T>, _ n: SIMD2<T>, _ eta: T) -> SIMD2<T> { let d = simd_dot(x, n), k = T(1).addingProduct(-(eta * eta), T(1).addingProduct(-d, d)); return k >= 0 ? (eta * x).addingProduct(-(k.squareRoot().addingProduct(eta, d)), n) : SIMD2<T>() }
@inline(__always) public func dot<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_dot(x, y) }
@inline(__always) public func length<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_length(x) }
@inline(__always) public func length_squared<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_length_squared(x) }
@inline(__always) public func norm_one<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_norm_one(x) }
@inline(__always) public func norm_inf<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_norm_inf(x) }
@inline(__always) public func distance<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_distance(x, y) }
@inline(__always) public func distance_squared<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> T { simd_distance_squared(x, y) }
@inline(__always) public func normalize<T: _SIMDReal>(_ x: SIMD2<T>) -> SIMD2<T> { simd_normalize(x) }
@inline(__always) public func project<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD2<T> { simd_project(x, y) }
@inline(__always) public func reflect<T: _SIMDReal>(_ x: SIMD2<T>, n: SIMD2<T>) -> SIMD2<T> { simd_reflect(x, n) }
@inline(__always) public func refract<T: _SIMDReal>(_ x: SIMD2<T>, n: SIMD2<T>, eta: T) -> SIMD2<T> { simd_refract(x, n, eta) }
@inline(__always) public func reduce_add<T: _SIMDReal>(_ x: SIMD2<T>) -> T { simd_reduce_add(x) }
@inline(__always) public func simd_almost_equal_elements<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>, _ tolerance: T) -> Bool { SIMD2<T>._all(x, y) { abs($0 - $1) <= tolerance } }
@inline(__always) public func simd_almost_equal_elements_relative<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>, _ tolerance: T) -> Bool { SIMD2<T>._all(x, y) { abs($0 - $1) <= tolerance * abs($0) } }
@inline(__always) public func simd_dot<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_reduce_add(x * y) }
@inline(__always) public func simd_length_squared<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_dot(x, x) }
@inline(__always) public func simd_norm_one<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_reduce_add(simd_abs(x)) }
@inline(__always) public func simd_norm_inf<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_reduce_max(simd_abs(x)) }
@inline(__always) public func simd_length<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_distance<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_length(x - y) }
@inline(__always) public func simd_normalize<T: _SIMDReal>(_ x: SIMD3<T>) -> SIMD3<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_project<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_precise_length<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_precise_distance<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_precise_length(x - y) }
@inline(__always) public func simd_precise_normalize<T: _SIMDReal>(_ x: SIMD3<T>) -> SIMD3<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_precise_project<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_fast_length<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_fast_distance<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_fast_length(x - y) }
@inline(__always) public func simd_fast_normalize<T: _SIMDReal>(_ x: SIMD3<T>) -> SIMD3<T> { x * simd_fast_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_fast_project<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> { simd_dot(x, y) * simd_fast_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_distance_squared<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_length_squared(x - y) }
@inline(__always) public func simd_reflect<T: _SIMDReal>(_ x: SIMD3<T>, _ n: SIMD3<T>) -> SIMD3<T> { let d = -2 * simd_dot(x, n); return x.addingProduct(d, n) }
@inline(__always) public func simd_refract<T: _SIMDReal>(_ x: SIMD3<T>, _ n: SIMD3<T>, _ eta: T) -> SIMD3<T> { let d = simd_dot(x, n), k = T(1).addingProduct(-(eta * eta), T(1).addingProduct(-d, d)); return k >= 0 ? (eta * x).addingProduct(-(k.squareRoot().addingProduct(eta, d)), n) : SIMD3<T>() }
@inline(__always) public func dot<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_dot(x, y) }
@inline(__always) public func length<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_length(x) }
@inline(__always) public func length_squared<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_length_squared(x) }
@inline(__always) public func norm_one<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_norm_one(x) }
@inline(__always) public func norm_inf<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_norm_inf(x) }
@inline(__always) public func distance<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_distance(x, y) }
@inline(__always) public func distance_squared<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> T { simd_distance_squared(x, y) }
@inline(__always) public func normalize<T: _SIMDReal>(_ x: SIMD3<T>) -> SIMD3<T> { simd_normalize(x) }
@inline(__always) public func project<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> { simd_project(x, y) }
@inline(__always) public func reflect<T: _SIMDReal>(_ x: SIMD3<T>, n: SIMD3<T>) -> SIMD3<T> { simd_reflect(x, n) }
@inline(__always) public func refract<T: _SIMDReal>(_ x: SIMD3<T>, n: SIMD3<T>, eta: T) -> SIMD3<T> { simd_refract(x, n, eta) }
@inline(__always) public func reduce_add<T: _SIMDReal>(_ x: SIMD3<T>) -> T { simd_reduce_add(x) }
@inline(__always) public func simd_almost_equal_elements<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>, _ tolerance: T) -> Bool { SIMD3<T>._all(x, y) { abs($0 - $1) <= tolerance } }
@inline(__always) public func simd_almost_equal_elements_relative<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>, _ tolerance: T) -> Bool { SIMD3<T>._all(x, y) { abs($0 - $1) <= tolerance * abs($0) } }
@inline(__always) public func simd_dot<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_reduce_add(x * y) }
@inline(__always) public func simd_length_squared<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_dot(x, x) }
@inline(__always) public func simd_norm_one<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_reduce_add(simd_abs(x)) }
@inline(__always) public func simd_norm_inf<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_reduce_max(simd_abs(x)) }
@inline(__always) public func simd_length<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_distance<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_length(x - y) }
@inline(__always) public func simd_normalize<T: _SIMDReal>(_ x: SIMD4<T>) -> SIMD4<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_project<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> SIMD4<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_precise_length<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_precise_distance<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_precise_length(x - y) }
@inline(__always) public func simd_precise_normalize<T: _SIMDReal>(_ x: SIMD4<T>) -> SIMD4<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_precise_project<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> SIMD4<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_fast_length<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_fast_distance<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_fast_length(x - y) }
@inline(__always) public func simd_fast_normalize<T: _SIMDReal>(_ x: SIMD4<T>) -> SIMD4<T> { x * simd_fast_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_fast_project<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> SIMD4<T> { simd_dot(x, y) * simd_fast_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_distance_squared<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_length_squared(x - y) }
@inline(__always) public func simd_reflect<T: _SIMDReal>(_ x: SIMD4<T>, _ n: SIMD4<T>) -> SIMD4<T> { let d = -2 * simd_dot(x, n); return x.addingProduct(d, n) }
@inline(__always) public func simd_refract<T: _SIMDReal>(_ x: SIMD4<T>, _ n: SIMD4<T>, _ eta: T) -> SIMD4<T> { let d = simd_dot(x, n), k = T(1).addingProduct(-(eta * eta), T(1).addingProduct(-d, d)); return k >= 0 ? (eta * x).addingProduct(-(k.squareRoot().addingProduct(eta, d)), n) : SIMD4<T>() }
@inline(__always) public func dot<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_dot(x, y) }
@inline(__always) public func length<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_length(x) }
@inline(__always) public func length_squared<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_length_squared(x) }
@inline(__always) public func norm_one<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_norm_one(x) }
@inline(__always) public func norm_inf<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_norm_inf(x) }
@inline(__always) public func distance<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_distance(x, y) }
@inline(__always) public func distance_squared<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> T { simd_distance_squared(x, y) }
@inline(__always) public func normalize<T: _SIMDReal>(_ x: SIMD4<T>) -> SIMD4<T> { simd_normalize(x) }
@inline(__always) public func project<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>) -> SIMD4<T> { simd_project(x, y) }
@inline(__always) public func reflect<T: _SIMDReal>(_ x: SIMD4<T>, n: SIMD4<T>) -> SIMD4<T> { simd_reflect(x, n) }
@inline(__always) public func refract<T: _SIMDReal>(_ x: SIMD4<T>, n: SIMD4<T>, eta: T) -> SIMD4<T> { simd_refract(x, n, eta) }
@inline(__always) public func reduce_add<T: _SIMDReal>(_ x: SIMD4<T>) -> T { simd_reduce_add(x) }
@inline(__always) public func simd_almost_equal_elements<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>, _ tolerance: T) -> Bool { SIMD4<T>._all(x, y) { abs($0 - $1) <= tolerance } }
@inline(__always) public func simd_almost_equal_elements_relative<T: _SIMDReal>(_ x: SIMD4<T>, _ y: SIMD4<T>, _ tolerance: T) -> Bool { SIMD4<T>._all(x, y) { abs($0 - $1) <= tolerance * abs($0) } }
@inline(__always) public func simd_dot<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> T { simd_reduce_add(x * y) }
@inline(__always) public func simd_length_squared<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_dot(x, x) }
@inline(__always) public func simd_norm_one<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_reduce_add(simd_abs(x)) }
@inline(__always) public func simd_norm_inf<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_reduce_max(simd_abs(x)) }
@inline(__always) public func simd_length<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_distance<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> T { simd_length(x - y) }
@inline(__always) public func simd_normalize<T: _SIMDReal>(_ x: SIMD8<T>) -> SIMD8<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_project<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> SIMD8<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_precise_length<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_precise_distance<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> T { simd_precise_length(x - y) }
@inline(__always) public func simd_precise_normalize<T: _SIMDReal>(_ x: SIMD8<T>) -> SIMD8<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_precise_project<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> SIMD8<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_fast_length<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_fast_distance<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> T { simd_fast_length(x - y) }
@inline(__always) public func simd_fast_normalize<T: _SIMDReal>(_ x: SIMD8<T>) -> SIMD8<T> { x * simd_fast_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_fast_project<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> SIMD8<T> { simd_dot(x, y) * simd_fast_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_distance_squared<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>) -> T { simd_length_squared(x - y) }
@inline(__always) public func simd_almost_equal_elements<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>, _ tolerance: T) -> Bool { SIMD8<T>._all(x, y) { abs($0 - $1) <= tolerance } }
@inline(__always) public func simd_almost_equal_elements_relative<T: _SIMDReal>(_ x: SIMD8<T>, _ y: SIMD8<T>, _ tolerance: T) -> Bool { SIMD8<T>._all(x, y) { abs($0 - $1) <= tolerance * abs($0) } }
@inline(__always) public func simd_dot<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> T { simd_reduce_add(x * y) }
@inline(__always) public func simd_length_squared<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_dot(x, x) }
@inline(__always) public func simd_norm_one<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_reduce_add(simd_abs(x)) }
@inline(__always) public func simd_norm_inf<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_reduce_max(simd_abs(x)) }
@inline(__always) public func simd_length<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_distance<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> T { simd_length(x - y) }
@inline(__always) public func simd_normalize<T: _SIMDReal>(_ x: SIMD16<T>) -> SIMD16<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_project<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> SIMD16<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_precise_length<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_precise_distance<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> T { simd_precise_length(x - y) }
@inline(__always) public func simd_precise_normalize<T: _SIMDReal>(_ x: SIMD16<T>) -> SIMD16<T> { x * simd_precise_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_precise_project<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> SIMD16<T> { simd_dot(x, y) * simd_precise_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_fast_length<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_length_squared(x).squareRoot() }
@inline(__always) public func simd_fast_distance<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> T { simd_fast_length(x - y) }
@inline(__always) public func simd_fast_normalize<T: _SIMDReal>(_ x: SIMD16<T>) -> SIMD16<T> { x * simd_fast_rsqrt(simd_length_squared(x)) }
@inline(__always) public func simd_fast_project<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> SIMD16<T> { simd_dot(x, y) * simd_fast_recip(simd_length_squared(y)) * y }
@inline(__always) public func simd_distance_squared<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>) -> T { simd_length_squared(x - y) }
@inline(__always) public func simd_almost_equal_elements<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>, _ tolerance: T) -> Bool { SIMD16<T>._all(x, y) { abs($0 - $1) <= tolerance } }
@inline(__always) public func simd_almost_equal_elements_relative<T: _SIMDReal>(_ x: SIMD16<T>, _ y: SIMD16<T>, _ tolerance: T) -> Bool { SIMD16<T>._all(x, y) { abs($0 - $1) <= tolerance * abs($0) } }
@inline(__always) public func simd_cross<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> {
    SIMD3((-(x.z * y.y)).addingProduct(x.y, y.z), (-(x.x * y.z)).addingProduct(x.z, y.x), (-(x.y * y.x)).addingProduct(x.x, y.y))
}
@inline(__always) public func simd_cross<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD3<T> { SIMD3(0, 0, (-(x.y * y.x)).addingProduct(x.x, y.y)) }
@inline(__always) public func cross<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> {
    SIMD3((-(x.z * y.y)).addingProduct(x.y, y.z), (-(x.x * y.z)).addingProduct(x.z, y.x), (-(x.y * y.x)).addingProduct(x.x, y.y))
}
@inline(__always) public func cross<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD3<T> { SIMD3(0, 0, (-(x.y * y.x)).addingProduct(x.x, y.y)) }
