struct Page { var id: String }
protocol Book: AnyObject { func page(_ s: String) async throws -> Page? }
final class Novel: Book {
    var page: Page? = Page(id: "a")
    func page(_ s: String) async throws -> Page? { page }
}
func known<T>(_ e: @autoclosure () throws -> T?, _ m: @autoclosure () -> String = "") throws -> T { try e()! }
func t() throws { let s = Novel(); var m = try known(s.page); m.id = "b"; s.page = m; print(s.page!.id) }
func u() async throws { let s = Novel(); var m = try known(s.page); m.id = "c"; s.page = m; print(s.page!.id) }
try t()
try await u()
