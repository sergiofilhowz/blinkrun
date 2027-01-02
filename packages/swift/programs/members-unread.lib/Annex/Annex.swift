import Foundation
import Shelf

// What another module adds
extension Crate { public var added: String { "added \(wide)" } }
extension Crate: Greets { public var name: String { "crate" } }
public struct Secret: Stacks { public init() {}; public func height() -> Int { 99 } }
public func secret() -> Any { Secret() }
