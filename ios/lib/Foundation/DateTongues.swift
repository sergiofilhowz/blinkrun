// How six languages that are written with our letters, and Arabic, say days and hours: the words that an iPhone's detector was seen to take for one.

struct DateTongue: Sendable {
    /// What some words say: a number and a few marks that whoever asks knows
    struct Meaning: Sendable { let n: Int, marks: String }
    /// Groups of words by the first of each, the longest before: `day after tomorrow=2|hoy,oggi=0`
    struct Phrases: Sendable {
        struct One: Sendable { let words: [String], joined: [Bool], means: Meaning }
        private(set) var by: [String: [One]] = [:]
        init(_ s: String) {
            for group in s.split(separator: "|") {
                let two = group.split(separator: "="), means = two[1], n = Int(means.prefix { $0 == "-" || $0.isNumber }) ?? 0
                for words in two[0].split(separator: ",") {
                    let all = TextPieces(Array(words.utf16)).all
                    by[all[0].text, default: []].append(One(words: all.map(\.text), joined: all.map { !$0.gap }, means: Meaning(n: n, marks: String(means.drop { $0 == "-" || $0.isNumber }))))
                }
            }
            for k in by.keys { by[k]!.sort { $0.words.count > $1.words.count } }
        }
    }
    /// From today: 0, 1 … A letter is the part of the day (`parts`), `?` only with an hour, `<` a word before it that isn't part of the place.
    let days: Phrases
    /// From Sunday: 1 … 7; `?` only with an hour or a day of the month, `!` only with a day of the month, `-` not with a number right after it
    let weekdays: Phrases
    /// 1 … 12; `?` only with a year, `,` with a year or `of`
    let months: Phrases
    /// Morning (m), afternoon (a), evening (e), night (n), after a day
    let parts: Phrases
    /// The same after an hour: whether it's of the second half of the day, 1 or 0
    let halves: Phrases
    /// 12 or 24; `?` only with a day; `<` alone after one of `alone`
    let noons: Phrases
    /// What stands between a day and its hour; `b`: the hour may be a number and nothing else.
    let joints: Phrases
    /// What makes an hour of a number before which it stands: 1 if it has a sign of one too (`17h`), 2 in any case
    let alone: Phrases
    /// What counts hours: `h` may be followed by minutes; 2 it's an hour by itself, 1 after one of `alone`, 0 with a day
    let units: Phrases
    /// Before a weekday: `n` the next, `l` the last, `b` the one before, `w` a week later; `<` isn't part of the place, `s` makes sure
    let ways: Phrases
    /// The same after it
    let trails: Phrases
    /// Before the day in `Friday, the 5th`
    let the: Phrases
    /// Between day and month, and between month and year
    let of: Phrases, ofYear: Phrases
    /// Pairs for hours and for days: a letter for the word before the first (`s`: numbers will do), and for which of them the one between is (`o`: none before)
    let hourLeads: Phrases, hourJoints: Phrases, dayLeads: Phrases, dayJoints: Phrases
    /// `until`, `from`: c with an hour, d with a day
    let until: Phrases, since: Phrases
    /// `in 2 days`: what stands before, and what is counted: days of one; `1` one only, `s` a few only, `w` in words too
    let ahead: Phrases, counted: Phrases, numbers: Phrases
    /// Words that make a day of `3/5`, or of `5.3` in German, and of a number by itself (`<`: not part of the place, `?`: only with an hour)
    let on: Phrases, nth: Phrases
    /// Whether an hour may stand before its day, and what between them
    let hourFirst: Bool, dayAfter: Phrases
    /// The sign after a day's number, and a comma before the year
    let mark: String, comma: Bool
    /// Whether `March 5` is said as well as `5 March`
    let monthFirst: Bool

    /// Which words begin something
    let firsts: Set<String>

