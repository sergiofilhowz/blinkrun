// A property wrapper isn't for a variable of a file
@propertyWrapper struct W { var wrappedValue: Int }
@W var top = 2 // refused
top += 1
print(top)
