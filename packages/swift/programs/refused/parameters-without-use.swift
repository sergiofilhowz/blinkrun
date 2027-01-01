// What stands in `<…>` of a function has to be in what it takes or gives: nobody could say what it is otherwise
func g<T>() {} // refused
func h<T>() -> T? { nil }
func i<T>(_ t: T.Type) {}
func m<C: Collection>(_ e: C.Element) {} // refused
func n<C: Collection>(_ c: C, _ e: C.Element) {}
func o<C: Collection, E>(_ c: C) where E == C.Element {}
func p<T>(_ f: (T) -> Void) {}
func q<each T>() {} // refused
func r<each T>(_ t: repeat each T) {}
struct S {
    init<T>() {} // refused
    init<T>(of: T.Type) {}
    subscript<T>(i: Int) -> Int { i } // refused
    subscript<T>(i: Int) -> T? { nil }
    func h<T, U>(_ a: T) {} // refused
}
struct Box<T> { func put() {} }