    private init(days: String, weekdays: String, months: String, parts: String, halves: String = "", noons: String, joints: String, alone: String = "", units: String = "", ways: String = "", trails: String = "", the: String = "", of: String = "", ofYear: String = "",
                 hourLeads: String = "", hourJoints: String = "", dayLeads: String = "", dayJoints: String = "", until: String = "", since: String = "", ahead: String = "", counted: String = "", numbers: String = "", on: String = "", nth: String = "", hourFirst: Bool = false, dayAfter: String = "", mark: String = "", comma: Bool = true, monthFirst: Bool = false) {
        func p(_ s: String) -> Phrases { Phrases(s) }
        (self.days, self.weekdays, self.months, self.parts, self.halves, self.noons, self.joints, self.alone) = (p(days), p(weekdays), p(months), p(parts), p(halves), p(noons), p(joints), p(alone))
        (self.units, self.ways, self.trails, self.the, self.of, self.ofYear, self.hourLeads, self.hourJoints) = (p(units), p(ways), p(trails), p(the), p(of), p(ofYear), p(hourLeads), p(hourJoints))
        (self.dayLeads, self.dayJoints, self.until, self.since, self.ahead, self.counted, self.numbers) = (p(dayLeads), p(dayJoints), p(until), p(since), p(ahead), p(counted), p(numbers))
        (self.on, self.nth, self.hourFirst, self.dayAfter, self.mark, self.comma, self.monthFirst) = (p(on), p(nth), hourFirst, p(dayAfter), mark, comma, monthFirst)
        firsts = Set(hourFirst && monthFirst ? DateTongue.hours : []).union([self.days, self.weekdays, self.months, self.noons, self.joints, self.ways, self.the, self.hourLeads, self.dayLeads, self.until, self.since, self.ahead, self.nth].flatMap { $0.by.keys })
    }

    /// Those that a phone of a region looks for
    static func heard(in region: String) -> [DateTongue] {
        switch region {
        case "IN": [en]
        case "JP", "CN", "TW", "HK", "MO", "SG": [en, fr]
        case "SA", "AE", "EG", "BH", "DZ", "IQ", "JO", "KW", "LB", "LY", "MA", "OM", "QA", "SD", "SY", "TN", "YE": [en, de, fr, es, it, ar]
        default: [en, pt, de, fr, es, it]
        }
    }

