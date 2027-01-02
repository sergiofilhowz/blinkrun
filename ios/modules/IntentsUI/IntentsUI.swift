@_exported import Intents
import UIKit

// The button "Add to Siri" and the screens behind it, which are Siri's own: there's none here, so opening one says that.

@_foreign("INUIAddVoiceShortcutButtonStyle") public enum INUIAddVoiceShortcutButtonStyle: UInt, Sendable { case white, whiteOutline, black, blackOutline, automatic, automaticOutline }
@MainActor public protocol INUIAddVoiceShortcutButtonDelegate: NSObjectProtocol {
    func present(_ c: INUIAddVoiceShortcutViewController, for b: INUIAddVoiceShortcutButton)
    func present(_ c: INUIEditVoiceShortcutViewController, for b: INUIAddVoiceShortcutButton)
}
/// Its look wasn't compared with Apple's.
open class INUIAddVoiceShortcutButton: UIButton {
    public typealias Style = INUIAddVoiceShortcutButtonStyle
    public let style: INUIAddVoiceShortcutButtonStyle
    open var shortcut: INShortcut?
    open var cornerRadius: CGFloat = 9 { didSet { layer.cornerRadius = cornerRadius } }
    open weak var delegate: (any INUIAddVoiceShortcutButtonDelegate)?
    public init(style: INUIAddVoiceShortcutButtonStyle) { self.style = style; super.init(frame: .zero); begin() }
    public required init?(coder c: NSCoder) { style = .automatic; super.init(coder: c); begin() }
    open func setStyle(_ s: INUIAddVoiceShortcutButtonStyle) { unready("another style for a button that adds to Siri") }
    private func begin() {
        let paper: UIColor, ink: UIColor
        switch style {
        case .white, .whiteOutline: (paper, ink) = (.white, .black)
        case .black, .blackOutline: (paper, ink) = (.black, .white)
        default: (paper, ink) = (UIColor { $0.userInterfaceStyle == .dark ? .black : .white }, .label)
        }
        backgroundColor = paper
        setTitle("Add to Siri", for: .normal)
        setTitleColor(ink, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        layer.cornerRadius = cornerRadius
        if [.whiteOutline, .blackOutline, .automaticOutline].contains(style) { layer.borderWidth = 1; layer.borderColor = ink.cgColor }
        addAction(UIAction { [weak self] _ in MainActor.assumeIsolated { if let self, let shortcut { self.delegate?.present(INUIAddVoiceShortcutViewController(shortcut: shortcut), for: self) } } }, for: .primaryActionTriggered)
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: 140, height: 50) }
}
@MainActor public protocol INUIAddVoiceShortcutViewControllerDelegate: NSObjectProtocol {
    func addVoiceShortcutViewController(_ c: INUIAddVoiceShortcutViewController, didFinishWith s: INVoiceShortcut?, error: (any Error)?)
    func addVoiceShortcutViewControllerDidCancel(_ c: INUIAddVoiceShortcutViewController)
}
open class INUIAddVoiceShortcutViewController: UIViewController {
    open weak var delegate: (any INUIAddVoiceShortcutViewControllerDelegate)?
    public init(shortcut: INShortcut) { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the screen that adds a shortcut to Siri") }
}
@MainActor public protocol INUIEditVoiceShortcutViewControllerDelegate: NSObjectProtocol {
    func editVoiceShortcutViewController(_ c: INUIEditVoiceShortcutViewController, didUpdate s: INVoiceShortcut?, error: (any Error)?)
    func editVoiceShortcutViewController(_ c: INUIEditVoiceShortcutViewController, didDeleteVoiceShortcutWithIdentifier i: UUID)
    func editVoiceShortcutViewControllerDidCancel(_ c: INUIEditVoiceShortcutViewController)
}
open class INUIEditVoiceShortcutViewController: UIViewController {
    open weak var delegate: (any INUIEditVoiceShortcutViewControllerDelegate)?
    public init(voiceShortcut: INVoiceShortcut) { super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the screen that changes one of Siri's shortcuts") }
}
