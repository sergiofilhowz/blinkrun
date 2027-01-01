// What `?` leads to is a place by itself alone
class A { var n = 0; var l = [1]; var t = (1, 2); var o: Int? = 1 }
let a: A? = A()
var k = 0
a?.n = 1
a?.l[0] = 3
a?.o! = 5
((a!.n, k), _) = ((1, 2), 3)
(a!.t.0, a!.l[0]) = (7, 8)
(a?.n) = 1  // refused
(a?.l[0]) = 3  // refused
(a?.n, k) = (1, 2)  // refused
((a?.n), k) = (1, 2)  // refused
(a!.l[0], a?.l[0]) = (1, 2)  // refused
(a?.t.0, _) = (1, 2)  // refused