    static let en = DateTongue(
        days: "today=0|tomorrow,tmrw,2morrow=1|yesterday=-1|day after tomorrow,the day after tomorrow=2|day before yesterday,the day before yesterday=-2|tonight,tonite,this evening,this night=0t|this morning=0m|this afternoon=0a",
        weekdays: "sunday=1|monday=2|tuesday=3|wednesday=4|weds=4.|thursday=5|thu,thur,thurs=5.|friday=6|fri=6.|saturday=7|sun=1?-|mon=2?|tue,tues=3?|wed=4?|sat=7?",
        months: "january,jan=1|february,feb=2|march,mar=3|april,apr=4|may=5|june,jun=6|july,jul=7|august,aug=8|september,sept,sep=9|october,oct=10|november,nov=11|december,dec=12",
        parts: "morning,in the morning=0m|afternoon,in the afternoon=0a|evening,in the evening=0e|night,at night=0n",
        noons: "noon=12<|midday=12?|midnight=24<", joints: "at=0b|from,between=0", alone: "at,around=1", units: "o'clock=2",
        ways: "next=0ns|last=0ls|this=0|coming=0s", trails: "next week=0s", the: "the=0", of: "of=0",
        hourLeads: "from=0f|between=0b", hourJoints: "to,until,till,through,thru=0of|and=0b", dayLeads: "from=0f|between=0b", dayJoints: "to,through,thru,until,till=0of|and=0b",
        until: "until,till=0cd|before,due=0d", since: "from=0cd|after=0d", ahead: "in=0", counted: "day=1 1w|days=1|week=7 1w|weeks=7 sw", numbers: "one=1|two=2|three=3", on: "on=0", nth: "the=0?", hourFirst: true, dayAfter: "on=0", monthFirst: true)
    static let pt = DateTongue(
        days: "hoje=0|amanhã,amanha=1|ontem=-1|anteontem=-2|depois de amanhã,depois de amanha=2|esta tarde=0a<",
        weekdays: "domingo=1|segunda=2?|segunda-feira,segunda feira=2|terça,terça-feira,terça feira=3|quarta=4?|quarta-feira,quarta feira=4|quinta=5?|quinta-feira,quinta feira=5|sexta=6?|sexta-feira,sexta feira=6|sábado,sabado=7|dom=1?|seg=2?|ter=3?|qua=4?|qui=5?|sex=6?|sáb,sab=7?",
        months: "janeiro,jan=1|fevereiro,fev=2|março,marco,mar=3|abril,abr=4|maio=5|mai=5,|junho,jun=6|julho,jul=7|agosto=8|ago=8,|setembro=9|set=9,|outubro=10|out=10,|novembro,nov=11|dezembro=12|dez=12,",
        parts: "de manhã,pela manhã=0m|à tarde,a tarde,de tarde=0a|à noite,a noite,de noite=0n", halves: "da tarde,da noite=1|da manhã=0",
        noons: "meio-dia=12?|meia-noite=24?", joints: "às,as,à,a,ao=0b|das=0", alone: "às,as=1", units: "h=1h|horas,hora=1",
        ways: "próxima,próximo,proxima,proximo=0ns<|na,no=0s<", trails: "que vem=0s<", the: "dia=0", of: "de=0", ofYear: "de=0", hourLeads: "das=0f", hourJoints: "às,as=0f", nth: "no dia=0<", mark: "º", comma: false)
    static let de = DateTongue(
        days: "heute=0|morgen=1|gestern=-1|vorgestern=-2|übermorgen=2",
        weekdays: "sonntag=1|montag=2|dienstag=3|mittwoch=4|donnerstag=5|freitag=6|samstag,sonnabend=7|so=1!|mo=2!|di=3!|mi=4!|do=5!|fr=6!|sa=7!",
        months: "januar,jänner,jan=1|februar,feb=2|märz,marz,mär,mrz=3|april,apr=4|mai=5|juni,jun=6|juli,jul=7|august,aug=8|september,sept,sep=9|oktober,okt=10|november,nov=11|dezember,dez=12",
        parts: "früh,morgen=0m|mittag=0d|nachmittag=0a|abend=0e|nacht=0n", halves: "morgens=0|abends=1",
        noons: "mitternacht=24?", joints: "um=0b|von,zwischen=0", units: "uhr=2u",
        ways: "nächsten,nächster,nächste=0ns|diesen,dieser=0", the: "den=0", hourLeads: "von=0f|zwischen=0b", hourJoints: "bis=0of|und=0b", dayLeads: "vom=0f<|zwischen=0b", dayJoints: "bis,bis zum=0of|und=0b",
        until: "bis=0c", ahead: "in=0", counted: "tagen=1", on: "am=0", mark: ".")
    static let fr = DateTongue(
        days: "aujourd'hui=0|demain=1|hier=-1|avant-hier=-2|après-demain,apres-demain=2|ce soir=0t<|ce matin=0m<|cet après-midi=0a<",
        weekdays: "dimanche=1|lundi=2|mardi=3|mercredi=4|jeudi=5|vendredi=6|samedi=7|dim=1!|lun=2!|mar=3!|mer=4!|jeu=5!|ven=6!|sam=7!",
        months: "janvier,janv=1|février,fevrier,févr,fév=2|mars=3|avril,avr=4|mai=5|juin=6|juillet,juil=7|août,aout=8|septembre,sept=9|octobre,oct=10|novembre,nov=11|décembre,decembre,déc=12",
        parts: "matin=0m|après-midi=0a|soir=0e|midi=0d", halves: "du matin=0|du soir,de l'après-midi=1",
        noons: "midi=12<|minuit=24<", joints: "à=0|de,entre=0", alone: "à=1", units: "h=1h|heures,heure=1",
        trails: "prochain,prochaine=0n<|en huit=0w<", the: "le=0", hourLeads: "de=0f|entre=0b", hourJoints: "à=0of|et=0b", dayLeads: "du=0f|entre le=0b", dayJoints: "au=0of|et le=0b",
        until: "jusqu'à=0c", since: "à partir de=0c", ahead: "dans=0", counted: "jours,jour=1|semaines=7 sw|semaine=7 1w", numbers: "une=1|deux=2|trois=3", on: "le=0", hourFirst: true, mark: "er")
    static let es = DateTongue(
        days: "hoy=0|mañana,manana=1|ayer=-1|anteayer,antier=-2|pasado mañana,pasado manana=2|esta noche=0t<|esta mañana=0m<|esta tarde=0a<|la mañana=0m",
        weekdays: "domingo=1|lunes=2|martes=3|miércoles,miercoles=4|jueves=5|viernes=6|sábado,sabado=7|dom=1!|lun=2!|mar=3!|mié,mie=4!|jue=5!|vie=6!|sáb,sab=7!",
        months: "enero=1|febrero,feb=2|marzo,mar=3|abril,abr=4|mayo=5|junio,jun=6|julio,jul=7|agosto=8|ago=8,|septiembre,setiembre=9|octubre=10|noviembre,nov=11|diciembre=12|ene=1?|may=5?|sep,sept=9?|oct=10?|dic=12?",
        parts: "por la mañana=0m|por la tarde=0a|por la noche=0n", halves: "de la mañana=0|de la tarde,de la noche=1",
        noons: "mediodía,mediodia=12?", joints: "a las,a la,al,a=0b|de,desde las,entre las=0", alone: "a las,a la=2", units: "h=2s|horas,hora=1",
        ways: "próximo,proximo=0ns|este=0", trails: "que viene=0", of: "de=0", ofYear: "de,del=0", hourLeads: "de=0f|desde las=0d", hourJoints: "a=0f|hasta las=0d", dayLeads: "del=0f|entre el=0b", dayJoints: "al=0of|y el=0b",
        ahead: "dentro de=0", counted: "días,dias,día,dia=1", nth: "el día,el dia=0", monthFirst: true)
    static let it = DateTongue(
        days: "oggi=0|domani=1|ieri=-1|altro ieri=-2|dopodomani=2|stasera,questa sera=0t",
        weekdays: "domenica=1|lunedì,lunedi=2|martedì,martedi=3|mercoledì,mercoledi=4|giovedì,giovedi=5|venerdì,venerdi=6|sabato=7|dom=1!|lun=2!|mar=3!|mer=4!|gio=5!|ven=6!|sab=7!",
        months: "gennaio=1|febbraio,feb=2|marzo,mar=3|aprile,apr=4|maggio=5|giugno,giu=6|luglio,lug=7|agosto=8|settembre=9|ottobre,ott=10|novembre,nov=11|dicembre=12|gen=1?|mag=5?|ago=8?|set,sett=9?|dic=12?",
        parts: "mattina=0m|pomeriggio=0a|sera=0e", halves: "di mattina,del mattino=0|di pomeriggio,del pomeriggio,di sera=1",
        noons: "mezzogiorno=12?|una=1?|a mezzanotte,mezzanotte=24", joints: "alle,alle ore,all',a=0b|dalle,tra le=0", alone: "alle,alle ore=2",
        ways: "prossimo,prossima=0ns|questo,questa=0|scorso,scorsa=0b", trails: "prossimo,prossima=0n", hourLeads: "dalle=0fs", hourJoints: "alle=0f", dayLeads: "dal=0f|tra il=0b", dayJoints: "al=0of|e il=0b|a=0o",
        numbers: "una=1", hourFirst: true, dayAfter: "di=0")
    static let ar = DateTongue(
        days: "غدا,غدًا=1?", weekdays: "الأحد=1|الاثنين,الإثنين=2|الثلاثاء=3|الأربعاء=4|الخميس=5|الجمعة=6|السبت=7",
        months: "يناير=1|فبراير=2|مارس=3|أبريل,ابريل=4|مايو=5|يونيو=6|يوليو=7|أغسطس,اغسطس=8|سبتمبر=9|أكتوبر,اكتوبر=10|نوفمبر=11|ديسمبر=12", parts: "", noons: "", joints: "الساعة=0b")

