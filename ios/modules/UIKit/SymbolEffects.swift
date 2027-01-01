@_spi(Modules) import QuartzCore
@_spi(Modules) import Symbols

// Moves of symbols on a picture's view and on a bar's button: SymbolMoves.swift says what is seen of them.

public struct UISymbolEffectCompletionContext { public let sender: Any?, effect: (any SymbolEffect)?, contentTransition: (any ContentTransitionSymbolEffect & SymbolEffect)?, isFinished: Bool }
public typealias UISymbolEffectCompletion = @MainActor (UISymbolEffectCompletionContext) -> Void

extension SymbolMoving {
    /// Who asked is told when it is over: never of one that goes on for ever, until that is ended.
    static func done(_ sender: AnyObject, after s: Double, _ then: UISymbolEffectCompletion?, _ e: (any SymbolEffect)?, _ t: (any ContentTransitionSymbolEffect & SymbolEffect)? = nil) {
        guard let then, s < .infinity else { return }
        Frame.after(s) { [weak sender] in then(UISymbolEffectCompletionContext(sender: sender, effect: e, contentTransition: t, isFinished: true)) }
    }
}
extension UIImageView {
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        let m = moving ?? SymbolMoving()
        moving = m
        SymbolMoving.done(self, after: m.begin(e.configuration, options, held: true, still: !animated || !UIView.areAnimationsEnabled), completion, e)
        setNeedsDisplay()
    }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        SymbolMoving.done(self, after: moving?.end(e.configuration, still: !animated || !UIView.areAnimationsEnabled) ?? 0, completion, e)
        setNeedsDisplay()
    }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        SymbolMoving.done(self, after: moving?.end(nil, still: !animated || !UIView.areAnimationsEnabled) ?? 0, completion, nil)
        setNeedsDisplay()
    }
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default, completion: UISymbolEffectCompletion? = nil) {
        let was = image
        image = i
        guard let was, was != i, was.isSymbolImage, i.isSymbolImage, UIView.areAnimationsEnabled else { return SymbolMoving.done(self, after: 0, completion, nil, t) }
        let way = SymbolSwap(t.configuration, options)
        swap = (was, way)
        SymbolMoving.done(self, after: way.length, completion, nil, t)
    }
}
extension UIBarButtonItem {
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true) {
        let m = moving ?? SymbolMoving()
        moving = m
        m.begin(e.configuration, options, held: true, still: !animated || !UIView.areAnimationsEnabled)
        changed()
    }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true) { moving?.end(e.configuration, still: !animated); changed() }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) { moving?.end(nil, still: !animated); changed() }
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default) { image = i }
}
