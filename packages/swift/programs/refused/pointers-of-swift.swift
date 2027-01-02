// What is written in Swift takes no pointer to bytes of no type.
import Foundation
func own(_ p: UnsafePointer<UInt8>) -> UInt8 { p.pointee }
final class Own: NSObject { func take(_ p: UnsafePointer<UInt8>) {} }
func a(_ p: UnsafeRawPointer) -> UInt8 { own(p) } // refused: cannot convert value of type 'UnsafeRawPointer' to expected argument type 'UnsafePointer<UInt8>'
func b(_ p: UnsafeRawPointer) { Own().take(p) } // refused: cannot convert value of type 'UnsafeRawPointer' to expected argument type 'UnsafePointer<UInt8>'