    /// Zones by what is written after an hour, in capitals as here; `!`: also right after its last number
    static let zones: [String: (id: String, joined: Bool)] = {
        var out: [String: (id: String, joined: Bool)] = [:]
        for group in "GMT! UTC! UT! Z!=GMT|EST! EDT ET! Eastern=America/New_York|CST CDT CT! Central=America/Chicago|MDT MT!=America/Denver|MST Mountain=America/Phoenix|PST PDT PT! Pacific=America/Los_Angeles|AKST AKDT=America/Juneau|HST=Pacific/Honolulu|AST ADT=America/Halifax|NST=America/St_Johns|BST=Europe/London|WET! WEST!=Europe/Lisbon|CET! CEST=Europe/Paris|EET EEST=Europe/Athens|IST!=Asia/Kolkata|HKT=Asia/Hong_Kong|JST=Asia/Tokyo|KST=Asia/Seoul|AWST=Australia/Perth|NZST=Pacific/Auckland".split(separator: "|") {
            let two = group.split(separator: "=")
            for n in two[0].split(separator: " ") { out[String(n.prefix { $0 != "!" })] = (String(two[1]), n.hasSuffix("!")) }
        }
        return out
    }()
    /// `five o'clock`
    static let hours = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
    /// `John 3:16` is a verse; `Sarah Monday` is somebody.
    static let books: Set<String> = ["genesis", "exodus", "leviticus", "deuteronomy", "joshua", "judges", "samuel", "kings", "chronicles", "ezra", "nehemiah", "esther", "psalms", "proverbs", "ecclesiastes", "isaiah", "jeremiah", "lamentations", "ezekiel", "daniel", "hosea", "joel", "amos", "obadiah", "jonah", "micah", "nahum", "habakkuk", "zephaniah", "haggai", "zechariah", "malachi", "matthew", "mark", "luke", "john", "romans", "corinthians", "galatians", "ephesians", "philippians", "colossians", "thessalonians", "timothy", "titus", "philemon", "hebrews", "james", "peter", "jude", "revelation"]
    static let people: Set<String> = ["john", "mark", "matthew", "sarah", "peter", "james", "mary", "michael", "david", "robert", "william", "richard", "thomas", "daniel", "paul", "george", "joseph", "charles", "susan", "linda", "karen", "lisa", "nancy", "laura", "emily", "anna", "emma", "jennifer", "elizabeth", "jessica", "steven", "kevin", "brian", "andrew"]
}
