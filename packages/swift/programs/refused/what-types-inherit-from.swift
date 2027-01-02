// What stands after a type's name has to be a protocol, or for a class another class.
protocol Styled {}
class Shape {}
struct Point {}
final class Round: Shape, Styled {}
final class Dot: Point {} // refused: inheritance from non-protocol, non-class type 'Point'
struct Corner: Point {} // refused: inheritance from non-protocol type 'Point'
struct Line: Shape {} // refused: non-class type 'Line' cannot inherit from class 'Shape'
// A name inside of the type itself is found before the protocol that is called the same.
struct Day {
    struct Styled {}
    struct Written: Styled {} // refused: inheritance from non-protocol type 'Day.Styled'
}
struct Hour {
    struct Written: Styled {}
}
