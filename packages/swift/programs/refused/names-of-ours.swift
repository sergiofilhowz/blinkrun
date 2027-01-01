import UIKit

// What our libraries have for each other isn't there for a program, which may have such a name itself
struct Status { var word = "mine" }
let mine = Status(word: "a")
let hour = UIKit.Status() // refused
