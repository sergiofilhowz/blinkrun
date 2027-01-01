@resultBuilder struct Make { static func buildBlock<T>(_ t: T) -> T { t } }
struct Cap<L> { @Make let content: L }
print(Cap { 1 }.content)
