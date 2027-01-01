func f(_ a: Any) { print(a, type(of: a)) }
f([nil]); f([nil, nil]); f(["a": nil]); f([[nil]]); f([]); f([[]])
let x: Any = [nil]; print(x)
let z: Any? = ["k": nil] as Any; print(z as Any)
f([nil, 1]); f(["a": nil])
