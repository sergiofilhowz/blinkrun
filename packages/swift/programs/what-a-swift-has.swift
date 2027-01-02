// What `#if` says of the language that reads it.
func says() {
    #if $Macros && hasAttribute(attached)
    print("macros")
    #endif
    #if hasFeature(Macros) && hasFeature(TypedThrows) && hasFeature(NoncopyableGenerics)
    print("features")
    #endif
    #if $AsyncAwait && $Actors && $NonescapableTypes && $IsolatedAny
    print("more")
    #endif
    #if $Nothing || hasFeature(Embedded) || hasFeature(Nothing) || hasAttribute(nothing)
    print("nothing")
    #endif
    #if hasAttribute(available) && hasAttribute(retroactive) && hasAttribute(nonexhaustive) && hasAttribute(concurrent)
    print("attributes")
    #endif
    // Those of the library alone aren't told of.
    #if hasAttribute(_spi) && hasAttribute(_disfavoredOverload) && hasAttribute(unchecked) && hasAttribute(Sendable)
    print("attributes of its own")
    #endif
}
says()
