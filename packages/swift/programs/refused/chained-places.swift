// What `?` leads to is a place by itself alone
class A { var n = 0; var l = [1]; var t = (1, 2); var o: Int? = 1 }
let a: A? = A()
let c: A? = nil
var k = 0
a?.n = 1
a?.l[0] = 3
a?.o! = 5
((a!.n, k), _) = ((1, 2), 3)
(a!.t.0, a!.l[0]) = (7, 8)
(a?.n) = 1  // refused: cannot assign to immutable expression of type 'Int?'
(a?.l[0]) = 3  // refused: cannot assign to immutable expression of type 'Int?'
(a?.n, k) = (1, 2)  // refused: cannot assign to immutable expression of type 'Int?'
((a?.n), k) = (1, 2)  // refused: cannot assign to immutable expression of type 'Int?'
(a!.l[0], a?.l[0]) = (1, 2)  // refused: cannot assign to immutable expression of type 'Int?'
(a?.t.0, _) = (1, 2)  // refused: cannot assign to immutable expression of type 'Int?'
(
    a?.n,  // refused: cannot assign to immutable expression of type 'Int?'
    c?.n  // refused: cannot assign to immutable expression of type 'Int?'
) = (1, 2)
