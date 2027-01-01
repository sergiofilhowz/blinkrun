/// Which languages a text may be in, and how likely each is: by its letters, and then by the small words that each language can't do without. Good for a sentence;
/// of a word or two it isn't sure, and says so.
@_spi(Modules) public func _languages(of text: String) -> [String: Double] {
    var scripts: [String: Double] = [:], letters = 0.0
    for u in text.unicodeScalars where u.properties.isAlphabetic {
        letters += 1
        let s: String = switch u.value {
        case 0x3040...0x30FF: "ja"
        case 0xAC00...0xD7AF, 0x1100...0x11FF: "ko"
        case 0x3400...0x9FFF: "zh"
        case 0x0400...0x04FF: "ru"
        case 0x0600...0x06FF: "ar"
        case 0x0590...0x05FF: "he"
        case 0x0900...0x097F: "hi"
        case 0x0E00...0x0E7F: "th"
        case 0x0370...0x03FF: "el"
        default: ""
        }
        scripts[s, default: 0] += 1
    }
    guard letters > 0 else { return [:] }
    var out: [String: Double] = [:]
    // Chinese characters among kana are Japanese.
    if let kana = scripts["ja"], kana > letters * 0.1 { scripts["ja"] = kana + (scripts.removeValue(forKey: "zh") ?? 0) }
    if let han = scripts.removeValue(forKey: "zh") {
        let old = text.filter { "們這個來時國會說學對過還發經點樣電關開長門問間" .contains($0) }.count, new = text.filter { "们这个来时国会说学对过还发经点样电关开长门问间".contains($0) }.count
        scripts[old > new ? "zh-Hant" : "zh-Hans"] = han
    }
    for (s, n) in scripts where !s.isEmpty { out[s] = n / letters }
    guard let latin = scripts[""], latin > 0 else { return out }
    // What stands between two blanks is one word, also if it is an address or has a hyphen: its parts say nothing. What an apostrophe adds to one is left out.
    let said = text.lowercased().split(whereSeparator: \.isWhitespace).compactMap { w -> Substring? in
        guard let a = w.firstIndex(where: \.isLetter), let z = w.lastIndex(where: \.isLetter) else { return nil }
        let word = w[a...z]
        guard let bad = word.firstIndex(where: { !$0.isLetter }) else { return word }
        return word[bad] == "'" || word[bad] == "’" ? word[..<bad] : nil
    }, all = Set(text.lowercased())
    var points = smallWords.map { l, common, marks in (l, Double(said.count { common.contains($0) }) + 1.5 * Double(marks.count { all.contains($0) })) }
    let most = points.map(\.1).max() ?? 0
    // Each word that only one has makes it six times as likely as the rest; of a text with none it is a guess among them all.
    if most == 0 { points = points.map { ($0.0, $0.0 == "en" ? 0.5 : 0) } }
    let weights = points.map { ($0.0, pow(6, $0.1 - most)) }, sum = weights.reduce(0) { $0 + $1.1 }
    for (l, w) in weights { out[l] = w / sum * latin / letters }
    return out
}

private let smallWords: [(String, Set<Substring>, String)] = [
    ("en", "the of and to in is that it for was on are with as be this have from or had by not but what all were when we there can an your which their will if do each how them then she many some so these would other into has more her two him see time could no make than been its who now my made over did down only way find use may long very after our just where most know before must through back any same tell boy follow came want show also around three small put does another well large even such here why ask went need land different home us move try kind again change you i he they at go up out about run done one", ""),
    ("pt", "de a o que e do da em um para é com não uma os no se na por mais as dos como mas foi ao ele das tem à seu sua ou ser quando muito há nos já está eu também só pelo pela até isso ela entre era depois sem mesmo aos ter seus quem nas me esse eles estão você tinha foram essa num nem suas meu às minha têm numa pelos elas havia seja qual será nós tenho lhe deles essas esses pelas este dele tu te vocês vos lhes agora aqui então fazer onde vai", "ãõçáéíóúâêôà"),
    ("es", "de la que el en y a los del se las por un para con no una su al lo como más pero sus le ya o este sí porque esta entre cuando muy sin sobre también me hasta hay donde quien desde todo nos durante todos uno les ni contra otros ese eso ante ellos e esto mí antes algunos qué unos yo otro otras otra él tanto esa estos mucho quienes nada muchos cual poco ella estar estas algunas algo nosotros es está son ahora aquí hacer", "ñ¿¡áéíóú"),
    ("fr", "de la le et les des en un du une que est pour qui dans a par plus pas au sur ne se ce il sont avec son aux mais comme ou si leur y dont elle deux ces peut cette tout être nous sa fait été aussi même sans autres entre après ans bien où encore on je vous très tous mon j'ai c'est n'est qu'il d'un d'une l'a moi toi maintenant ici faire", "èêçàùûîôœéëï"),
    ("de", "der die und in den von zu das mit sich des auf für ist im dem nicht ein eine als auch es an werden aus er hat dass sie nach wird bei einer um am sind noch wie einem über einen so zum war haben nur oder aber vor zur bis mehr durch man sein wurde sei hatte kann gegen vom können schon wenn habe seine mark ihre dann unter wir soll ich eines es jahr zwei jetzt hier machen du mir", "äöüß"),
    ("it", "di e il la che in a per un è del non sono le con si da una i al dei della come ma più nel alla anche o gli se lo ha dal su delle questo loro ci essere stato tra ho quando nella fra così cosa noi molto dopo tutti stata prima degli sua suo tutto mi io lui lei ed ai cui qui ora fare sempre senza dove perché", "èòàùìé"),
    ("nl", "de van het een en in is dat op te zijn met voor niet die aan er om ook als dan maar bij nog uit door over worden naar heeft hebben ze wordt kan geen of meer al zich deze tot werd waar zou hij ik je we was had moet wat dit haar kunnen mijn zo nu hier onder veel onze jaar twee", "ĳ"),
    ("sv", "och i att det som en på är av för med den till inte har de ett om men var jag sig från vi så kan när han skulle ska eller också där hade nu efter vid då mycket hur sin alla ut över", "åäö"),
    ("da", "og i at det er en til på som med for af den de ikke der har et om men jeg han var fra vi så kan sig ved også eller efter skal nu havde blev ud over meget hvor", "æøå"),
    ("pl", "i w nie na to się z do że jest o jak a po ale co za od tak czy tylko dla już przez może ich być był jego było przy są oraz kiedy gdzie tym także", "ąćęłńóśźż"),
    ("tr", "ve bir bu da de için ile çok ne daha gibi en var ama o ben sonra kadar olarak olan değil mi ya her şey biz onun nasıl şimdi", "ğışçöü"),
    ("id", "yang dan di itu dengan untuk tidak ini dari dalam akan pada juga saya ke karena bisa ada mereka lebih kata sudah atau saat oleh menjadi orang kami kita anda", ""),
    ("vi", "và của là có không được cho một các trong người với những này đã khi để từ đến tôi như về ra cũng", "ăđơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ"),
].map { ($0.0, Set($0.1.split(separator: " ")), $0.2) }

/// The language that most of a text is in, for a tokenizer to be made with.
public func CFStringTokenizerCopyBestStringLanguage(_ s: CFString!, _ r: CFRange) -> CFString! {
    _languages(of: s.substring(with: NSRange(location: r.location, length: r.length))).max { ($0.value, $1.key) < ($1.value, $0.key) }.map { $0.key as CFString }
}
