import Foundation
class Base: NSObject { @objc var mark: Int { 1 } }
class Over: Base { override var mark: Int { 2 } }
class Box<T>: Base { let t: T; init(_ t: T) { self.t = t }; override var mark: Int { 3 } }
class Other: NSObject { @objc var mark: Int = 9 }
for o in [Base(), Over(), Box("x"), Other(), NSObject()] as [AnyObject] { print(o.mark as Any) }
