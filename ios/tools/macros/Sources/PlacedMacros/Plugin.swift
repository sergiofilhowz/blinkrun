import Speaking

/// By itself, as what is written by a module that asks where it is isn't kept for another line.
@main struct Plugin {
    static func main() { answer { q in ("\(((q["syntax"] as? [String: Any])?["location"] as? [String: Any])?["line"] ?? 0)", nil) } }
}
