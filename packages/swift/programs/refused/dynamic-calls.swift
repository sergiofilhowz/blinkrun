// What `@dynamicMemberLookup` and `@dynamicCallable` don't make callable
@dynamicMemberLookup struct Names { subscript(dynamicMember name: String) -> Names { self } }
@dynamicCallable struct Listed { func dynamicallyCall(withArguments all: [Int]) -> Int { 0 } }
func go() {
    let n = Names(); _ = n.a.b
    _ = n.a() // refused
    _ = n() // refused
    let l = Listed(); _ = l(1, 2)
    _ = l("a") // refused
    _ = l(a: 1) // refused
}
go()
