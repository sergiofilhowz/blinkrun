@_spi(Modules) import QuartzCore
@_spi(Modules) import Symbols

// Moves of symbols on a picture's view and on a bar's button: SymbolMoves.swift says what is seen of them.

public struct UISymbolEffectCompletionContext { public private(set) weak var sender: AnyObject?; public let effect: any SymbolEffect, isFinished: Bool }
public typealias UISymbolEffectCompletion = @MainActor (UISymbolEffectCompletionContext) -> Void

/// Who asked is told when it is over: of one that goes on for ever, when that is ended.
@MainActor private func telling(_ sender: UIImageView, _ then: UISymbolEffectCompletion?, _ e: any SymbolEffect) -> ((Bool) -> Void)? {
    then.map { then in { [weak sender] v in MainActor.assumeIsolated { then(UISymbolEffectCompletionContext(sender: sender, effect: e, isFinished: v)) } } }
}
extension UIImageView {
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        let m = moving ?? SymbolMoving()
        moving = m
        m.name = image?.symbolName
        m.begin(e.configuration, options, still: !animated || !UIView.areAnimationsEnabled, then: telling(self, completion, e))
        setNeedsDisplay()
    }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        let told = telling(self, completion, e)
        if let moving { moving.end(e.configuration, still: !animated || !UIView.areAnimationsEnabled, then: told) } else if let told { Frame.after(0) { told(false) } }
        setNeedsDisplay()
    }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) {
        moving?.end(nil, still: !animated || !UIView.areAnimationsEnabled)
        setNeedsDisplay()
    }
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default, completion: UISymbolEffectCompletion? = nil) {
        let was = image, told = telling(self, completion, t)
        image = i
        guard let was, was != i, let a = was.symbolName, let b = i.symbolName, UIView.areAnimationsEnabled else { if let told { Frame.after(0) { told(true) } }; return }
        let way = SymbolSwap(t.configuration, options, from: a, to: b)
        swap = (was, way)
        if let told { Frame.after(way.length) { told(true) } }
    }
}
extension UIBarButtonItem {
    public func addSymbolEffect<E: SymbolEffect>(_ e: E, options: SymbolEffectOptions = .default, animated: Bool = true) {
        let m = moving ?? SymbolMoving()
        moving = m
        m.name = image?.symbolName
        m.begin(e.configuration, options, still: !animated || !UIView.areAnimationsEnabled)
        changed()
    }
    public func removeSymbolEffect<E: SymbolEffect>(ofType e: E, options: SymbolEffectOptions = .default, animated: Bool = true) { moving?.end(e.configuration, still: !animated); changed() }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) { moving?.end(nil, still: !animated); changed() }
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ i: UIImage, contentTransition t: T, options: SymbolEffectOptions = .default) { image = i }
}
