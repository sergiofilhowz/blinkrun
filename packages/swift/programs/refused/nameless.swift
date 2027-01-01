// What has no name is of the type that is written, in a file as well
struct Kind { static let a = Kind() }
let _: Kind = .a
let (_, z): (Kind, Kind?) = (.a, .a)
let _: Optional = 3
let _: Kind = 3 // refused: cannot convert value of type 'Int' to specified type 'Kind'
struct Holder { let _: Kind = .a; static let _: Kind = .a }
