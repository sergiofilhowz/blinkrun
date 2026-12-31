import Foundation
@testable import Gallery
import SwiftUI
@_spi(Modules) import UIKit

// The gallery's screens as pictures: `Gallery FOLDER [dark] [NAME ...]` writes FOLDER/NAME.png for each, and says how long it took.

@MainActor func shoot() throws {
    let words = Array(CommandLine.arguments.dropFirst()), dark = words.contains("dark"), wanted = words.dropFirst().filter { $0 != "dark" }
    guard let folder = words.first else { print("which folder?"); exit(2) }
    UIScreen.main.style = dark ? .dark : .light
    // As the pictures from Apple's simulator have it.
    Status.now.hour = "09:41"
    Status.now.charging = true

    for (name, _) in Screens.all where wanted.isEmpty || wanted.contains(name) {
        let began = Date(), window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = .systemBackground
        window.rootViewController = UIHostingController(rootView: Gallery(name: name))
        window.isHidden = false
        window.layoutIfNeeded()
        // What a screen does as it appears is done by then.
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        let laid = Date(), picture = window.screen.picture(), done = Date()
        try picture.pngData()!.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + (dark ? "-dark" : "") + ".png"))
        print(name, "laid out in \(Int(laid.timeIntervalSince(began) * 1000 - 50)) ms, painted in \(Int(done.timeIntervalSince(laid) * 1000)) ms")
        window.isHidden = true
    }
}
try MainActor.assumeIsolated { try shoot() }
exit(0)
