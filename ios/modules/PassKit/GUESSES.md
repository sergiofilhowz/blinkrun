# What is guessed here

What we know only from Apple's documentation, until Apple's simulator has said so. A line that was measured is struck out, with what came of it.
The question is `ios-charts-media`; the case is in brackets.

- A simulator has cards of American Express, Discover, MasterCard and Visa, and `canMakePayments(usingNetworks:)` says yes for those [pay]
- `supportsDisbursements`, `isPaymentPassActivationAvailable`, `canAddPaymentPass`: no; `canAddPasses`, `isPassLibraryAvailable`: yes [pay]
- The words behind networks, fields and keys, and the numbers of the enums [pay]
- `PKPaymentAuthorizationViewController` is nil for a request that lacks something, and what of it has to be there [pay]
- The error for a file that is no pass, and its text [pass]
- `localizedName` of the five kinds of passes [pass]
- The buttons: corners of 4 points, the least sizes, the size and weight of the words, 180 × 48 for Wallet's, the words that are spoken [buttons]

Not there, and said so with `unready` when it is used: the sheet of Apple Pay, the sheet that adds passes, and the question whether an app may add them by
itself. A pass is read out of its file, but its signature isn't checked, which is said once in the log: Apple's refuses a pass that nobody signed.
