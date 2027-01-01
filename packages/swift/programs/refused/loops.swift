// What `for` can go through
struct Cart { var items = [1] }
func loops(_ cart: Cart, _ maybe: [Int]?) {
    for one in 3 { print(one) } // refused: for-in loop requires 'Int' to conform to 'Sequence'
    for one in cart { print(one) } // refused: for-in loop requires 'Cart' to conform to 'Sequence'
    for one in maybe { print(one) } // refused: for-in loop requires '[Int]?' to conform to 'Sequence'; did you mean to unwrap optional?
    for one in cart.items { print(one) }
    for one in maybe ?? [] { print(one) }
}
