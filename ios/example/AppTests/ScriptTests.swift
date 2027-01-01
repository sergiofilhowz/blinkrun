import JavaScriptCore
import Testing

/// Scripts beside the app: a library that is loaded once, asked from the main actor and from elsewhere.
struct ScriptTests {
    static let library = """
    var counter = (function () {
      var calls = 0;
      return { count: function (text, word) { calls++; return text.split(word).length - 1 }, calls: () => calls };
    })();
    """

    @Test func aLibraryAnswers() throws {
        let context = try #require(JSContext())
        context.evaluateScript(Self.library)
        let counter = try #require(context.objectForKeyedSubscript("counter"))
        #expect(counter.invokeMethod("count", withArguments: ["a b a", "a"]).toInt32() == 2)
        #expect(counter.objectForKeyedSubscript("calls").call(withArguments: []).toInt32() == 1)
        #expect(context.exception == nil)
    }

    @Test func aMistakeIsHeardOf() throws {
        let context = try #require(JSContext())
        var heard: [String] = []
        context.exceptionHandler = { _, error in heard.append("\(error!) at \(error!.objectForKeyedSubscript("line")!)") }
        context.evaluateScript("var a;\na.b")
        #expect(heard == ["TypeError: undefined is not an object (evaluating 'a.b') at 2"])
    }

    @Test @MainActor func aPromiseComesBack() async throws {
        let context = try #require(JSContext())
        let answer: String = await withCheckedContinuation { done in
            let give: @convention(block) (String) -> Void = { done.resume(returning: $0) }
            context.setObject(give, forKeyedSubscript: "give" as NSString)
            context.evaluateScript("(async () => give(await Promise.resolve('there')))()")
        }
        #expect(answer == "there")
    }

    @Test func contextsOnManyThreadsDontMeet() async {
        await withTaskGroup(of: Int32.self) { group in
            for n in 1...8 {
                group.addTask {
                    let context = JSContext()!
                    context.evaluateScript("var sum = 0; for (var i = 0; i < 20000; i++) sum += i % \(n + 1)")
                    return context.objectForKeyedSubscript("sum")!.toInt32()
                }
            }
            var all: [Int32] = []
            for await one in group { all.append(one) }
            #expect(all.sorted() == [10000, 19999, 30000, 40000, 49996, 59997, 70000, 79993])
        }
    }
}
