public class Middle: Base {
    func begins() { print("middle begins") }
    var name: String { "middle" }
    public func own() { begins(); print(name) }
}
public final class Below: Middle {
    override func begins() { print("below begins") }
    override var name: String { "below" }
}
