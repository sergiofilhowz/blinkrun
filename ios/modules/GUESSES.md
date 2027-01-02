# Rarer frameworks: what is a guess

These modules are written from Apple's documentation. Nothing of them has been compared with a simulator yet; the question to Apple is `ios-charts-rare`. Each lets an app run that imports it, and answers as a phone without the hardware, the account or the entitlement would.

| Module | What works | What is a guess or missing |
|---|---|---|
| Accounts, Social | `SLRequest` and the sheet to write in | Twitter and the others are never available |
| AdAttributionKit | calls that do nothing | it is said once that no advertiser hears of it |
| AlarmKit | asks, keeps and counts down alarms and timers | nothing is drawn when one rings; the error without permission |
| AppClip, SafetyKit, VideoSubscriberAccount, WorkoutKit | "not available", plans can be made | the numbers of the errors; a plan as a file says `unready` |
| ARKit | `isSupported` is false, `run` fails with `unsupportedConfiguration`; `ARSCNView` draws its scene on black | the words of the errors |
| CarPlay | all templates hold what they are given | nobody opens the scene; the largest sizes and counts |
| CFNetwork | messages of HTTP are read and written, proxies are empty, services are announced and looked for over this machine alone | streams of `CFReadStreamCreateForHTTPRequest` are missing; the order in which a `CFNetService` tells what it finds; what a service that is let go says |
| ClassKit | contexts and activities | nothing is kept after the app ends |
| CoreAudioKit, CoreMIDI | sources and goals of the app's own hear each other | no instruments; the newer packets (`MIDIEventList`) are missing |
| CoreNFC | messages and their bytes | no reading; the words of the error |
| DeviceActivity, FamilyControls, ManagedSettings | settings are kept while the app runs | which error comes when somebody asks |
| ExternalAccessory, NearbyInteraction, PushToTalk, ReplayKit, SharedWithYou | nothing is near, nothing is recorded | the errors |
| AccessorySetupKit, ExtensionFoundation | sessions, items, descriptors and points of extensions are kept and told; no accessory is near and no extension is there | the numbers of all enums and options, the words of errors, what a session says first (asked: `accessories`) |
| AuthenticationServices | passkeys, security keys, providers of passwords, their exchange: what an app says is kept, and refused as without the entitlement | descriptions, defaults, archives and errors of what came with iOS 16 to 27 (asked: `sign-in`) |
| LocalAuthentication | policies, rights and their states | the code's screen and `LAEnvironment`'s states (asked: `la-2`) |
| Network | connections, listeners, browsers, groups and framers go over the net; the same as C has it (`C.swift`) | the numbers of C's states and what its contexts, groups and descriptors print (asked: `nw-c`); QUIC only keeps what it is told; text records of an endpoint; a copy of a `unix` endpoint prints `AF_UNIX:"…"` there |
| Foundation, its networking | | an upload by a stream that is cut off and whose delegate gives nothing (−1021), the async name of `needNewBodyStreamFrom`, `NSURLQueryItem`'s keys in an archive, `allowsUltraConstrainedNetworkAccess` (false) (asked: `url-rest`); `SecQWACTLSBindingError`'s numbers |
| FileProvider | | the errors without an entitlement |
| NetworkExtension | what an app sets up is kept, told, copied, archived, and refused as without the entitlement | the names of algorithms and the order in descriptions of EAP and Passpoint; what saving a filter, a DNS proxy, a relay or push says; three names of notifications; providers' own calls say `unready`; the defaults and errors of `NEURLFilterManager`, `NEHotspotManager` and of a relay's clients (asked: `accessories`) |
| GLKit | all sums | `GLKView` says `unready`: there is no OpenGL |
| GroupActivities, LiveCommunicationKit | no groups; calls are kept and their delegate hears of them | the system's page of a call isn't drawn |
| HomeKit | asks, keeps houses, rooms and scenes while the app runs | there are no accessories; which scenes a new house has |
| ImagePlayground, JournalingSuggestions | not available | opening their pages says `unready` |
| IOSurface | memory with rows at a multiple of 64 | |
| MediaAccessibility | the settings of a new phone | every one of them |
| Messages | messages, layouts, stickers | nobody opens an extension; the size of a sticker |
| MusicKit | songs and albums from Apple's JSON; the library is empty | the catalogue can't be asked: which error comes |
| QuickLookThumbnailing | pictures are made small, other files get a sheet of paper | the look and the size of the sheet |
| SensitiveContentAnalysis | turned off, as on a new phone | |
| ShazamKit | signatures hold the length of the sound | no sound is ever known; the bytes are our own |
| SoundAnalysis | a model of the app's own | Apple's model isn't here: `unready` |
| UserNotificationsUI, DataDetection | the types | |

