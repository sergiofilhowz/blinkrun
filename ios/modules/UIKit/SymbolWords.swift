/// What a symbol is called, by who reads the screen.
@_spi(Modules) public nonisolated enum SymbolWords {
    /// SwiftUI has them with capitals,
    public static func of(_ n: String) -> String {
        if n.hasPrefix("/") { return Symbol(n).title }
        if let w = said[n] { return w }
        if n.hasSuffix(".fill") { return of(String(n.dropLast(5))) }
        return n.split(separator: ".").filter { $0 != "fill" }.joined(separator: " ").capitalized
    }
    /// and UIKit has the short ones without.
    public static func low(_ n: String) -> String { if n.hasPrefix("/") { return Symbol(n).title }; if n.hasPrefix("xmark") { return "Close" }; if let w = high[n] { return w }; let w = of(n).lowercased(); return w.contains(" ") ? w.prefix(1).uppercased() + w.dropFirst() : w }
    private static let high = ["person.fill": "Person silhouette, filled", "chevron.forward": "Forward", "chevron.right": "Forward", "magnifyingglass": "Search", "ellipsis": "More", "circle": "Circle", "list.bullet": "List", "map": "show map"]
    /// Those that aren't the words of the name
    private static let said: [String: String] = {
        var all: [String: String] = [:]
        for e in words.split(whereSeparator: { $0 == ";" || $0 == "\n" }) { let p = e.split(separator: "|"); if p.count == 2 { all[p[0].trimmingCharacters(in: .whitespaces)] = String(p[1]) } }
        return all
    }()
    private static let words = """
    1.circle|Number One In A Circle; 1.circle.fill|Number One In A Filled Circle; 1.square|Number One In A Square; 2.circle|Number Two In A Circle; 2.circle.fill|Number Two In A Filled Circle; 3.circle|Number Three In A Circle;
    3.circle.fill|Number Three In A Filled Circle; accessibility|Accessibility Logo With Outstretched Arms And Legs; airplane|Airplane Mode; allergens|Allergens Warning Symbol; ant|Report Issue;
    antenna.radiowaves.left.and.right|Cellular Data; applewatch|Apple Watch; archivebox|Archive; arrow.branch|Arrow Branching Into Two Paths; arrow.clockwise|Refresh; arrow.clockwise.circle|Refresh;
    arrow.counterclockwise|Counterclockwise Curved Arrow; arrow.down|Down; arrow.down.doc|Next Page; arrow.down.left|Down-Left Diagonal Arrow; arrow.down.right|Down-Right Diagonal Arrow;
    arrow.down.right.and.arrow.up.left|Exit Full Screen; arrow.down.to.line|End; arrow.left|Left; arrow.left.and.right|Left And Right Arrows; arrow.left.arrow.right|Left And Right Arrows;
    arrow.left.to.line|Left Arrow Pointing To A Vertical Line; arrow.right|Right; arrow.right.to.line|Tab; arrow.triangle.2.circlepath|Syncing; arrow.triangle.branch|Divide; arrow.triangle.merge|Merge;
    arrow.triangle.pull|Triangular Arrow With A Pull Gesture; arrow.turn.down.left|Arrow Turning Down Then Left; arrow.turn.down.right|Arrow Turning Down Then Right; arrow.up|Up; arrow.up.and.down|Up And Down Arrows;
    arrow.up.arrow.down|Sort; arrow.up.doc|Previous Page; arrow.up.forward|Up-Forward Arrow; arrow.up.forward.square|Up-Forward Arrow In A Square; arrow.up.left|Up-Left Diagonal Arrow;
    arrow.up.left.and.arrow.down.right|Enter Full Screen; arrow.up.right|Up-Right Diagonal Arrow; arrow.up.right.square|Up-Right Arrow In A Square; arrow.up.to.line|Home; arrow.uturn.backward|Undo; arrow.uturn.forward|Redo;
    arrow.uturn.left|Undo; at|Connect; backward|Go Backward; backward.end|Go To Start; backward.fill|Back; bandage|Adhesive Bandage Strip; barcode|Vertical Barcode Lines; battery.100|Full Battery; battery.25|Quarter-Charged Battery;
    battery.50|Half-Charged Battery; bed.double|Bedtime; bell|Notifications; bell.badge|Bell With A Notification Badge; bell.slash|Notifications Off; bolt|Flash; bolt.circle|Flash; book|Bookmark;
    books.vertical|Books Standing Vertically On A Shelf; books.vertical.fill|Bookshelf; brain|Human Brain; brain.head.profile|Head Profile Showing The Brain; bubble.left|Comment Left; bubble.left.and.bubble.right|Conversation;
    bubble.middle.bottom|Speech Bubble With Tail At The Middle Bottom; bubble.right|Comment Right; building.2|Business; building.columns|Building With Columns; calendar.badge.plus|Add To Calendar; calendar.circle|Calendar;
    camera.viewfinder|Screenshot; capslock|Caps Lock; capsule|Capsule Shape; capsule.fill|Capsule Shape, Filled; cart|Shopping Cart; case|Carrying Case; cat|Cat Face; character|Text Character Glyph; character.cursor.ibeam|Insert Text;
    chart.bar|Chart Column; chart.line.uptrend.xyaxis|Chart Line; chart.xyaxis.line|Xy Axis With A Trend Line; checklist|Checklist With Checkmarks; checkmark|Selected; checkmark.circle|Selected; checkmark.seal|Verified;
    checkmark.shield|Checkmark In A Shield; checkmark.square|Selected; chevron.backward|Back; chevron.compact.down|Compact Downward Chevron; chevron.compact.up|Compact Upward Chevron; chevron.down|Go Down; chevron.down.circle|Go Down;
    chevron.forward|Forward; chevron.left|Back; chevron.left.2|Two Left Chevrons; chevron.left.forwardslash.chevron.right|Embed Code; chevron.right|Forward; chevron.right.2|Double Right Chevron; chevron.right.circle|Go Right;
    chevron.up|Go Up; chevron.up.chevron.down|Up And Down Chevrons; circle.circle|Circle Inside A Circle; circle.dashed|Circular Selection; circle.dotted|Dotted Circle; circle.grid.2x2|Four Circles In A Two-By-Two Grid;
    circle.grid.3x3|Nine Circles In A Three-By-Three Grid; circle.grid.cross|Circles Arranged In A Cross Pattern; circle.lefthalf.filled|Circle With The Left Half Filled; clock.arrow.circlepath|Clock With A Circular Arrow;
    cloud|Mostly Cloudy; cloud.bolt|Severe Thunderstorm; cloud.rain|Rain; cloud.sun|Partly Cloudy; cpu|Cpu Chip; creditcard|Card; cross|Medical Cross; cross.case|Medical Cross On A Case; cube|Depth Effect; cube.fill|Cube;
    cup.and.saucer|Cup On A Saucer; curlybraces|Curly Braces Pair; cursorarrow|Cursor Arrow Pointer; cursorarrow.click|Cursor Arrow With A Click Indicator; cylinder|Cylinder Shape; cylinder.split.1x2|Cylinder Split Into Two Halves;
    decrease.indent|Decrease Text Indent Lines; delete.left|Backspace; delete.right|Backspace; desktopcomputer|Computer; diamond|Diamond Shape; diamond.fill|Diamond; display|Mac; divide|Division Sign; doc|Document;
    doc.on.clipboard|Paste; doc.on.doc|Copy; doc.text|Plain Text Document; dock.rectangle|Dock; dog|Dog Silhouette; dollarsign|Dollar Currency Sign; dollarsign.circle|Dollar Sign In A Circle; dot.radiowaves.left.and.right|Radio;
    dot.square|Dot In A Square; drop|Water Droplet; drop.fill|Water Drop; ear|Human Ear; ellipsis|More; ellipsis.circle|More; ellipsis.message|Ellipsis On A Message Bubble; envelope|Get Mail; envelope.open|Mark Read;
    equal|Equals Sign; eurosign|Euro Currency Sign; exclamationmark|Exclamation Mark; exclamationmark.bubble|Alert; exclamationmark.circle|Error; exclamationmark.circle.fill|Exclamation Mark In A Filled Circle;
    exclamationmark.triangle|Warning; externaldrive|External Hard Drive; externaldrive.fill|External Hard Drive, Filled; eye|Show; eye.slash|Hide; eyeglasses|Reading List; face.dashed|Face With A Dashed Outline;
    face.smiling|Smiling Face; faceid|Face Id; figure.walk|Walk; film|Movie; folder|Move; folder.badge.plus|New Folder; fork.knife|Food; forward|Go Forward; forward.end|Go To End; forward.fill|Forward; gamecontroller|Game Controller;
    gauge|Dashboard; gear|Settings; gearshape|Gear Shape; gearshape.2|Advanced; gearshape.fill|Gear Shape, Filled; globe.americas|Globe Showing The Americas; globe.europe.africa|Globe Showing Europe And Africa; gobackward|Go Backward;
    goforward|Go Forward; graduationcap|Itunes U; greaterthan|Greater-Than Sign; hammer|Build; hand.draw|Hand Drawing A Line; hand.raised|Block; hand.tap|Hand Tapping; hand.thumbsdown|Dislike; hand.thumbsup|Like; hare|Increase Speed;
    headphones|Audiobook; heart|Love; heart.slash|Unlove; heart.text.square|Heart With Text In A Square; hexagon.fill|Hexagon, Filled; highlighter|Highlight; hourglass|Duration; hourglass.bottomhalf.filled|Duration Start; house|Home;
    increase.indent|Increase Text Indent; infinity|Infinity Symbol; info.circle|Info; internaldrive|Internal Hard Drive; key|Passwords; keyboard.chevron.compact.down|Hide Keyboard; ladybug.fill|Ladybug, Filled; lamp.desk|Desk Lamp;
    laptopcomputer|Laptop Computer; largecircle.fill.circle|Large Filled Circle Inside A Circle; lasso|Lasso Select; lessthan|Less Than Sign; lightbulb|Light Bulb; lightbulb.fill|Lightbulb;
    lightbulb.slash|Light Bulb With A Slash Through It; line.3.horizontal|Drag; line.3.horizontal.decrease|Filter; line.3.horizontal.decrease.circle|Filter; link.circle|Link; list.bullet|List; list.bullet.indent|Bulletest List Indent;
    list.clipboard|List On A Clipboard; list.dash|List; list.number|Numbered List; location|Location Services; location.circle|Orient To Phone; lock.open|Unlock; lock.shield|Padlock In A Shield; macwindow|Window;
    magnifyingglass|Search; magnifyingglass.circle|Search; map|Show Map; mappin|Map Pin; mappin.and.ellipse|Remove Map Pin; mappin.circle|Map Pin; medal|Medal With A Ribbon; memorychip|Memory Chip;
    menubar.rectangle|Menu Bar On A Rectangle; mic|Microphone; mic.circle|Microphone; mic.slash|Microphone Off; minus|Remove; minus.circle|Remove; minus.magnifyingglass|Zoom Out; minus.square|Remove; moon|Do Not Disturb;
    moon.stars|Clear Night; multiply|Multiplication Sign; music.note|Song; music.note.list|Playlist; network|Network Nodes Connected By Lines; note|Sticky Note; note.text|Notes; number|Number Sign; paintbrush|Format;
    paintpalette|Paint Palette; paperclip|Attachments; paperplane|Send; pause.circle|Pause; pawprint|Paw Print; pc|Pc Desktop Computer; pencil|Edit; pencil.circle|Edit; percent|Percent Sign; person|Person Silhouette;
    person.2|Two People; person.2.fill|Two People, Filled; person.3|Three People; person.badge.plus|Person With A Plus Badge; person.circle|Person Silhouette In A Circle; person.circle.fill|Contact Photo; person.crop.circle|Account;
    person.fill|Person Silhouette, Filled; phone|Call; photo.on.rectangle|Photo On A Rectangle; pills|Two Pills; pin.slash|Remove Pin; play.circle|Play; plus|Add; plus.app|Add To Home Screen; plus.circle|Add;
    plus.magnifyingglass|Zoom In; plus.square|Add; plusminus|Plus Or Minus; poweron|Power On Vertical Line Button; powerplug|Power Plug; puzzlepiece|Puzzle Piece; puzzlepiece.extension|Puzzle Piece Extension;
    puzzlepiece.fill|Puzzle Piece, Filled; qrcode|Qr Code; qrcode.viewfinder|Scan Qr Code; questionmark|Question Mark; questionmark.circle|Question Mark In A Circle; questionmark.circle.fill|Question Mark In A Filled Circle;
    quote.bubble|Bubble; rays|Click; record.circle|Screen Recording; rectangle.and.pencil.and.ellipsis|Autofill; rectangle.grid.2x2|Rectangle Grid, Two By Two; rectangle.on.rectangle|Screen Sharing;
    rectangle.portrait|Portrait Rectangle; rectangle.split.2x1|Rectangle Split Two By One; rectangle.split.3x1|Column View; rectangle.stack|Stack Of Rectangles; repeat|Repeat 1; rosette|Rosette Ribbon Award;
    ruler|Ruler With Measurement Marks; scissors|Cut; scope|Scope Reticle; scribble|Draw; seal|Official Seal Stamp; shippingbox|Box; sidebar.leading|Toggle Sidebar; sidebar.left|Split View Horizontally Left;
    sidebar.right|Split View Horizontally Right; sidebar.squares.left|Sidebar With Squares On The Left; slider.horizontal.3|Edit; slider.vertical.3|Three Vertical Sliders; slowmo|Slow Mo;
    smallcircle.filled.circle|Small Filled Circle Inside A Circle; snowflake|Snow Flurry; sparkle|Sparkle Star; sparkles|Sparkle; speaker|Volume Lowest; speaker.fill|Volume Lower; speaker.slash|Mute; speaker.wave.2|Volume High;
    speedometer|Speed; square.and.arrow.down|Download; square.and.arrow.up|Share; square.and.pencil|Compose; square.dashed|Rectangular Selection; square.grid.2x2|Grid View; square.grid.2x2.fill|Grid 2x2;
    square.grid.3x3|Square Grid, Three By Three; square.stack|Stack Of Squares; square.stack.3d.down.right|Burst; square.stack.3d.up|Hdr; star|Favorite; star.leadinghalf.filled|Star With The Leading Half Filled;
    star.slash|Remove Favorite; stop|Stop Button Square; stop.circle|Stop Button In A Circle; stop.fill|Stop; strikethrough|Strike Through; sum|Summation Sigma Symbol; sun.max|Brightness Higher; table|Table Grid; tablecells|Table;
    target|Target With Concentric Rings; terminal|Terminal Command Prompt; terminal.fill|Terminal Command Prompt, Filled; text.aligncenter|Align Center; text.alignleft|Align Left; text.alignright|Align Right;
    text.append|Move To Bottom Of List; text.bubble|Comment Lines; text.cursor|Insert Text; text.justify|Justify; text.magnifyingglass|Text With A Magnifying Glass; text.quote|Lyrics; textformat|Text Formatting; textformat.abc|Abc;
    textformat.size|Change Text Size; theatermasks|Theater Comedy And Tragedy Masks; ticket|Trailers; tortoise|Decrease Speed; touchid|Touch Id; tram|Train; trash.circle|Trash; tray|Inbox; tray.full|Inbox Full; trophy|Trophy Cup;
    video.fill|Facetime Video Call; wallet.pass|Wallet Pass Card; wand.and.rays|Enhance; wand.and.stars|Magic Wand With Stars; waveform|Audio Waveform; waveform.circle|Waveform In A Circle; waveform.path|Waveform;
    waveform.path.ecg|Ecg Waveform Path; wifi|Wi-Fi; wifi.slash|Wi-Fi Off; wind|Breezy; wrench.adjustable|Adjustable Wrench; wrench.and.screwdriver|Wrench And Screwdriver Crossed; x.squareroot|Function X; xmark|Close;
    xmark.circle|Close; xmark.octagon|Error; xmark.square|Close;
    """
}
