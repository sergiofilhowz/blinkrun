@_spi(Modules) import Observation

// What a view or a controller reads of an `@Observable` model while it is laid out, drawn or configured is heard of at its next
// change, and that is done again. And the turn in which views bring what they show up to what there is, before they are laid out.

extension UIView {
    /// The ways in which a view looks at a model, each by itself
    enum Look: Int { case layout, drawing, properties, rules, configuration, blank }
    /// What `f` reads is listened to, in the place of what it read the last time.
    final func hears(_ k: Look, _ again: @escaping @MainActor (UIView) -> Void, _ f: () -> Void) {
        var h = looks_?[k.rawValue]
        Hearing.track(&h, f) { [weak self] in
            if Thread.isMainThread { MainActor.assumeIsolated { self.map(again) } } else { DispatchQueue.main.async { MainActor.assumeIsolated { self.map(again) } } }
        }
        if h != nil || looks_ != nil { var all = looks_ ?? [:]; all[k.rawValue] = h; looks_ = all.isEmpty ? nil : all }
    }
}
