# What is guessed here

What SwiftData does as we think that Apple's does, until Apple's simulator has said so. A line that was measured is struck out, with what
came of it. The questions are `ios-store-swiftdata` (its first 14 cases) and `ios-store-swiftdata-more`; the case is in brackets.

- Autosave comes at the next idle turn of the main queue, and only the main context does it by itself [autosave]
- `rollback()` takes back what was inserted, changed and deleted, and a model that was inserted has no context after it [insert]
- `willSave` and `didSave`: their names, and that the lists of identifiers are under "inserted", "updated" and "deleted" [autosave]
- `@Attribute(.unique)` and `#Unique`: at `save()` the newer one wins with all that it has, also with its `nil`s; which of the two objects
  goes on living; of two new ones the later wins [unique]
- `delete` marks what goes along with it at once, and not at `save()` [deleting]
- A deleted model still answers after `save()` with what it had; `isDeleted` is false again then [deleted, deleting]
- `#Predicate`: what the store refuses (computed and `@Transient` variables, parts of a `Codable` value, `rawValue`), and that it throws
  `SwiftDataError.unsupportedPredicate`, where Apple may end the app; that values of an enum can be compared [badpredicate, badpath]
- A model whose context is gone, or whose row is, ends the app when it is asked for something, with Apple's words [lazy]
- Who watches a variable is told too when it is set to what it was [observe]
- What another context saves comes to the main context by itself, and to no other [contexts]
- When both have changed the same variable, the one that saves last wins; changes of different variables are joined [contexts]
- `willSet` and `didSet` of what a model keeps are called, as the code says; Apple may ignore them [watchers]
- `PersistentIdentifier`: that it is another one after the first `save()`, its JSON, its text [identifiers, insert]
- A fetch without an order gives models in the order in which they were saved; a relationship to many keeps the order in which its models
  were put in until it is read anew [fetch, relations]
- Without a comparator a text is sorted as `.localizedStandard` [fetch]
- The texts and codes of errors; that `save()` and a container throw errors of Core Data where `SwiftDataError` has none [errors]
- `Schema` and its parts: the classes of attributes, options, defaults, descriptions [schema]
- `ModelConfiguration`: the file `default.store` in Application Support, and what it says of itself [files]
- An actor with `@ModelActor` runs on the main thread when it was made there, and else on a queue of its own [actor]
- History: what a transaction lists, and that `deleteHistory` takes exactly those that fit [history]
- A migration plan runs the stages from the version that the file is of; a file of no version of the plan is taken as it is [migrate]

Not there, and said so by the compiler or at run time: `Predicate` as `Codable` and its `expression`, composite attributes as columns of
their own, `DataStore`s of an app's own, a store file that Apple's SwiftData or Core Data made, iCloud (`cloudKitDatabase: .private` says in the log that all stays on the phone).
