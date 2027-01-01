import PassKit
import SwiftUI
import XCTest

/// Apple Pay and Wallet as a simulator has them: it can pay, and keeps no passes.
@MainActor final class PassTests: XCTestCase {
    private func request() -> PKPaymentRequest {
        let r = PKPaymentRequest()
        (r.merchantIdentifier, r.countryCode, r.currencyCode) = ("merchant.shop", "US", "USD")
        (r.supportedNetworks, r.merchantCapabilities) = ([.visa, .masterCard], .threeDSecure)
        r.paymentSummaryItems = [PKPaymentSummaryItem(label: "Tea", amount: NSDecimalNumber(string: "2.50")), PKPaymentSummaryItem(label: "Shop", amount: NSDecimalNumber(string: "2.50"), type: .pending)]
        return r
    }
    func testItCanPay() {
        XCTAssertTrue(PKPaymentAuthorizationController.canMakePayments())
        let r = request()
        XCTAssertEqual(r.paymentSummaryItems.map(\.label), ["Tea", "Shop"])
        XCTAssertEqual(r.paymentSummaryItems[1].type, .pending)
        XCTAssertEqual(r.supportedNetworks, [.visa, .masterCard])
    }
    func testAPassThatIsNone() {
        XCTAssertThrowsError(try PKPass(data: Data([1, 2, 3]))) { XCTAssertEqual(($0 as? PKPassKitError)?.code, .invalidDataError) }
        XCTAssertTrue(PKPassLibrary.isPassLibraryAvailable())
        XCTAssertEqual(PKPassLibrary().passes().count, 0)
    }
    func testAButtonIsPressed() throws {
        var pressed = 0
        let window = UIWindow.ofThePhone()
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(rootView: PayWithApplePayButton(.buy) { pressed += 1 }.payWithApplePayButtonStyle(.black).frame(width: 240, height: 44))
        window.makeKeyAndVisible(); window.layoutIfNeeded()
        func find(_ v: UIView) -> PKPaymentButton? { v as? PKPaymentButton ?? v.subviews.lazy.compactMap(find).first }
        let b = try XCTUnwrap(find(window))
        XCTAssertEqual(b.bounds.size, CGSize(width: 240, height: 44))
        b.sendActions(for: .touchUpInside)
        XCTAssertEqual(pressed, 1)
    }
    /// What a push takes along moves by the same spring, and who is there then can still ask for the one that took it along. Measured at Apple's.
    func testWhatAPushTakesAlong() async {
        final class One: UIViewController {
            let mark = UIView(frame: CGRect(x: 0, y: 100, width: 10, height: 10))
            var said: [String] = []
            override func viewDidLoad() { super.viewDidLoad(); view.addSubview(mark) }
            override func viewWillAppear(_ a: Bool) {
                super.viewWillAppear(a)
                transitionCoordinator?.animate { [self] in mark.frame.origin.y = 200; said.append("along \($0.isInterruptible)") } completion: { [self] in said.append("over \($0.isInterruptible) \($0.percentComplete)") }
            }
            override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); said.append("there \(transitionCoordinator.map { "\($0.isInterruptible)" } ?? "nil")") }
        }
        let n = UINavigationController(rootViewController: UIViewController()), b = One(), w = UIWindow.ofThePhone()
        w.rootViewController = n
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        n.pushViewController(b, animated: true)
        try? await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual((b.mark.layer.animation(forKey: "position") as? CASpringAnimation)?.duration ?? 0, 0.45, accuracy: 0.001)
        try? await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(b.said, ["along false", "there true", "over true 0.0"])
        XCTAssertNil(n.transitionCoordinator)
        w.isHidden = true
    }
}
