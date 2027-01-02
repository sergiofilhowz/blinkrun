import UIKit

// What the environment says, in UIKit's own words

extension UIUserInterfaceStyle { public init(_ s: ColorScheme?) { self = switch s { case .light: .light; case .dark: .dark; default: .unspecified } } }
extension UIAccessibilityContrast { public init(_ c: ColorSchemeContrast?) { self = switch c { case .standard: .normal; case .increased: .high; default: .unspecified } } }
extension UIUserInterfaceSizeClass { public init(_ c: UserInterfaceSizeClass?) { self = switch c { case .compact: .compact; case .regular: .regular; default: .unspecified } } }
extension UILegibilityWeight { public init(_ w: LegibilityWeight?) { self = switch w { case .regular: .regular; case .bold: .bold; default: .unspecified } } }
extension UITraitEnvironmentLayoutDirection { public init(_ d: LayoutDirection) { self = d == .rightToLeft ? .rightToLeft : .leftToRight } }
extension LayoutDirection { public init?(_ d: UITraitEnvironmentLayoutDirection) { switch d { case .leftToRight: self = .leftToRight; case .rightToLeft: self = .rightToLeft; default: return nil } } }
extension NSDirectionalEdgeInsets { public init(_ e: EdgeInsets) { self.init(top: e.top, leading: e.leading, bottom: e.bottom, trailing: e.trailing) } }
