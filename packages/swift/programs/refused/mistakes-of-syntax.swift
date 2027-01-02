// What can't be read is told with the rest of the file: each mistake by itself, and what follows is read.

struct A {
    let list = [1, 2 // refused: expected ']' in container literal expression
    let x: Int = "no" // refused: cannot convert value of type 'String' to specified type 'Int'
    func f() -> Int {
        let y = ) // refused: expected initial value after '='
        return "text" // refused: cannot convert return expression of type 'String' to return type 'Int'
    }
    var g: Int { 1 } var h: Int { 2 } // refused: consecutive declarations on a line must be separated by ';'
}

func call() {
    print(1 2) // refused: expected ',' separator
    var a = 1 a = 2 // refused: consecutive statements on a line must be separated by ';'
    let b: Int = "b" // refused: cannot convert value of type 'String' to specified type 'Int'
}

func (x: Int) {} // refused: expected identifier in function declaration

enum E {
    case one,
    two
    struct 1 {} // refused: struct name can only start with a letter or underscore, not a number
    case three
}

func switches(_ e: E) -> Int {
    switch e {
    case .one: return 1
    case .two return 2 // refused: expected ':' after 'case'
    case .three: return "3" // refused: cannot convert return expression of type 'String' to return type 'Int'
    }
}

let last: Int = "last" // refused: cannot convert value of type 'String' to specified type 'Int'
} // refused: extraneous '}' at top level
