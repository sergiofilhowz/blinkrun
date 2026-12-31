class Animal {
    let name: String
    init(name: String) { self.name = name }
    func sound() -> String { return "..." }
    deinit { print("bye \(name)") }
}
final class Dog: Animal {
    override func sound() -> String { return "Woof" }
}
func talk(_ a: Animal) { print("\(a.name) says \(a.sound())") }
do {
    let d = Dog(name: "Rex")
    talk(d)
    talk(Animal(name: "Thing"))
}
var weak1: Animal? = Dog(name: "W")
weak var w = weak1
print(w?.name ?? "none")
weak1 = nil
print(w?.name ?? "none")
