// A generic type said without its parameters, inside of itself, is the type that it is there
struct Files {
    struct Items<Item> {
        var has: [Item] = []
        init() {}
        func again() -> Items<Item> { let new = Items(); print(type(of: new)); return new }
        mutating func add(_ x: Item) {
            var more = [Items<Item>]()
            let one = Items()
            more.append(one)
            has.append(x)
            print(more.count, has.count)
        }
    }
}
var texts = Files.Items<String>()
_ = texts.again()
texts.add("a")
struct Outer<T> {
    struct Inner<U> {
        init() {}
        func say() { print(type(of: Inner()), type(of: Outer<U>.Inner<T>())) }
    }
}
Outer<Int>.Inner<String>().say()
struct Box<T> {
    var x = [T]()
    init() {}
    func say() {
        let list = [Box()]
        print(type(of: list), Box.self)
    }
}
Box<Int>().say()
