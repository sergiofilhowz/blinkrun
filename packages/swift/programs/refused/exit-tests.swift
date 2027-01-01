// Exit tests are for a Mac: Apple's compiler refuses them for an iPhone, in these words
import Foundation
import Testing
@Test func ends() async { await #expect(processExitsWith: .failure) { fatalError("x") } } // refused
@Test func endsWell() async throws {
    let r = try await #require(processExitsWith: .success, observing: [\.standardOutputContent]) { exit(0) } // refused
    _ = r
}
@Test func other() { #expect(1 == 1) }
#if os(macOS)
@Test func onAMac() async { await #expect(processExitsWith: .failure) { fatalError("x") } }
#endif
