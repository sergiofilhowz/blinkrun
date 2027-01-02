// A name that a protocol has for an associated type, and an extension of it in another module for what makes one
import Reading
import Routing

struct Site: Router {
    typealias In = Request
    typealias Out = Int
    var body: some Router<Int> { Body(3) }
}
func namesByExtensions() { print(Site().body) }
namesByExtensions()
