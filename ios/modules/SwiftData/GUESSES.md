# What is guessed here

What SwiftData does as we think that Apple's does, until Apple's simulator has said so. A line that was measured is struck out, with what
came of it. The questions are `ios-store-swiftdata`, `-gone`, `-more`, `-rest` (answered) and
`ios-store-parts`; the case is in brackets.

- ~~Autosave comes at the next idle turn of the main queue, and only the main context does it by itself~~ It comes some 15 seconds after the
  change, and a context of one's own does it too [`waits` of `-gone`]. ~~That it also comes when the app goes to the background~~ It does, and before that when the app is left
  [background of `-rest`]. That it comes when the app ends isn't asked
- ~~Who belongs together is told on both sides once both are in a context~~ At once, before anybody is inserted [relations]
- ~~Models of two contexts with the same identifier are equal~~ They aren't: `==` is identity [contexts]
- ~~A new model has changes~~ Not before it is inserted [insert]
- ~~A context keeps its container~~ A context of one's own does; the main one doesn't, and with its container gone it ends the app when
  it is asked for anything but whether it has changes [`-gone`]
- ~~`rollback()` takes back what was inserted, changed and deleted, and a model that was inserted has no context after it~~ So it is [insert]
- ~~A new model that is deleted before it was saved is gone at once~~ It is among the new and the deleted ones until the next `save()`; a
  model that is there and is inserted again counts as a new one as well [insert]
- ~~A model's hash is that of the object~~ It is that of its identifier, and another one after the first `save()` [fetch of `-rest`]
- ~~`willSave` and `didSave`: their names, and that the lists of identifiers are under "inserted", "updated" and "deleted"~~ The names are
  `ModelContextWillSave` and `ModelContextDidSave`; the lists are right, and beside them is "historyTokens", a dictionary of a token for each
  store; a save of nothing posts `willSave` alone [autosave]
- `@Attribute(.unique)` and `#Unique`: ~~at `save()` the newer one wins with all that it has, also with its `nil`s; of two new ones the later
  wins~~ so it is, and one that was there and is renamed gives only what it changed; the object that was there first goes on living, and
  the new one stays in the context with an identifier of its own and without a row [unique]
- ~~`delete` marks what goes along with it at once, and not at `save()`~~ So it is [deleting]
- ~~`delete(model:where:)` marks them like `delete`~~ It deletes them in the store at once. A model that is held stays in its context, also what
  was changed of it, which the next `save()` loses without an error; new ones that fit stay [deleting of `-rest`]
- ~~A deleted model still answers after `save()` with what it had; `isDeleted` is false again then~~ So it is [deleted, deleting]
- `#Predicate`: ~~a half-open range that is made in it, and `contains` of an array that a model keeps, work~~ they end the app: the first with
  Apple's words, the second, where Apple's has none, with ours. ~~What the store refuses, and that it
  throws `SwiftDataError.unsupportedPredicate`~~ Parts of a `Codable` value and `rawValue` can be asked for; a value of an enum or of a struct that
  was made outside can't, unless it is a raw one, and that error says why [badpath of `-more`, place, kind, value, enum, raw of `-rest`]
- ~~A model whose context is gone, or whose row is, ends the app when it is asked for something, with Apple's words~~ So it is [lazy]
- ~~Who watches a variable is told too when it is set to what it was~~ So it is; ~~and when the model is deleted~~ not then [observe]
- ~~What another context saves comes to the main context by itself, and to no other~~ To none: a context has it once it fetches that
  again. `@Query` fetches when another context saves, which is still a guess [contexts]
- ~~When both have changed the same variable, the one that saves last wins; changes of different variables are joined~~ Who saves last
  writes the whole model, also what it didn't change [contexts]
- ~~`willSet` and `didSet` of what a model keeps are called, as the code says~~ They are never called; those of what is `@Transient` are
  [watchers]
- ~~`PersistentIdentifier`: that it is another one after the first `save()`, its JSON, its text~~ So it is [identifiers, insert]
- ~~Identifiers can be fetched in an order~~ Only with `includePendingChanges = false`; else it throws `sortingPendingChangesWithIdentifiers` [fetch]
- ~~A relationship whose other side isn't said has the only one that leads back~~ Not if both are to many: then each stands alone [relations]
- ~~Without a comparator a text is sorted as `.localizedStandard`~~ So it is [fetch]
- ~~The texts and codes of errors; that `save()` and a container throw errors of Core Data where `SwiftDataError` has none~~ So it is; to save
  into what may only be read is 513 and no error of Core Data's own [errors]
- `Schema` and its parts: ~~what is said of a class has the order of the class, a list or a set of plain values is transformable, a table isn't,
  enums and structs are composite; `originalName` is empty if none was said; lists of lists, of structs and of enums, how an inverse is shown~~
  [schema; lists, described of `ios-store-parts`]. ~~`properties` has the order of the class too~~ That one is by the names, and has twice what a class
  has from the one above [lists, below]. Tables, and what of Foundation's Apple's can't look into and ends at: `TimeZone` is known [tables and the next
  eight of `ios-store-parts-two`]
