import Foundation

// The numbers that tell the kinds of Core Graphics apart (`CFGetTypeID`). Each system that starts gives them others.

extension CGColorSpace: _CFKind { public static var typeID: CFTypeID { 270 }; public var _cfType: CFTypeID { 270 } }
extension CGColor: _CFKind { public static var typeID: CFTypeID { 271 }; public var _cfType: CFTypeID { 271 } }
extension CGPath: _CFKind { public static var typeID: CFTypeID { 272 }; public var _cfType: CFTypeID { 272 } }
extension CGContext: _CFKind { public static var typeID: CFTypeID { 273 }; public var _cfType: CFTypeID { 273 } }
extension CGImage: _CFKind { public static var typeID: CFTypeID { 274 }; public var _cfType: CFTypeID { 274 } }
extension CGDataProvider: _CFKind { public static var typeID: CFTypeID { 275 }; public var _cfType: CFTypeID { 275 } }
extension CGDataConsumer: _CFKind { public static var typeID: CFTypeID { 276 }; public var _cfType: CFTypeID { 276 } }
extension CGFunction: _CFKind { public static var typeID: CFTypeID { 277 }; public var _cfType: CFTypeID { 277 } }
extension CGGradient: _CFKind { public static var typeID: CFTypeID { 278 }; public var _cfType: CFTypeID { 278 } }
extension CGLayer: _CFKind { public static var typeID: CFTypeID { 279 }; public var _cfType: CFTypeID { 279 } }
extension CGPattern: _CFKind { public static var typeID: CFTypeID { 280 }; public var _cfType: CFTypeID { 280 } }
extension CGShading: _CFKind { public static var typeID: CFTypeID { 281 }; public var _cfType: CFTypeID { 281 } }
extension CGPDFDocument: _CFKind { public static var typeID: CFTypeID { 282 }; public var _cfType: CFTypeID { 282 } }
extension CGPDFPage: _CFKind { public static var typeID: CFTypeID { 283 }; public var _cfType: CFTypeID { 283 } }
