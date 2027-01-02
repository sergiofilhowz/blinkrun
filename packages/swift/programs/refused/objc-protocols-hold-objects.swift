import Foundation

@objc protocol Told { func tell() }

struct Value: Told { // refused: non-class type 'Value' cannot conform to class protocol 'Told'
    func tell() {}
}

enum Case: Told { // refused: non-class type 'Case' cannot conform to class protocol 'Told'
    case one
    func tell() {}
}

final class Fine: Told { func tell() {} }

func change(_ told: Told) { told.tell() }

struct Plain: AnyObject {} // refused: only protocols can inherit from 'AnyObject'
