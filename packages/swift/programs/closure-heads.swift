// Where a closure says what it is given: what it takes along may be on lines of its own before that.
var f: (Int) -> Void = { _ in }
let a = 1, b = 2
f = {
    [
        x = a,
        y = b
    ]
    _ in

    _ = x
    print(x + y)
}
f(1)
f = {
    [a]
    n in
    print(a + n)
}
f(4)
f = {
    [a]
    (n: Int) -> Void in
    print(a + n)
}
f(5)

// A wrapped variable in a closure that is tried with more than one function
@propertyWrapper struct W<T> { var wrappedValue: T; var projectedValue: Int { 7 }; init(wrappedValue: T) { self.wrappedValue = wrappedValue } }
func each<T>(_ a: T, _ f: (T) -> String) -> String { f(a) }
func each<T>(_ a: T, n: Int = 0, _ f: (T) -> Int) -> Int { f(a) }
let s: String = each([1, 2]) { one in
    @W var one = one
    one.append($one)
    return "\(one)"
}
let n: Int = each([1, 2]) { one in
    @W var two = one
    two.append($two)
    return two.count
}
print(s, n)