- ~~`ModelConfiguration`: the file `default.store` in Application Support, and what it says of itself~~ So it is. ~~`erase()` takes the files away~~
  They stay, empty [files]. What a container is good for after it [erased of `ios-store-parts-two`]
- An actor with `@ModelActor` runs on the main thread when it was made there, and else on a queue of its own: so it was [actor], but one made elsewhere
  was on the main thread as well when it was asked from there [queue of `ios-store-parts`]; asked again [queue of `ios-store-parts-two`]. ~~Its context
  doesn't save by itself, and it is the executor that turns this off~~ So it is; nor does any context that wasn't made on the main thread [autosaves]
- ~~History: what a transaction lists, and that `deleteHistory` takes exactly those that fit~~ So it is; the changes of one save are by their
  entities, not in the order in which they were made [history]
- ~~A migration plan runs the stages from the version that the file is of; a file of no version of the plan is taken as it is~~ So it is. ~~What
  isn't found by its old name is found by its name~~ It isn't: old and new have to agree on `originalName`, or the name if none is said [migrate]

- ~~Who was deleted and saved still tells what it had, and who went with it; inserted again it is in the context, and never saved~~ So it is
  [`ios-store-deleted`]. That a parent which nobody holds any more is nothing to its children, where both are gone
- Stores of an app's own (iOS 18) [atomic, incremental, drawer, unable of `ios-store-names`]: in which order they are asked and with what; that one which
  can't filter or sort is asked again without that, and then without a limit; that models which a store hands over are known from then on; that
  what waits is counted by fetching; what Core Data says of a store's errors
- `ResultsObserver` (iOS 27): what it is sorted by is put before and behind what an app says, and seen in `sortBy`; it tells at the next turn,
  and only if the list is another one [results]. `HistoryObserver`: one for each time that something was saved, unless several come at once [history]
- `@Query(sectionBy:)`: sections are in the order of their titles if an app says no other, and who has no title is in one called "" [sections]
- `NSCoreDataCoreSpotlightDelegate`: what an object is found by, when it says so, and how it refuses a store without history [spotlight]
- Core Data and iCloud without an account: no event is ever told, `share` says `CKError.notAuthenticated` [cloud]
- ~~Values of constants that the documentation doesn't tell~~ They are Apple's now [`ios-store-values`], also
  `NSDetailedErrorsKey`, which is another word than the one the errors are kept under; ~~what CloudKit's and Core Data's objects and StoreKit's states
  say of themselves~~ [`ios-store-words`]. Still ours: the words for what came after iOS 18 (bundles, suites, offers that keep somebody), and a fetch
  request that says more than its limit, size of a batch and kind
- Two coordinators of one file, in Core Data: ~~a row is the newest at any time~~ a coordinator gives what it has read until the row is fetched again or
  `stalenessInterval` is over, and a conflict tells of both [stale, fresh of `ios-store-coredata-silent`; twice of `-coredata-three`]. What
  `shouldRefreshRefetchedObjects` changes, a batch and a merge of another coordinator's notice, and when the store's own metadata is written [`ios-store-others`]
- What came with Apple's protocols [`ios-store-conform`, `-conform-new`]: ~~the identifier of a history token is the token~~ it is a number; ~~two
  `FetchDescriptor`s are equal if all that they ask for is~~ not if they have a condition; what `Schema.Unique`, `Schema.Index` and a
  `ResultsObserver` say for who debugs and as JSON, a purchase's options, a period, a `VerificationResult` and an error of giving back are in Apple's
  words now. Still ours: that what is found comes before another by its rank (Apple's simulator found nothing), the text of a condition in a
  `ResultsObserver`'s, and two of a zone's keys in an archive, `fetchChangesMadeByThisDevice` and `newestFirst`. The raw values of
  `SearchableItemAttribute`, the later options of a purchase and an index for places are Apple's too [`ios-store-conform-more`]; ours is what an option for
  winning somebody back says, and those of a test's own hands
- Migration by a mapping: what comes after the objects are made [whole, removed, inferred of `ios-store-mapping`]; ~~its progress goes on when an entity is
  done~~ once it has begun; ~~what is removed is passed over~~ it is made like any other if somebody fetches it, which fails; ~~the new store is another
  one~~ it is the same, with all that an app wrote beside its objects

Another on purpose: Apple's gives a fetch without an order, and a relationship to many once it was saved, in an order that changes from run to run. Here
it is the order in which the models were saved and put in, so that a run can be repeated.

Another than Apple's as well: `contains("")` alone finds nothing here as it does among other conditions, where Apple's finds all; an identifier
of another entity finds nobody, where Apple's goes by the number alone.

Not there, and said so by the compiler or at run time: a `Predicate` that is encoded, and its `expression`, composite attributes as columns of
their own, a store file that Apple's SwiftData or Core Data made, iCloud (`cloudKitDatabase: .private` says in the log that all stays on the phone).
