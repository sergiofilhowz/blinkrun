// A variable of a body with a wrapper that has no value yet
@propertyWrapper struct Plain { var wrappedValue: Int; init(wrappedValue: Int) { self.wrappedValue = wrappedValue } }
@propertyWrapper struct Given { var wrappedValue: Int; init(given: Int) { wrappedValue = given } }
func early() {
    @Plain var a: Int
    print(a) // refused
    a = 1
    print(a)
    @Given var b: Int
    b = 1 // refused
}
