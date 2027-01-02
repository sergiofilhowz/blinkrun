@_spi(Modules) import Foundation
@_exported import CoreLocation
import SwiftUI
import UIKit

// The button that gives an app the place once, without the system's question. How it looks isn't measured yet.

@_foreign("CLLocationButtonIcon") public enum CLLocationButtonIcon: Int, Sendable { case none, arrowFilled, arrowOutline }
@_foreign("CLLocationButtonLabel") public enum CLLocationButtonLabel: Int, Sendable { case none, currentLocation, sendCurrentLocation, sendMyCurrentLocation, shareCurrentLocation, shareMyCurrentLocation }
extension CLLocationButtonLabel { var words: String? { switch self { case .none: nil; case .currentLocation: String(system: "Current Location"); case .sendCurrentLocation: String(system: "Send Current Location"); case .sendMyCurrentLocation: String(system: "Send My Current Location"); case .shareCurrentLocation: String(system: "Share Current Location"); case .shareMyCurrentLocation: String(system: "Share My Current Location") } } }
@MainActor @preconcurrency open class CLLocationButton: UIControl {
    open var icon = CLLocationButtonIcon.arrowFilled { didSet { look() } }
    open var label = CLLocationButtonLabel.currentLocation { didSet { look() } }
    open var fontSize: CGFloat = 17 { didSet { look() } }
    open var cornerRadius: CGFloat = 8 { didSet { look() } }
    private let own = UIButton(type: .system)
    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .tintColor
        tintColor = .white
        own.frame = bounds
        own.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        own.addAction(UIAction { [weak self] _ in _LocationOnce.give { self?.sendActions(for: .touchUpInside) } }, for: .touchUpInside)
        addSubview(own)
        look()
    }
    public required init?(coder: NSCoder) { unready("a button for the place out of a nib") }
    private func look() {
        var c = UIButton.Configuration.plain()
        c.image = icon == .none ? nil : UIImage(systemName: icon == .arrowFilled ? "location.fill" : "location")
        c.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: fontSize)
        c.imagePadding = 6
        c.attributedTitle = label.words.map { AttributedString($0, attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: fontSize)])) }
        c.baseForegroundColor = tintColor
        own.configuration = c
        layer.cornerRadius = cornerRadius
        invalidateIntrinsicContentSize()
    }
    open override func tintColorDidChange() { super.tintColorDidChange(); look() }
    open override var intrinsicContentSize: CGSize { own.intrinsicContentSize }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { own.sizeThatFits(s) }
}
@MainActor @preconcurrency public struct LocationButton: View {
    public struct Title: Hashable, Sendable { let own: CLLocationButtonLabel; public static let currentLocation = Self(own: .currentLocation), sendCurrentLocation = Self(own: .sendCurrentLocation), sendMyCurrentLocation = Self(own: .sendMyCurrentLocation), shareCurrentLocation = Self(own: .shareCurrentLocation), shareMyCurrentLocation = Self(own: .shareMyCurrentLocation) }
    private let title: Title?, action: () -> Void
    public init(_ title: Title? = nil, action: @escaping () -> Void) { (self.title, self.action) = (title, action) }
    public var body: some View {
        Button { _LocationOnce.give(action) } label: { Label((title ?? .currentLocation).own.words!, systemImage: "location").padding(.horizontal, 12).padding(.vertical, 7).background(.tint, in: .rect(cornerRadius: 8)) }
            .buttonStyle(.plain)
    }
}
