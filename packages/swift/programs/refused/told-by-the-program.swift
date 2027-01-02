// What a program itself has the compiler say: `#error` is refused wherever it stands, and a
// `#warning` is not. What is in a part for others says nothing.
#warning("not yet")
#if os(Linux)
#error("for others")
#endif
#error("at the top") // refused: at the top

struct A {
    #warning("in a type")
    #error("in a type") // refused: in a type
    var a = 1
    func f(_ a: Int) -> Int {
        #error("in a function") // refused: in a function
        switch a {
        #warning("before a case")
        case 1: return 2
        default: return 3
        }
    }
}