## Measured in part

| Framework | Measured | Guessed |
| --- | --- | --- |
| AVFAudio, its engine | nothing yet (asked) | how a mixer and a player share the clock, the size of a tap's buffers, the words of its errors; effects are textbook filters, a voice has no sound, and its words take as long as they are long |
| Charts | ticks, scales, legends, bars, lines, notes, and most places, in about 130 pictures | corners of signs, names of numbers below a thousandth or above a billion, notes beside moments |
| CoreML | each kind of model but those with memory, pictures stretched to a model's size, the words of errors | the edge of a picture that is cropped or fitted (up to one point of the model's size off) |
| Vision with a model | labels, values and pictures, both ways to ask | things that are found |
| RealityKit | nothing yet (asked: `ios-charts-reality`, `-reality-values`) | where a scene is seen from that has no camera, the light of a room without lights, how strong each light is, first values of components, who hears of which touch and how often, whether an animation goes back once it is over, the words of errors. Bodies fall, and what they do when they meet is `unready`, as are files (USD, .reality), shader graphs, portals and particles. No tones are mapped, and the shadow on the ground of an entity without a light isn't drawn, which is said once |
| RoomPlan | nothing | that a session ends with `deviceNotSupported` |
| Spatial | nothing yet (asked: `ios-charts-spatial`) | the order in which Euler's angles turn, which way round a product is, how values are written |
| ModelIO | nothing yet (asked: `ios-charts-models-io`) | the number and order of the corners of the shapes it makes, how a .obj is cut into meshes and parts and what they are called, which property each word of a .mtl becomes, the text of the files it writes, first values of materials, cameras and lights, the words of errors, where a crease begins. What is in a file is read and written right: an open library (Euclid) tests that with 1,500 tests. USD and Alembic say `unready`, as do voxels, finer meshes, and light and shade that are worked out |
| PencilKit | the curve between points, lengths, widths of inks and erasers, what a stroke covers, masks, errors, what a finger leaves, the order of calls, strokes in the tree | grain of pencil, crayon and water (flat here, said once), strokes whose points aren't as high as wide, how a finger's stroke gets its width in inks other than the pen, the palette (not drawn, said once), the bytes of a drawing (our own: one from a real phone can't be read) |
| SpriteKit | places, actions, bodies, joints, contacts, particles, files and pictures of about 180 cases, at Apple's own times; bodies go by the numbers of Box2D 2.3, which gives Apple's to a thousandth of a point | that only what touched before is stopped on its way through (from one case), corners of chains, fields, rays, how changes of scenes look, a curve's 71 parts at other lengths. Words of a label are about a pixel of three further right, and lights are only said |
| MapKit | the projection and the ground's distances to the last digit, regions and rects with and without margins, how far a map leans, whom it shows when asked to, markers and their colours, controls and their order, words of distances, what a test sees (`ios-charts-maps`) | `visibleMapRect` with margins, how far a map leans at 200, 700 and 1250 metres, the room around what an automatic camera shows, controls that nobody asked for, markers in red, blue and black (asked: `ios-charts-maps2`). No tiles here: `didFinishLoading` and `onMapCameraChange` tell once what Apple's tells several times |
| AVFAudio, its session | the words of a microphone's question | all values in a simulator: gains, channels, routes, what a session that isn't active answers (asked: `ios-charts-waits`) |
| AVKit | the player's view | that picture in picture is never possible in a simulator, and what its delegate hears (asked: `ios-charts-waits`) |
