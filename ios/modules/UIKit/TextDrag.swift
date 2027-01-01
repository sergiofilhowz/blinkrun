import CoreGraphics
@_spi(Modules) import QuartzCore

// Chosen words that a finger holds on to, away from both their ends, are taken up on a plate of their own. Measured on Apple's
// simulator (iOS 27.2).

@MainActor final class TextDrag: NSObject, UITextDragRequest {
    let dragRange: UITextRange, suggestedItems: [UIDragItem], dragSession: any UIDragSession
    var existingItems: [UIDragItem] { [] }
    var isSelected: Bool { true }
    private init(_ r: NSRange, _ all: [UIDragItem], _ d: Dragging) { (dragRange, suggestedItems, dragSession) = (Span(r), all, d); super.init() }

    /// What is chosen in a text, for a finger to carry; nothing if the app gives nothing.
    static func take(_ own: any Choosable) -> Dragging? {
        let r = own.chosen, all: UIView = own, d = Dragging(from: all), view = own as? UIView & UITextDraggable
        guard !own.isSecureTextEntry, r.length > 0, NSMaxRange(r) <= own.whole.length, Dragging.now == nil else { return nil }
        let usual = [UIDragItem(itemProvider: NSItemProvider(object: own.whole.substring(with: r) as NSString))]
        d.items = view.flatMap { v in v.textDragDelegate?.textDraggableView(v, itemsForDrag: TextDrag(r, usual, d)) } ?? usual
        guard let first = d.items.first else { return nil }
        d.words = (own, r)
        if let v = view, let seen = v.textDragDelegate?.textDraggableView(v, dragPreviewForLiftingItem: first, session: d) {
            d.picture = DragPicture(seen.view, seen.parameters)
            d.room = CGRect(origin: seen.view.convert((seen.parameters.visiblePath?.bounds ?? seen.view.bounds).origin, to: nil), size: d.picture.size)
        } else {
            let parts = own.parts(r).map { $0.intersection(all.bounds.insetBy(dx: -2, dy: -2)) }.filter { !$0.isNull }, whole = parts.reduce(CGRect.null) { $0.union($1) }
            guard !whole.isNull else { return nil }
            // Ten points over and under the lines, fourteen beside them: a line isn't quite where what is chosen in it shows.
            let isLine = own is UITextField, x = whole.minX - (isLine ? 15 : 14), y = whole.minY - 9
            let room = CGRect(x: x, y: y, width: whole.width + (isLine ? 28.333 : 28), height: whole.height + (isLine ? 18.667 : 19.667)), list = DisplayList(), traits = all.traitCollection
            let ground = Looks.plate(all)
            list.save()
            list.transform(CGAffineTransform(translationX: -room.minX, y: -room.minY))
            own.letters(r, into: list, scale: traits.displayScale)
            list.restore()
            let plate = UIBezierPath(roundedRect: CGRect(origin: .zero, size: room.size), cornerRadius: 12).cgPath
            d.room = all.convert(room, to: nil)
            // The plate comes under the words, which are where they were, and goes again once they are back.
            d.picture = DragPicture(size: room.size, shape: plate, grows: false) { l, _, off in
                if off > 0 { l.fill(.path(plate), .color(ground), opacity: min(1, off)) }
                l.append(list)
            }
        }
        d.tell = { [weak all, weak view] what in
            func over(_ o: UIDropOperation) { if let view { view.textDragDelegate?.textDraggableView(view, dragSessionDidEnd: d, with: o) } }
            switch what {
            case .begins:
                all?.resignFirstResponder()
                if let view { view.textDragDelegate?.textDraggableView(view, dragSessionWillBegin: d) }
            // Words that somebody has are done with at once, those that nobody had once they are back.
            case .given(let o):
                over(o)
                if d.words != nil { (all as? any Choosable)?.chosen = NSRange(location: 0, length: 0) }
            case .ends(.cancel): (all as? any Choosable)?.chosen = NSRange(location: 0, length: 0)
            case .ended(.cancel):
                (all as? any Choosable)?.chosen = r
                over(.cancel)
            default: break
            }
        }
        return d
    }
}
