@_exported import os

/// The log of an app isn't kept, so there is nothing to read back.
public final class OSLogStore: @unchecked Sendable {
    public enum Scope: Int, Sendable { case system, currentProcessIdentifier }
    public init(scope: Scope) throws { unready("OSLogStore") }
}
