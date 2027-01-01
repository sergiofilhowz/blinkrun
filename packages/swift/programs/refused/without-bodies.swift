// Who has to say what it does and who may not
protocol Asks {
    func asked()
    func told() {} // refused: protocol methods must not have bodies
}
func nothing() // refused: expected '{' in body of function declaration
struct Made {
    @Writes func made() -> Int // refused: unknown attribute 'Writes'
    func forgotten() -> Int // refused: expected '{' in body of function declaration
}
