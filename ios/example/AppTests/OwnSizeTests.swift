import NaturalLanguage
import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// How large a view makes itself, and which language a text is in.
@MainActor final class OwnSizeTests: XCTestCase {
    func testAViewFitsWhatIsTiedToItsEdges() {
        let card = UIView(), label = UILabel(), dot = UIView()
        label.text = "Two words"
        label.numberOfLines = 0
        for v in [label, dot] { v.translatesAutoresizingMaskIntoConstraints = false; card.addSubview(v) }
        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10), dot.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            dot.widthAnchor.constraint(equalToConstant: 20), dot.heightAnchor.constraint(equalToConstant: 30),
            label.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 8), label.topAnchor.constraint(equalTo: card.topAnchor),
            card.trailingAnchor.constraint(equalTo: label.trailingAnchor, constant: 16), card.bottomAnchor.constraint(equalTo: dot.bottomAnchor, constant: 6),
        ])
        let size = card.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        XCTAssertEqual(size.width, 10 + 20 + 8 + label.intrinsicContentSize.width + 16, accuracy: 1)
        XCTAssertEqual(size.height, 12 + 30 + 6, accuracy: 0.5)
        XCTAssertEqual(card.bounds, .zero)
    }

    /// Without rules a view that knows its size keeps it, whatever width it has to have; a label of many lines breaks them there.
    func testWithoutRulesAViewKeepsItsOwnSize() {
        func fit(_ v: UIView) -> CGSize { v.systemLayoutSizeFitting(CGSize(width: 60, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel) }
        let label = UILabel(), button = UIButton(type: .system), line = UILabel().font.lineHeight
        (label.text, label.numberOfLines) = ("Accessibility", 0)
        button.setTitle("Accessibility", for: .normal)
        XCTAssertEqual(fit(label).height, 2 * line, accuracy: 1)
        XCTAssertLessThanOrEqual(fit(label).width, 60)
        XCTAssertEqual(fit(button).width, button.intrinsicContentSize.width, accuracy: 0.5)
        XCTAssertGreaterThan(fit(button).width, 60)
    }

    func testTheLanguageOfASentence() {
        for (said, l) in [("The tests are green and there is nothing left to do here.", NLLanguage.english), ("Os testes passaram e não há mais nada para fazer aqui.", .portuguese), ("Las pruebas están bien y ya no hay nada más que hacer.", .spanish),
                          ("Les tests sont verts et il n'y a plus rien à faire ici.", .french), ("Die Tests sind grün und es gibt hier nichts mehr zu tun.", .german), ("I test sono a posto e non c'è più niente da fare.", .italian),
                          ("テストは全部通りました。", .japanese), ("测试都通过了,没有别的事了。", .simplifiedChinese), ("테스트가 모두 통과했습니다.", .korean)] {
            let r = NLLanguageRecognizer()
            r.processString(said)
            let best = r.languageHypotheses(withMaximum: 1).first
            XCTAssertEqual(best?.key, l, said)
            XCTAssertGreaterThan(best?.value ?? 0, 0.6, said)
        }
        XCTAssertNil(NLLanguageRecognizer.dominantLanguage(for: "12 34"))
    }
    /// By Apple's answer (ios-stage-1-hosts): what it shows and the margins around that, save for the size that it prefers.
    func testAControllerIsAsLargeAsItsViewsAndTheMargins() {
        @MainActor final class Seen { var at = CGRect.zero }
        let seen = Seen()
        func views() -> some View { Color.red.frame(width: 100, height: 50).background(GeometryReader { g in Color.clear.onChange(of: g.frame(in: .global), initial: true) { _, r in seen.at = r } }) }
        func put(_ w: UIWindow, _ c: UIViewController) { w.rootViewController = c; w.isHidden = false; c.view.layoutIfNeeded() }
        let most = CGSize(width: 390, height: 100_000), w = UIWindow.ofThePhone(), c = UIHostingController(rootView: views())
        defer { w.isHidden = true }
        XCTAssertEqual(c.view.frame, .zero)
        XCTAssertEqual(c.sizeThatFits(in: most), CGSize(width: 100, height: 50))
        c.sizingOptions = .preferredContentSize
        put(w, c)
        let i = c.view.safeAreaInsets
        XCTAssertGreaterThan(i.top, 0)
        XCTAssertEqual(c.sizeThatFits(in: most), CGSize(width: 100, height: 50 + i.top + i.bottom))
        XCTAssertEqual(c.view.intrinsicContentSize.height, 50 + i.top + i.bottom)
        XCTAssertEqual(c.preferredContentSize, CGSize(width: 100, height: 50))
        c.additionalSafeAreaInsets = UIEdgeInsets(top: 7, left: 11, bottom: 13, right: 17)
        c.view.layoutIfNeeded()
        XCTAssertEqual(c.sizeThatFits(in: most), CGSize(width: 128, height: 70 + i.top + i.bottom))
        let d = UIHostingController(rootView: views())
        d.safeAreaRegions = .keyboard
        put(w, d)
        XCTAssertEqual(d.sizeThatFits(in: most), CGSize(width: 100, height: 50))
        // Where there is less than the margins take, it stands around where they end.
        let e = UIHostingController(rootView: views())
        w.frame.size.height = 20
        put(w, e)
        XCTAssertEqual(seen.at.midY, e.view.safeAreaInsets.top, accuracy: 0.01)
    }
}
