// `@TaskLocal` is for a variable of a file too
@TaskLocal private var level = 3
@TaskLocal var named: String?
@TaskLocal var several: [Int] = []
func levelNow() -> Int { level }
func deeper<T>(_ f: () -> T) -> T { $level.withValue(level + 1, operation: f) }
func taskLocalsOfFiles() async {
    print(levelNow(), deeper { levelNow() }, deeper { deeper { levelNow() } }, named as Any)
    await $named.withValue("x") { print(named!, several) }
    await $several.withValue([1, 2]) { await Task { print(several, named as Any) }.value }
    print($several, level)
}
await taskLocalsOfFiles()
