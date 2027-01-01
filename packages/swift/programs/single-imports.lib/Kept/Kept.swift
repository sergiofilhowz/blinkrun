import Files
import Shapes

// `Shapes` has a `Path` too. That this module hands one on says which is meant.
extension Path {
    public var depth: Int { text.split(separator: "/").count }
}
public func home() -> Path { Path("/home/me") }
