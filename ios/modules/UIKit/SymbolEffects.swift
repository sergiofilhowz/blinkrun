@_spi(Modules) import Symbols

// Moves of symbols on a picture's view. What is seen of one is where it comes to rest: larger, smaller or gone for as long as it is on.

public struct UISymbolEffectCompletionContext { public let sender: Any?, effect: (any SymbolEffect)?, contentTransition: (any ContentTransitionSymbolEffect & SymbolEffect)?, isFinished: Bool }
public typealias UISymbolEffectCompletion = @MainActor (UISymbolEffectCompletionContext) -> Void

@_spi(Modules) extension SymbolEffectConfiguration {
    /// Where a symbol is drawn while these are on: nil for nowhere.
    public static func rest(_ all: [SymbolEffectConfiguration], _ r: CGRect) -> CGRect? {
        var r = r
        for c in all {
            switch c.rest {
            case .gone: return nil
            case .larger: r = r.insetBy(dx: -r.width * 0.125, dy: -r.height * 0.125)
            case .smaller: r = r.insetBy(dx: r.width * 0.25, dy: r.height * 0.25)
            case .none: break
            }
        }
        return r
    }
}

extension UIImageView {
    private func done(_ then: UISymbolEffectCompletion?, _ e: (any SymbolEffect)?, _ t: (any ContentTransitionSymbolEffect & SymbolEffect)? = nil) {
        guard let then else { return }
        Frame.after(0) { [weak self] in then(UISymbolEffectCompletionContext(sender: self, effect: e, contentTransition: t, isFinished: true)) }
    }
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        // Coming back is the end of having gone.
        if e is AppearSymbolEffect { effects.removeAll { $0.rest == .gone } }
        effects.removeAll { $0.name == e.configuration.name }
        effects.append(e.configuration)
        done(completion, e)
    }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        effects.removeAll { $0.name == e.configuration.name }
        done(completion, e)
    }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { effects = []; done(completion, nil) }
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default, completion: UISymbolEffectCompletion? = nil) { image = i; done(completion, nil, t) }
}
extension UIBarButtonItem {
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true) { if e.configuration.rest != .none { unready("a bar's button whose symbol is \(e.configuration.name), UIBarButtonItem.addSymbolEffect") as Void } }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true) {}
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) {}
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default) { image = i }
}
