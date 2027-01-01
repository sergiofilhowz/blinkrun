// What `Mirror` and `dump` show of Foundation's types: what Apple's say of themselves, without what they only have inside.

private func mirror<T>(_ of: T, _ all: [(String, Any?)], _ style: Mirror.DisplayStyle? = .struct) -> Mirror {
    let children = all.compactMap { name, value in value.map { (label: String?.some(name), value: $0) } }
    return Mirror(of, children: children, displayStyle: style)
}
/// One that is shown where it is nil, too
private func kept<T>(_ x: T?) -> Any? { .some(x as Any) }

extension IndexPath: CustomReflectable { public var customMirror: Mirror { Mirror(self, unlabeledChildren: self, displayStyle: .collection) } }
extension IndexSet: CustomReflectable { public var customMirror: Mirror { mirror(self, [("ranges", runs)]) } }
extension Measurement: CustomReflectable { public var customMirror: Mirror { mirror(self, [("value", value), ("unit", unit.symbol)]) } }
extension Date: CustomReflectable { public var customMirror: Mirror { mirror(self, [("timeIntervalSinceReferenceDate", timeIntervalSinceReferenceDate)]) } }
extension DateInterval: CustomReflectable { public var customMirror: Mirror { mirror(self, [("start", start), ("end", end), ("duration", duration)]) } }
extension UUID: CustomReflectable { public var customMirror: Mirror { mirror(self, []) } }
extension NSRange: CustomReflectable { public var customMirror: Mirror { mirror(self, [("location", location), ("length", length)], nil) } }
extension Data: CustomReflectable {
    public var customMirror: Mirror {
        withUnsafeBytes { mirror(self, [("count", count), ("pointer", $0.baseAddress), ("bytes", Array(self))]) }
    }
}
extension Notification: CustomReflectable {
    public var customMirror: Mirror { mirror(self, [("name", name.rawValue), ("object", object), ("userInfo", userInfo)], .class) }
}
extension URLComponents: CustomReflectable {
    public var customMirror: Mirror {
        mirror(self, [("scheme", scheme), ("user", user), ("password", password), ("host", host), ("port", port), ("path", path), ("queryItems", queryItems), ("fragment", fragment)])
    }
}
extension URLRequest: CustomReflectable {
    public var customMirror: Mirror {
        mirror(self, [
            ("url", kept(url)), ("cachePolicy", cachePolicy.rawValue), ("timeoutInterval", timeoutInterval), ("mainDocumentURL", kept(mainDocumentURL)),
            ("networkServiceType", networkServiceType), ("allowsCellularAccess", allowsCellularAccess), ("httpMethod", kept(httpMethod)),
            ("allHTTPHeaderFields", kept(allHTTPHeaderFields)), ("httpBody", kept(httpBody)), ("httpBodyStream", kept(httpBodyStream)),
            ("httpShouldHandleCookies", httpShouldHandleCookies),
        ])
    }
}
extension DateComponents: CustomReflectable {
    public var customMirror: Mirror {
        mirror(self, [
            ("calendar", calendar?.description), ("timeZone", timeZone?.description), ("era", era), ("year", year), ("month", month), ("day", day), ("hour", hour),
            ("minute", minute), ("second", second), ("nanosecond", nanosecond), ("weekday", weekday), ("weekdayOrdinal", weekdayOrdinal), ("quarter", quarter),
            ("weekOfMonth", weekOfMonth), ("weekOfYear", weekOfYear), ("dayOfYear", dayOfYear), ("yearForWeekOfYear", yearForWeekOfYear),
            ("isLeapMonth", isLeapMonth), ("isRepeatedDay", isRepeatedDay),
        ])
    }
}
extension Locale: CustomReflectable {
    public var customMirror: Mirror { mirror(self, [("identifier", identifier), ("locale", String(description.dropFirst(identifier.count + 2).dropLast()))]) }
}
extension TimeZone: CustomReflectable {
    public var customMirror: Mirror {
        mirror(self, [("identifier", identifier), ("abbreviation", kept(abbreviation())), ("secondsFromGMT", secondsFromGMT()), ("isDaylightSavingTime", isDaylightSavingTime())])
    }
}
extension Calendar: CustomReflectable {
    public var customMirror: Mirror {
        mirror(self, [("identifier", identifier), ("locale", kept(locale)), ("timeZone", timeZone), ("firstWeekday", firstWeekday), ("minimumDaysInFirstWeek", minimumDaysInFirstWeek)])
    }
}

extension NSArray: CustomReflectable { public var customMirror: Mirror { Mirror(reflecting: map { $0 as AnyObject }) } }
extension NSSet: CustomReflectable { public var customMirror: Mirror { Mirror(reflecting: Set(map { $0 as AnyObject as! NSObject })) } }
extension NSDictionary: CustomReflectable {
    public var customMirror: Mirror {
        var all: [NSObject: AnyObject] = [:]
        for (key, value) in self { all[key as AnyObject as! NSObject] = value as AnyObject }
        return Mirror(reflecting: all)
    }
}
