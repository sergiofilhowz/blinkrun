import SwiftUI
import UserNotifications

/// Notifications that come while the app is open, and what it is told when one is touched
@MainActor private final class Told: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let one = Told()
    @Published var words = "nothing"
    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list] }
    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        let words = "\(r.notification.request.identifier) \(r.actionIdentifier == UNNotificationDefaultActionIdentifier ? "opened" : r.actionIdentifier)"
        await MainActor.run { self.words = words }
    }
}
struct NotedView: View {
    @ObservedObject private var told = Told.one
    @State private var may = false
    var body: some View {
        VStack(spacing: 20) {
            Text("Told \(told.words)").accessibilityIdentifier("told")
            Button("Ask") { Task { may = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) == true } }
            Button("Note") {
                let c = UNMutableNotificationContent()
                (c.title, c.body) = ("A title", "What it says, in some more words")
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "first", content: c, trigger: nil))
            }
            .disabled(!may)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .onAppear { UNUserNotificationCenter.current().delegate = Told.one }
    }
}
