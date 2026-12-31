// Made by tools/locales.py from CLDR (Unicode License v3). Not to be edited.

/// One text for each language, `key=value|value`, read only when it is asked for. `<en` is what the rest of it is the same as.
enum LocaleTables {
    static func text(_ name: String) -> String? {
        switch name {
        case "root": return root
        case "en": return en
        case "en_001": return en_001
        case "en_GB": return en_GB
        case "en_AU": return en_AU
        case "en_CA": return en_CA
        case "en_IN": return en_IN
        case "pt": return pt
        case "pt_PT": return pt_PT
        case "es": return es
        case "es_419": return es_419
        case "es_MX": return es_MX
        case "es_US": return es_US
        case "fr": return fr
        case "fr_CA": return fr_CA
        case "de": return de
        case "de_CH": return de_CH
        case "it": return it
        case "nl": return nl
        case "sv": return sv
        case "da": return da
        case "nb": return nb
        case "fi": return fi
        case "pl": return pl
        case "cs": return cs
        case "tr": return tr
        case "uk": return uk
        case "ru": return ru
        case "el": return el
        case "hu": return hu
        case "ro": return ro
        case "ca": return ca
        case "id": return id
        case "vi": return vi
        case "ja": return ja
        case "ko": return ko
        case "zh": return zh
        case "zh_Hant": return zh_Hant
        case "zh_HK": return zh_HK
        case "en_150": return en_150
        case "de_AT": return de_AT
        case "de_IT": return de_IT
        case "de_LI": return de_LI
        case "de_LU": return de_LU
        case "en_AE": return en_AE
        case "en_AI": return en_AI
        case "en_AL": return en_AL
        case "en_AR": return en_AR
        case "en_AT": return en_AT
        case "en_BD": return en_BD
        case "en_BE": return en_BE
        case "en_BG": return en_BG
        case "en_BI": return en_BI
        case "en_BN": return en_BN
        case "en_BR": return en_BR
        case "en_BW": return en_BW
        case "en_BZ": return en_BZ
        case "en_CC": return en_CC
        case "en_CH": return en_CH
        case "en_CK": return en_CK
        case "en_CL": return en_CL
        case "en_CM": return en_CM
        case "en_CN": return en_CN
        case "en_CO": return en_CO
        case "en_CV": return en_CV
        case "en_CX": return en_CX
        case "en_CZ": return en_CZ
        case "en_DE": return en_DE
        case "en_DG": return en_DG
        case "en_DK": return en_DK
        case "en_EE": return en_EE
        case "en_ER": return en_ER
        case "en_FI": return en_FI
        case "en_FK": return en_FK
        case "en_FR": return en_FR
        case "en_GG": return en_GG
        case "en_GH": return en_GH
        case "en_GI": return en_GI
        case "en_GM": return en_GM
        case "en_GR": return en_GR
        case "en_HK": return en_HK
        case "en_HU": return en_HU
        case "en_ID": return en_ID
        case "en_IE": return en_IE
        case "en_IL": return en_IL
        case "en_IM": return en_IM
        case "en_IO": return en_IO
        case "en_JE": return en_JE
        case "en_JP": return en_JP
        case "en_KE": return en_KE
        case "en_KI": return en_KI
        case "en_KR": return en_KR
        case "en_LR": return en_LR
        case "en_LS": return en_LS
        case "en_LT": return en_LT
        case "en_LV": return en_LV
        case "en_MG": return en_MG
        case "en_MH": return en_MH
        case "en_MM": return en_MM
        case "en_MO": return en_MO
        case "en_MP": return en_MP
        case "en_MS": return en_MS
        case "en_MT": return en_MT
        case "en_MU": return en_MU
        case "en_MV": return en_MV
        case "en_MW": return en_MW
        case "en_MX": return en_MX
        case "en_MY": return en_MY
        case "en_NA": return en_NA
        case "en_NF": return en_NF
        case "en_NG": return en_NG
        case "en_NL": return en_NL
        case "en_NO": return en_NO
        case "en_NR": return en_NR
        case "en_NU": return en_NU
        case "en_NZ": return en_NZ
        case "en_PH": return en_PH
        case "en_PK": return en_PK
        case "en_PL": return en_PL
        case "en_PN": return en_PN
        case "en_PT": return en_PT
        case "en_RU": return en_RU
        case "en_RW": return en_RW
        case "en_SA": return en_SA
        case "en_SC": return en_SC
        case "en_SD": return en_SD
        case "en_SE": return en_SE
        case "en_SG": return en_SG
        case "en_SH": return en_SH
        case "en_SI": return en_SI
        case "en_SK": return en_SK
        case "en_SL": return en_SL
        case "en_SS": return en_SS
        case "en_SX": return en_SX
        case "en_SZ": return en_SZ
        case "en_TH": return en_TH
        case "en_TK": return en_TK
        case "en_TR": return en_TR
        case "en_TV": return en_TV
        case "en_TW": return en_TW
        case "en_TZ": return en_TZ
        case "en_UA": return en_UA
        case "en_UG": return en_UG
        case "en_ZA": return en_ZA
        case "en_ZM": return en_ZM
        case "en_ZW": return en_ZW
        case "es_AG": return es_AG
        case "es_AR": return es_AR
        case "es_BB": return es_BB
        case "es_BM": return es_BM
        case "es_BO": return es_BO
        case "es_BQ": return es_BQ
        case "es_BR": return es_BR
        case "es_BS": return es_BS
        case "es_BZ": return es_BZ
        case "es_CA": return es_CA
        case "es_CL": return es_CL
        case "es_CO": return es_CO
        case "es_CR": return es_CR
        case "es_CU": return es_CU
        case "es_CW": return es_CW
        case "es_DM": return es_DM
        case "es_DO": return es_DO
        case "es_EC": return es_EC
        case "es_GD": return es_GD
        case "es_GQ": return es_GQ
        case "es_GT": return es_GT
        case "es_GY": return es_GY
        case "es_HN": return es_HN
        case "es_HT": return es_HT
        case "es_KN": return es_KN
        case "es_KY": return es_KY
        case "es_LC": return es_LC
        case "es_NI": return es_NI
        case "es_PA": return es_PA
        case "es_PE": return es_PE
        case "es_PH": return es_PH
        case "es_PR": return es_PR
        case "es_PY": return es_PY
        case "es_SV": return es_SV
        case "es_TC": return es_TC
        case "es_TT": return es_TT
        case "es_UY": return es_UY
        case "es_VC": return es_VC
        case "es_VE": return es_VE
        case "es_VI": return es_VI
        case "fr_BE": return fr_BE
        case "fr_CH": return fr_CH
        case "fr_CM": return fr_CM
        case "fr_DJ": return fr_DJ
        case "fr_DZ": return fr_DZ
        case "fr_GF": return fr_GF
        case "fr_HT": return fr_HT
        case "fr_LU": return fr_LU
        case "fr_MA": return fr_MA
        case "fr_ML": return fr_ML
        case "fr_MR": return fr_MR
        case "fr_SY": return fr_SY
        case "fr_TD": return fr_TD
        case "fr_TN": return fr_TN
        case "fr_VU": return fr_VU
        case "it_CH": return it_CH
        case "ko_CN": return ko_CN
        case "ko_KP": return ko_KP
        case "nl_BE": return nl_BE
        case "nl_BQ": return nl_BQ
        case "pt_AO": return pt_AO
        case "pt_CV": return pt_CV
        case "pt_GW": return pt_GW
        case "pt_MO": return pt_MO
        case "pt_MZ": return pt_MZ
        case "pt_ST": return pt_ST
        case "pt_TL": return pt_TL
        case "ro_MD": return ro_MD
        case "ru_UA": return ru_UA
        case "sv_FI": return sv_FI
        case "tr_CY": return tr_CY
        default: return nil
        }
    }
    private static let root = #"""
        <en
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        ks=0K|00K|000K|0M|00M|000M|0G|00G|000G|0T|00T|000T
        Mw=M01|M02|M03|M04|M05|M06|M07|M08|M09|M10|M11|M12
        Ma=M01|M02|M03|M04|M05|M06|M07|M08|M09|M10|M11|M12
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=Sun|Mon|Tue|Wed|Thu|Fri|Sat
        Es=Sun|Mon|Tue|Wed|Thu|Fri|Sat
        Qw=Q1|Q2|Q3|Q4
        Gw=BCE|CE
        Ga=BCE|CE
        Gn=BCE|CE
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|y MMMM d, EEEE|y MMMM d|y MMM d|y-MM-dd|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d, E|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~G y|GyMMM~G y MMM|GyMMMEd~G y MMM d, E|GyMMMd~G y MMM d|GyMd~GGGGG y-MM-dd|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~MM-dd, E|MMM~LLL|MMMEd~MMM d, E|MMMMd~MMMM d|MMMd~MMM d|Md~MM-dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y-MM|yMEd~y-MM-dd, E|yMMM~y MMM|yMMMEd~y MMM d, E|yMMMM~y MMMM|yMMMd~y MMM d|yMd~y-MM-dd|yQQQ~y QQQ|yQQQQ~y QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|Era|Year|Quarter|Month|Week|Day of the Week|Day|Hour|Minute|Second|Zone
        rwyear=-1~last year|0~this year|1~next year|+other~+{0} y|-other~-{0} y
        rsyear=-1~last year|0~this year|1~next year|+other~+{0} y|-other~-{0} y
        rnyear=-1~last year|0~this year|1~next year|+other~+{0} y|-other~-{0} y
        rwmonth=-1~last month|0~this month|1~next month|+other~+{0} m|-other~-{0} m
        rsmonth=-1~last month|0~this month|1~next month|+other~+{0} m|-other~-{0} m
        rnmonth=-1~last month|0~this month|1~next month|+other~+{0} m|-other~-{0} m
        rwweek=-1~last week|0~this week|1~next week|+other~+{0} w|-other~-{0} w
        rsweek=-1~last week|0~this week|1~next week|+other~+{0} w|-other~-{0} w
        rnweek=-1~last week|0~this week|1~next week|+other~+{0} w|-other~-{0} w
        rwday=-1~yesterday|0~today|1~tomorrow|+other~+{0} d|-other~-{0} d
        rsday=-1~yesterday|0~today|1~tomorrow|+other~+{0} d|-other~-{0} d
        rnday=-1~yesterday|0~today|1~tomorrow|+other~+{0} d|-other~-{0} d
        rwhour=0~this hour|+other~+{0} h|-other~-{0} h
        rshour=0~this hour|+other~+{0} h|-other~-{0} h
        rnhour=0~this hour|+other~+{0} h|-other~-{0} h
        rwminute=0~this minute|+other~+{0} min|-other~-{0} min
        rsminute=0~this minute|+other~+{0} min|-other~-{0} min
        rnminute=0~this minute|+other~+{0} min|-other~-{0} min
        rwsecond=0~now|+other~+{0} s|-other~-{0} s
        rssecond=0~now|+other~+{0} s|-other~-{0} s
        rnsecond=0~now|+other~+{0} s|-other~-{0} s
        rwquarter=-1~last quarter|0~this quarter|1~next quarter|+other~+{0} Q|-other~-{0} Q
        rsquarter=-1~last quarter|0~this quarter|1~next quarter|+other~+{0} Q|-other~-{0} Q
        rnquarter=-1~last quarter|0~this quarter|1~next quarter|+other~+{0} Q|-other~-{0} Q
        uwyear={0} y
        usyear={0} y
        unyear={0} y
        uwmonth={0} m
        usmonth={0} m
        unmonth={0} m
        uwweek={0} w
        usweek={0} w
        unweek={0} w
        uwday={0} d
        usday={0} d
        unday={0} d
        uwhour={0} h
        ushour={0} h
        unhour={0} h
        uwminute={0} min
        unminute={0} min
        uwsecond={0} s
        ussecond={0} s
        unsecond={0} s
        uwmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} byte
        unbyte={0} byte
        uwkilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} PB
        unpetabyte={0} PB
        law={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        las={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        cUSD=US$|$|USD|
        cEUR=€|€|EUR|
        cGBP=£|£|GBP|
        cJPY=JP¥|¥|JPY|
        cBRL=R$|R$|BRL|
        cCNY=CN¥|¥|CNY|
        cINR=₹|₹|INR|
        cCAD=CA$|$|CAD|
        cAUD=A$|$|AUD|
        cMXN=MX$|$|MXN|
        cKRW=₩|₩|KRW|
        cILS=₪|₪|ILS|
        cNZD=NZ$|$|NZD|
        cHKD=HK$|$|HKD|
        cTWD=NT$|$|TWD|
        cPHP=₱|₱|PHP|
        cVND=₫|₫|VND|
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}|{0} (+0)|{0} (+1)
        cXXX=¤|¤|XXX
        """#
    private static let en = #"""
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0K|00K|000K|0M|00M|000M|0B|00B|000B|0T|00T|000T
        kl=0 thousand|00 thousand|000 thousand|0 million|00 million|000 million|0 billion|00 billion|000 billion|0 trillion|00 trillion|000 trillion
        Mw=January|February|March|April|May|June|July|August|September|October|November|December
        Ma=Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday
        Ea=Sun|Mon|Tue|Wed|Thu|Fri|Sat
        En=S|M|T|W|T|F|S
        Es=Su|Mo|Tu|We|Th|Fr|Sa
        Qw=1st quarter|2nd quarter|3rd quarter|4th quarter
        Qa=Q1|Q2|Q3|Q4
        Qn=1|2|3|4
        Gw=Before Christ|Anno Domini
        Ga=BC|AD
        Gn=B|A
        Bw=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~noon
        Ba=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~noon
        Bn=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~n
        cap=1
        aw=AM|PM
        an=a|p
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, MMMM d, y|MMMM d, y|MMM d, y|M/d/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'at' {0}|{1} 'at' {0}|{1} 'at' {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, MMM d, y G|GyMMMd~MMM d, y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, M/d|MMM~LLL|MMMEd~E, MMM d|MMMMd~MMMM d|MMMd~MMM d|Md~M/d|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E, M/d/y|yMMM~MMM y|yMMMEd~E, MMM d, y|yMMMM~MMMM y|yMMMd~MMM d, y|yMd~M/d/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={0} {1}|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|year|quarter|month|week|day of the week|day|hour|minute|second|time zone
        rwyear=-1~last year|0~this year|1~next year|+one~in {0} year|+other~in {0} years|-one~{0} year ago|-other~{0} years ago
        rsyear=-1~last yr.|0~this yr.|1~next yr.|+one~in {0} yr.|+other~in {0} yr.|-one~{0} yr. ago|-other~{0} yr. ago
        rnyear=-1~last yr.|0~this yr.|1~next yr.|+one~in {0}y|+other~in {0}y|-one~{0}y ago|-other~{0}y ago
        rwmonth=-1~last month|0~this month|1~next month|+one~in {0} month|+other~in {0} months|-one~{0} month ago|-other~{0} months ago
        rsmonth=-1~last mo.|0~this mo.|1~next mo.|+one~in {0} mo.|+other~in {0} mo.|-one~{0} mo. ago|-other~{0} mo. ago
        rnmonth=-1~last mo.|0~this mo.|1~next mo.|+one~in {0}mo|+other~in {0}mo|-one~{0}mo ago|-other~{0}mo ago
        rwweek=-1~last week|0~this week|1~next week|+one~in {0} week|+other~in {0} weeks|-one~{0} week ago|-other~{0} weeks ago
        rsweek=-1~last wk.|0~this wk.|1~next wk.|+one~in {0} wk.|+other~in {0} wk.|-one~{0} wk. ago|-other~{0} wk. ago
        rnweek=-1~last wk.|0~this wk.|1~next wk.|+one~in {0}w|+other~in {0}w|-one~{0}w ago|-other~{0}w ago
        rwday=-1~yesterday|0~today|1~tomorrow|+one~in {0} day|+other~in {0} days|-one~{0} day ago|-other~{0} days ago
        rsday=-1~yesterday|0~today|1~tomorrow|+one~in {0} day|+other~in {0} days|-one~{0} day ago|-other~{0} days ago
        rnday=-1~yesterday|0~today|1~tomorrow|+one~in {0}d|+other~in {0}d|-one~{0}d ago|-other~{0}d ago
        rwhour=0~this hour|+one~in {0} hour|+other~in {0} hours|-one~{0} hour ago|-other~{0} hours ago
        rshour=0~this hour|+one~in {0} hr.|+other~in {0} hr.|-one~{0} hr. ago|-other~{0} hr. ago
        rnhour=0~this hour|+one~in {0}h|+other~in {0}h|-one~{0}h ago|-other~{0}h ago
        rwminute=0~this minute|+one~in {0} minute|+other~in {0} minutes|-one~{0} minute ago|-other~{0} minutes ago
        rsminute=0~this minute|+one~in {0} min.|+other~in {0} min.|-one~{0} min. ago|-other~{0} min. ago
        rnminute=0~this minute|+one~in {0}m|+other~in {0}m|-one~{0}m ago|-other~{0}m ago
        rwsecond=0~now|+one~in {0} second|+other~in {0} seconds|-one~{0} second ago|-other~{0} seconds ago
        rssecond=0~now|+one~in {0} sec.|+other~in {0} sec.|-one~{0} sec. ago|-other~{0} sec. ago
        rnsecond=0~now|+one~in {0}s|+other~in {0}s|-one~{0}s ago|-other~{0}s ago
        rwquarter=-1~last quarter|0~this quarter|1~next quarter|+one~in {0} quarter|+other~in {0} quarters|-one~{0} quarter ago|-other~{0} quarters ago
        rsquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr.|+other~in {0} qtrs.|-one~{0} qtr. ago|-other~{0} qtrs. ago
        rnquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0}q|+other~in {0}q|-one~{0}q ago|-other~{0}q ago
        uwyear=one~{0} year|other~{0} years
        usyear=one~{0} yr|other~{0} yrs
        unyear={0}y
        uwmonth=one~{0} month|other~{0} months
        usmonth=one~{0} mth|other~{0} mths
        unmonth={0}mo
        uwweek=one~{0} week|other~{0} weeks
        usweek=one~{0} wk|other~{0} wks
        unweek={0}w
        uwday=one~{0} day|other~{0} days
        usday=one~{0} day|other~{0} days
        unday={0}d
        uwhour=one~{0} hour|other~{0} hours
        ushour={0} hr
        unhour={0}h
        uwminute=one~{0} minute|other~{0} minutes
        usminute={0} min
        unminute={0}m
        uwsecond=one~{0} second|other~{0} seconds
        ussecond={0} sec
        unsecond={0}s
        uwmillisecond=one~{0} millisecond|other~{0} milliseconds
        usmillisecond={0} ms
        unmillisecond={0}ms
        uwmicrosecond=one~{0} microsecond|other~{0} microseconds
        usmicrosecond={0} μs
        unmicrosecond={0}μs
        uwnanosecond=one~{0} nanosecond|other~{0} nanoseconds
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte=one~{0} byte|other~{0} bytes
        usbyte={0} byte
        unbyte={0}B
        uwkilobyte=one~{0} kilobyte|other~{0} kilobytes
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte=one~{0} megabyte|other~{0} megabytes
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte=one~{0} gigabyte|other~{0} gigabytes
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte=one~{0} terabyte|other~{0} terabytes
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte=one~{0} petabyte|other~{0} petabytes
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0} and {1}|{0}, {1}|{0}, {1}|{0}, and {1}
        las={0} & {1}|{0}, {1}|{0}, {1}|{0}, & {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} or {1}|{0}, {1}|{0}, {1}|{0}, or {1}
        los={0} or {1}|{0}, {1}|{0}, {1}|{0}, or {1}
        lon={0} or {1}|{0}, {1}|{0}, {1}|{0}, or {1}
        luw={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|US Dollar|one~US dollar;other~US dollars
        cEUR=€|€|Euro|one~euro;other~euros
        cGBP=£|£|British Pound|one~British pound;other~British pounds
        cJPY=¥|¥|Japanese Yen|Japanese yen
        cBRL=R$|R$|Brazilian Real|one~Brazilian real;other~Brazilian reals
        cCNY=CN¥|¥|Chinese Yuan|Chinese yuan
        cINR=₹|₹|Indian Rupee|one~Indian rupee;other~Indian rupees
        cCAD=CA$|$|Canadian Dollar|one~Canadian dollar;other~Canadian dollars
        cAUD=A$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        cMXN=MX$|$|Mexican Peso|one~Mexican peso;other~Mexican pesos
        cKRW=₩|₩|South Korean Won|South Korean won
        cCHF=CHF||Swiss Franc|one~Swiss franc;other~Swiss francs
        cSEK=SEK|kr|Swedish Krona|one~Swedish krona;other~Swedish kronor
        cNOK=NOK|kr|Norwegian Krone|one~Norwegian krone;other~Norwegian kroner
        cDKK=DKK|kr|Danish Krone|one~Danish krone;other~Danish kroner
        cPLN=PLN|zł|Polish Zloty|one~Polish zloty;other~Polish zlotys
        cCZK=CZK|Kč|Czech Koruna|one~Czech koruna;other~Czech korunas
        cHUF=HUF|Ft|Hungarian Forint|one~Hungarian forint;other~Hungarian forints
        cTRY=TRY|₺|Turkish Lira|one~Turkish lira;other~Turkish Lira
        cRUB=RUB|₽|Russian Ruble|one~Russian ruble;other~Russian rubles
        cUAH=UAH|₴|Ukrainian Hryvnia|one~Ukrainian hryvnia;other~Ukrainian hryvnias
        cILS=₪|₪|Israeli New Shekel|one~Israeli new shekel;other~Israeli new shekels
        cZAR=ZAR|R|South African Rand|South African rand
        cARS=ARS|$|Argentine Peso|one~Argentine peso;other~Argentine pesos
        cCLP=CLP|$|Chilean Peso|one~Chilean peso;other~Chilean pesos
        cCOP=COP|$|Colombian Peso|one~Colombian peso;other~Colombian pesos
        cPEN=PEN||Peruvian Sol|one~Peruvian sol;other~Peruvian soles
        cNZD=NZ$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        cHKD=HK$|$|Hong Kong Dollar|one~Hong Kong dollar;other~Hong Kong dollars
        cSGD=SGD|$|Singapore Dollar|one~Singapore dollar;other~Singapore dollars
        cTWD=NT$|$|New Taiwan Dollar|one~New Taiwan dollar;other~New Taiwan dollars
        cTHB=THB|฿|Thai Baht|Thai baht
        cIDR=IDR|Rp|Indonesian Rupiah|one~Indonesian rupiah;other~Indonesian rupiahs
        cMYR=MYR|RM|Malaysian Ringgit|Malaysian ringgit
        cPHP=₱|₱|Philippine Peso|one~Philippine peso;other~Philippine pesos
        cVND=₫|₫|Vietnamese Dong|Vietnamese dong
        cSAR=SAR||Saudi Riyal|one~Saudi riyal;other~Saudi riyals
        cAED=AED||United Arab Emirates Dirham|one~UAE dirham;other~UAE dirhams
        cEGP=EGP|E£|Egyptian Pound|one~Egyptian pound;other~Egyptian pounds
        cNGN=NGN|₦|Nigerian Naira|one~Nigerian naira;other~Nigerian nairas
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} Time|{0} Standard Time|{0} Daylight Time
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|ET|EST|EDT
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|CT|CST|CDT
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|MT|MST|MDT
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|PT|PST|PDT
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|AKT|AKST|AKDT
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|HAT|HAST|HADT
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|AT|AST|ADT
        zBrasilia=Brasilia Time|Brasilia Standard Time|Brasilia Summer Time|||
        zArgentina=Argentina Time|Argentina Standard Time|Argentina Summer Time|||
        zChile=Chile Time|Chile Standard Time|Chile Summer Time|||
        zColombia=Colombia Time|Colombia Standard Time|Colombia Summer Time|||
        zGMT=|Greenwich Mean Time|||GMT|
        zEurope_Western=Western European Time|Western European Standard Time|Western European Summer Time|||
        zEurope_Central=Central European Time|Central European Standard Time|Central European Summer Time|||
        zEurope_Eastern=Eastern European Time|Eastern European Standard Time|Eastern European Summer Time|||
        zMoscow=Moscow Time|Moscow Standard Time|Moscow Summer Time|||
        zIsrael=Israel Time|Israel Standard Time|Israel Daylight Time|||
        zGulf=|Gulf Standard Time||||
        zIndia=|India Standard Time||||
        zPakistan=Pakistan Time|Pakistan Standard Time|Pakistan Summer Time|||
        zIndochina=|Indochina Time||||
        zChina=China Time|China Standard Time|China Daylight Time|||
        zHong_Kong=Hong Kong Time|Hong Kong Standard Time|Hong Kong Summer Time|||
        zSingapore=|Singapore Standard Time||||
        zJapan=Japan Time|Japan Standard Time|Japan Daylight Time|||
        zKorea=Korean Time|Korean Standard Time|Korean Daylight Time|||
        zAustralia_Western=Western Australia Time|Australian Western Standard Time|Australian Western Daylight Time|||
        zAustralia_Central=Central Australia Time|Australian Central Standard Time|Australian Central Daylight Time|||
        zAustralia_Eastern=Eastern Australia Time|Australian Eastern Standard Time|Australian Eastern Daylight Time|||
        zLord_Howe=Lord Howe Time|Lord Howe Standard Time|Lord Howe Daylight Time|||
        zNew_Zealand=New Zealand Time|New Zealand Standard Time|New Zealand Daylight Time|||
        zAfrica_Southern=|South Africa Standard Time||||
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|||
        zAfrica_Eastern=|East Africa Time||||
        zOwn=Coordinated Universal Time|British Summer Time|Irish Standard Time|
        Nl=aa~Afar|ab~Abkhazian|ace~Acehnese|ach~Acoli|ada~Adangme|ady~Adyghe|ae~Avestan|aeb~Tunisian Arabic|af~Afrikaans|afh~Afrihili|agq~Aghem|ain~Ainu|ak~Akan|akk~Akkadian|akz~Alabama|ale~Aleut|aln~Gheg Albanian|alt~Southern Altai|am~Amharic|an~Aragonese|ang~Old English|ann~Obolo|anp~Angika|apw~Apache, Western|ar~Arabic|arc~Aramaic|arn~Mapuche|aro~Araona|arp~Arapaho|arq~Algerian Arabic|ars~Arabic, Najdi|arw~Arawak|ary~Moroccan Arabic|arz~Egyptian Arabic|as~Assamese|asa~Asu|ase~American Sign Language|ast~Asturian|atj~Atikamekw|av~Avaric|avk~Kotava|awa~Awadhi|ay~Aymara|az~Azerbaijani|ba~Bashkir|bal~Baluchi|ban~Balinese|bar~Bavarian|bas~Basaa|bax~Bamun|bbc~Batak Toba|bbj~Ghomala|be~Belarusian|bej~Beja|bem~Bemba|ber~Amazigh|bew~Betawi|bez~Bena|bfd~Bafut|bfq~Badaga|bg~Bulgarian|bgc~Haryanvi|bgn~Western Balochi|bho~Bhojpuri|bi~Bislama|bik~Bikol|bin~Bini|bjn~Banjar|bkm~Kom|bla~Siksiká|blo~Anii|blt~Tai Dam|bm~Bambara|bn~Bangla|bo~Tibetan|bpy~Bishnupriya|bqi~Bakhtiari|br~Breton|bra~Braj|brh~Brahui|brx~Bodo|bs~Bosnian|bss~Akoose|bua~Buriat|bug~Buginese|bum~Bulu|byn~Blin|byv~Medumba|ca~Catalan|cad~Caddo|car~Carib|cay~Cayuga|cch~Atsam|ccp~Chakma|ce~Chechen|ceb~Cebuano|cgg~Chiga|ch~Chamorro|chb~Chibcha|chg~Chagatai|chk~Chuukese|chm~Mari|chn~Chinook Jargon|cho~Choctaw|chp~Chipewyan|chr~Cherokee|chy~Cheyenne|cic~Chickasaw|ckb~Kurdish, Sorani|clc~Tsilhqot’in|co~Corsican|cop~Coptic|cps~Capiznon|cr~Cree|crg~Michif|crh~Crimean Tatar|crj~Southern East Cree|crk~Plains Cree|crl~Northern East Cree|crm~Moose Cree|crr~Carolina Algonquian|crs~Seselwa Creole French|cs~Czech|csb~Kashubian|csw~Swampy Cree|cu~Church Slavic|cv~Chuvash|cwd~Woods Cree|cy~Welsh|da~Danish|dak~Dakota|dar~Dargwa|dav~Taita|de~German|del~Delaware|den~Slave|dgr~Dogrib|din~Dinka|dje~Zarma|doi~Dogri|dsb~Lower Sorbian|dtp~Central Dusun|dua~Duala|dum~Middle Dutch|dv~Dhivehi|dyo~Jola-Fonyi|dyu~Dyula|dz~Dzongkha|dzg~Dazaga|ebu~Embu|ee~Ewe|efi~Efik|egl~Emilian|egy~Ancient Egyptian|eka~Ekajuk|el~Greek|elx~Elamite|en~English|enm~Middle English|eo~Esperanto|es~Spanish|esu~Central Yupik|et~Estonian|eu~Basque|ewo~Ewondo|ext~Extremaduran|fa~Persian|fan~Fang|fat~Fanti|ff~Fula|fi~Finnish|fil~Filipino|fit~Tornedalen Finnish|fj~Fijian|fo~Faroese|fon~Fon|fr~French|frc~Cajun French|frm~Middle French|fro~Old French|frp~Arpitan|frr~Northern Frisian|frs~Eastern Frisian|fur~Friulian|fy~Western Frisian|ga~Irish|gaa~Ga|gag~Gagauz|gan~Gan Chinese|gay~Gayo|gba~Gbaya|gbz~Zoroastrian Dari|gd~Scottish Gaelic|gez~Geez|gil~Gilbertese|gl~Galician|glk~Gilaki|gmh~Middle High German|gn~Guarani|goh~Old High German|gon~Gondi|gor~Gorontalo|got~Gothic|grb~Grebo|grc~Ancient Greek|gsw~Swiss German|gu~Gujarati|guc~Wayuu|gur~Frafra|guz~Gusii|gv~Manx|gwi~Gwichʼin|ha~Hausa|hai~Haida|hak~Hakka Chinese|haw~Hawaiian|hax~Southern Haida|hdn~Northern Haida|he~Hebrew|hi~Hindi|hif~Fiji Hindi|hil~Hiligaynon|hit~Hittite|hmn~Hmong|hnj~Hmong Njua|ho~Hiri Motu|hr~Croatian|hsb~Upper Sorbian|hsn~Xiang Chinese|ht~Haitian Creole|hu~Hungarian|hup~Hupa|hur~Halkomelem|hy~Armenian|hz~Herero|ia~Interlingua|iba~Iban|ibb~Ibibio|id~Indonesian|ie~Interlingue|ig~Igbo|ii~Liangshan Yi|ik~Inupiaq|ike~Eastern Canadian Inuktitut|ikt~Western Canadian Inuktitut|ilo~Iloko|inh~Ingush|io~Ido|is~Icelandic|it~Italian|iu~Inuktitut|izh~Ingrian|ja~Japanese|jam~Jamaican Creole English|jbo~Lojban|jgo~Ngomba|jmc~Machame|jpr~Judeo-Persian|jrb~Judeo-Arabic|jut~Jutish|jv~Javanese|ka~Georgian|kaa~Kara-Kalpak|kab~Kabyle|kac~Kachin|kaj~Jju|kam~Kamba|kaw~Kawi|kbd~Kabardian|kbl~Kanembu|kcg~Tyap|kde~Makonde|kea~Kabuverdianu|ken~Kenyang|kfo~Koro|kg~Kongo|kgp~Kaingang|kha~Khasi|kho~Khotanese|khq~Koyra Chiini|khw~Khowar|ki~Kikuyu|kiu~Kirmanjki|kj~Kuanyama|kk~Kazakh|kkj~Kako|kl~Kalaallisut|kln~Kalenjin|km~Khmer|kmb~Kimbundu|kn~Kannada|ko~Korean|koi~Komi-Permyak|kok~Konkani|kos~Kosraean|kpe~Kpelle|kr~Kanuri|krc~Karachay-Balkar|kri~Krio|krj~Kinaray-a|krl~Karelian|kru~Kurukh|ks~Kashmiri|ksb~Shambala|ksf~Bafia|ksh~Colognian|ku~Kurdish|kum~Kumyk|kut~Kutenai|kv~Komi|kw~Cornish|kwk~Kwakʼwala|kxv~Kuvi|ky~Kyrgyz|la~Latin|lad~Ladino|lag~Langi|lah~Western Panjabi|lam~Lamba|lb~Luxembourgish|lez~Lezghian|lfn~Lingua Franca Nova|lg~Ganda|li~Limburgish|lij~Ligurian|lil~Lillooet|liv~Livonian|lkt~Lakota|lmo~Lombard|ln~Lingala|lo~Lao|lol~Mongo|lou~Louisiana Creole|loz~Lozi|lrc~Northern Luri|lsm~Saamia|lt~Lithuanian|ltg~Latgalian|lu~Luba-Katanga|lua~Luba-Lulua|lui~Luiseno|lun~Lunda|luo~Luo|lus~Mizo|lut~Lushootseed|luy~Luyia|lv~Latvian|lzh~Literary Chinese|lzz~Laz|mad~Madurese|maf~Mafa|mag~Magahi|mai~Maithili|mak~Makasar|man~Mandingo|mas~Masai|mde~Maba|mdf~Moksha|mdh~Maguindanaon|mdr~Mandar|men~Mende|mer~Meru|mfe~Morisyen|mg~Malagasy|mga~Middle Irish|mgh~Makhuwa-Meetto|mgo~Metaʼ|mh~Marshallese|mi~Māori|mic~Mi’kmaw|mid~Mandaic|min~Minangkabau|mk~Macedonian|ml~Malayalam|mn~Mongolian|mnc~Manchu|mni~Manipuri|moe~Innu-aimun|moh~Mohawk|mos~Mossi|mr~Marathi|mrj~Western Mari|ms~Malay|mt~Maltese|mua~Mundang|mul~Multiple languages|mus~Mvskoke|mwl~Mirandese|mwr~Marwari|mwv~Mentawai|my~Burmese|mye~Myene|myv~Erzya|mzn~Mazanderani|na~Nauru|nan~Min Nan Chinese|nap~Neapolitan|naq~Nama|nb~Norwegian Bokmål|nd~North Ndebele|nds~Low German|ne~Nepali|new~Newari|ng~Ndonga|nia~Nias|niu~Niuean|njo~Ao Naga|nl~Dutch|nmg~Kwasio|nn~Norwegian Nynorsk|nnh~Ngiemboon|nnp~Wancho|no~Norwegian|nog~Nogai|non~Old Norse|nov~Novial|nqo~N’Ko|nr~South Ndebele|nso~Northern Sotho|nus~Nuer|nv~Navajo|nwc~Classical Newari|ny~Nyanja|nym~Nyamwezi|nyn~Nyankole|nyo~Nyoro|nzi~Nzima|oc~Occitan|oj~Ojibwa|ojb~Northwestern Ojibwa|ojc~Central Ojibwa|ojg~Eastern Ojibwa|ojs~Oji-Cree|ojw~Western Ojibwa|oka~Nsyilxcən|om~Oromo|or~Odia|os~Ossetic|osa~Osage|ota~Ottoman Turkish|otk~Old Turkish|oui~Old Uighur|pa~Punjabi|pag~Pangasinan|pal~Pahlavi|pam~Pampanga|pap~Papiamento|pau~Palauan|pcd~Picard|pcm~Nigerian Pidgin|pdc~Pennsylvania German|pdt~Plautdietsch|peo~Old Persian|pfl~Palatine German|phn~Phoenician|pi~Pali|pis~Pijin|pl~Polish|pms~Piedmontese|pnt~Pontic|pon~Pohnpeian|pqm~Wolastoqey|prg~Prussian|pro~Old Provençal|ps~Pashto|pt~Portuguese|qu~Quechua|quc~Kʼicheʼ|qug~Chimborazo Highland Quichua|raj~Rajasthani|rap~Rapanui|rar~Rarotongan|rej~Rejang|rgn~Romagnol|rhg~Rohingya|rif~Riffian|rm~Romansh|rn~Rundi|ro~Romanian|rof~Rombo|rom~Romany|rtm~Rotuman|ru~Russian|rue~Rusyn|rug~Roviana|rup~Aromanian|rw~Kinyarwanda|rwk~Rwa|sa~Sanskrit|sad~Sandawe|sah~Sakha|sam~Samaritan Aramaic|saq~Samburu|sas~Sasak|sat~Santali|saz~Saurashtra|sba~Ngambay|sbp~Sangu|sc~Sardinian|scn~Sicilian|sco~Scots|sd~Sindhi|sdc~Sassarese Sardinian|sdh~Southern Kurdish|se~North Sámi|see~Seneca|seh~Sena|sei~Seri|sel~Selkup|ses~Koyraboro Senni|sg~Sango|sga~Old Irish|sgs~Samogitian|sh~Serbo-Croatian|shi~Tachelhit|shn~Shan|shu~Chadian Arabic|si~Sinhala|sid~Sidamo|sjd~Kildin Sámi|sje~Pite Sámi|sju~Ume Sámi|sk~Slovak|sl~Slovenian|slh~Southern Lushootseed|sli~Lower Silesian|sly~Selayar|sm~Samoan|sma~South Sámi|smj~Lule Sami|smn~Inari Sami|sms~Skolt Sami|sn~Shona|snk~Soninke|so~Somali|sog~Sogdien|sq~Albanian|sr~Serbian|srn~Sranan Tongo|srr~Serer|ss~Swati|ssy~Saho|st~Southern Sotho|stq~Saterland Frisian|str~North Straits Salish|su~Sundanese|suk~Sukuma|sus~Susu|sux~Sumerian|sv~Swedish|sw~Swahili|swb~Comorian|syc~Classical Syriac|syr~Assyrian|szl~Silesian|ta~Tamil|tce~Southern Tutchone|tcy~Tulu|te~Telugu|tem~Timne|teo~Teso|ter~Tereno|tet~Tetum|tg~Tajik|tgx~Tagish|th~Thai|tht~Tahltan|ti~Tigrinya|tig~Tigre|tiv~Tiv|tk~Turkmen|tkl~Tokelau|tkr~Tsakhur|tl~Tagalog|tlh~Klingon|tli~Tlingit|tly~Talysh|tmh~Tamashek|tn~Tswana|to~Tongan|tog~Nyasa Tonga|tok~Toki Pona|tpi~Tok Pisin|tr~Turkish|tru~Turoyo|trv~Taroko|trw~Torwali|ts~Tsonga|tsd~Tsakonian|tsi~Tsimshian|tt~Tatar|ttm~Northern Tutchone|ttt~Muslim Tat|tum~Tumbuka|tvl~Tuvalu|tw~Twi|twq~Tasawaq|ty~Tahitian|tyv~Tuvinian|tzm~Central Atlas Tamazight|udm~Udmurt|ug~Uyghur|uga~Ugaritic|uk~Ukrainian|umb~Umbundu|und~Unknown language|ur~Urdu|uz~Uzbek|vai~Vai|ve~Venda|vec~Venetian|vep~Veps|vi~Vietnamese|vls~West Flemish|vmf~Main-Franconian|vmw~Makhuwa|vo~Volapük|vot~Votic|vro~Võro|vun~Vunjo|wa~Walloon|wae~Walser|wal~Wolaytta|war~Waray|was~Washo|wbp~Warlpiri|wo~Wolof|wuu~Shanghainese|xal~Kalmyk|xh~Xhosa|xmf~Mingrelian|xnr~Kangri|xog~Soga|yao~Yao|yap~Yapese|yav~Yangben|ybb~Yemba|yi~Yiddish|yo~Yoruba|yrl~Nheengatu|yue~Cantonese|za~Zhuang|zap~Zapotec|zbl~Blissymbols|zea~Zeelandic|zen~Zenaga|zgh~Tamazight, Standard Moroccan|zh~Chinese|zh_Hans~Chinese, Simplified|zh_Hant~Chinese, Traditional|zu~Zulu|zun~Zuni|zxx~No linguistic content|zza~Zaza
        Nr=001~world|150~Europe|419~Latin America|AC~Ascension Island|AD~Andorra|AE~United Arab Emirates|AF~Afghanistan|AG~Antigua & Barbuda|AI~Anguilla|AL~Albania|AM~Armenia|AO~Angola|AQ~Antarctica|AR~Argentina|AS~American Samoa|AT~Austria|AU~Australia|AW~Aruba|AX~Åland Islands|AZ~Azerbaijan|BA~Bosnia & Herzegovina|BB~Barbados|BD~Bangladesh|BE~Belgium|BF~Burkina Faso|BG~Bulgaria|BH~Bahrain|BI~Burundi|BJ~Benin|BL~St. Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivia|BQ~Caribbean Netherlands|BR~Brazil|BS~Bahamas|BT~Bhutan|BV~Bouvet Island|BW~Botswana|BY~Belarus|BZ~Belize|CA~Canada|CC~Cocos (Keeling) Islands|CD~Congo - Kinshasa|CF~Central African Republic|CG~Congo - Brazzaville|CH~Switzerland|CI~Côte d’Ivoire|CK~Cook Islands|CL~Chile|CM~Cameroon|CN~China mainland|CO~Colombia|CP~Clipperton Island|CQ~Sark|CR~Costa Rica|CU~Cuba|CV~Cape Verde|CW~Curaçao|CX~Christmas Island|CY~Cyprus|CZ~Czechia|DE~Germany|DG~Diego Garcia|DJ~Djibouti|DK~Denmark|DM~Dominica|DO~Dominican Republic|DZ~Algeria|EA~Ceuta & Melilla|EC~Ecuador|EE~Estonia|EG~Egypt|EH~Western Sahara|ER~Eritrea|ES~Spain|ET~Ethiopia|EU~European Union|EZ~Eurozone|FI~Finland|FJ~Fiji|FK~Falkland Islands|FM~Micronesia|FO~Faroe Islands|FR~France|GA~Gabon|GB~United Kingdom|GD~Grenada|GE~Georgia|GF~French Guiana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Greenland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Equatorial Guinea|GR~Greece|GS~So. Georgia & So. Sandwich Isl.|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hong Kong|HM~Heard & McDonald Islands|HN~Honduras|HR~Croatia|HT~Haiti|HU~Hungary|IC~Canary Islands|ID~Indonesia|IE~Ireland|IL~Israel|IM~Isle of Man|IN~India|IO~Chagos Archipelago|IQ~Iraq|IR~Iran|IS~Iceland|IT~Italy|JE~Jersey|JM~Jamaica|JO~Jordan|JP~Japan|KE~Kenya|KG~Kyrgyzstan|KH~Cambodia|KI~Kiribati|KM~Comoros|KN~St. Kitts & Nevis|KP~North Korea|KR~South Korea|KW~Kuwait|KY~Cayman Islands|KZ~Kazakhstan|LA~Laos|LB~Lebanon|LC~St. Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lithuania|LU~Luxembourg|LV~Latvia|LY~Libya|MA~Morocco|MC~Monaco|MD~Moldova|ME~Montenegro|MF~St. Martin|MG~Madagascar|MH~Marshall Islands|MK~North Macedonia|ML~Mali|MM~Myanmar (Burma)|MN~Mongolia|MO~Macao|MP~Northern Mariana Islands|MQ~Martinique|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Maldives|MW~Malawi|MX~Mexico|MY~Malaysia|MZ~Mozambique|NA~Namibia|NC~New Caledonia|NE~Niger|NF~Norfolk Island|NG~Nigeria|NI~Nicaragua|NL~Netherlands|NO~Norway|NP~Nepal|NR~Nauru|NU~Niue|NZ~New Zealand|OM~Oman|PA~Panama|PE~Peru|PF~French Polynesia|PG~Papua New Guinea|PH~Philippines|PK~Pakistan|PL~Poland|PM~St. Pierre & Miquelon|PN~Pitcairn Islands|PR~Puerto Rico|PS~Palestinian Territories|PT~Portugal|PW~Palau|PY~Paraguay|QA~Qatar|QO~Outlying Oceania|RE~Réunion|RO~Romania|RS~Serbia|RU~Russia|RW~Rwanda|SA~Saudi Arabia|SB~Solomon Islands|SC~Seychelles|SD~Sudan|SE~Sweden|SG~Singapore|SH~St. Helena|SI~Slovenia|SJ~Svalbard & Jan Mayen|SK~Slovakia|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~South Sudan|ST~São Tomé & Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syria|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks & Caicos Islands|TD~Chad|TF~French Southern Territories|TG~Togo|TH~Thailand|TJ~Tajikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkmenistan|TN~Tunisia|TO~Tonga|TR~Türkiye|TT~Trinidad & Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzania|UA~Ukraine|UG~Uganda|UM~U.S. Outlying Islands|UN~United Nations|US~United States|UY~Uruguay|UZ~Uzbekistan|VA~Vatican City|VC~St. Vincent & Grenadines|VE~Venezuela|VG~British Virgin Islands|VI~U.S. Virgin Islands|VN~Vietnam|VU~Vanuatu|WF~Wallis & Futuna|WS~Samoa|XA~Pseudo-Accents|XB~Pseudo-Bidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~South Africa|ZM~Zambia|ZW~Zimbabwe|ZZ~Unknown Region
        Nc=ADP~Andorran Peseta|AED~United Arab Emirates Dirham|AFA~Afghan Afghani (1927–2002)|AFN~Afghan Afghani|ALK~Albanian Lek (1946–1965)|ALL~Albanian Lek|AMD~Armenian Dram|ANG~Netherlands Antillean Guilder|AOA~Angolan Kwanza|AOK~Angolan Kwanza (1977–1991)|AON~Angolan New Kwanza (1990–2000)|AOR~Angolan Readjusted Kwanza (1995–1999)|ARA~Argentine Austral|ARL~Argentine Peso Ley (1970–1983)|ARM~Argentine Peso (1881–1970)|ARP~Argentine Peso (1983–1985)|ARS~Argentine Peso|ATS~Austrian Schilling|AUD~Australian Dollar|AWG~Aruban Florin|AZM~Azerbaijani Manat (1993–2006)|AZN~Azerbaijani Manat|BAD~Bosnia-Herzegovina Dinar (1992–1994)|BAM~Bosnia-Herzegovina Convertible Mark|BAN~Bosnia-Herzegovina New Dinar (1994–1997)|BBD~Barbadian Dollar|BDT~Bangladeshi Taka|BEC~Belgian Franc (convertible)|BEF~Belgian Franc|BEL~Belgian Franc (financial)|BGL~Bulgarian Hard Lev|BGM~Bulgarian Socialist Lev|BGN~Bulgarian Lev|BGO~Bulgarian Lev (1879–1952)|BHD~Bahraini Dinar|BIF~Burundian Franc|BMD~Bermudan Dollar|BND~Brunei Dollar|BOB~Bolivian Boliviano|BOL~Bolivian Boliviano (1863–1963)|BOP~Bolivian Peso|BOV~Bolivian Mvdol|BRB~Brazilian New Cruzeiro (1967–1986)|BRC~Brazilian Cruzado (1986–1989)|BRE~Brazilian Cruzeiro (1990–1993)|BRL~Brazilian Real|BRN~Brazilian New Cruzado (1989–1990)|BRR~Brazilian Cruzeiro (1993–1994)|BRZ~Brazilian Cruzeiro (1942–1967)|BSD~Bahamian Dollar|BTN~Bhutanese Ngultrum|BUK~Burmese Kyat|BWP~Botswanan Pula|BYB~Belarusian Ruble (1994–1999)|BYN~Belarusian Ruble|BYR~Belarusian Ruble (2000–2016)|BZD~Belize Dollar|CAD~Canadian Dollar|CDF~Congolese Franc|CHE~WIR Euro|CHF~Swiss Franc|CHW~WIR Franc|CLE~Chilean Escudo|CLF~Chilean Unit of Account (UF)|CLP~Chilean Peso|CNH~Chinese Yuan (offshore)|CNX~Chinese People’s Bank Dollar|CNY~Chinese Yuan|COP~Colombian Peso|COU~Colombian Real Value Unit|CRC~Costa Rican Colón|CSD~Serbian Dinar (2002–2006)|CSK~Czechoslovak Hard Koruna|CUC~Cuban Convertible Peso|CUP~Cuban Peso|CVE~Cape Verdean Escudo|CYP~Cypriot Pound|CZK~Czech Koruna|DDM~East German Mark|DEM~German Mark|DJF~Djiboutian Franc|DKK~Danish Krone|DOP~Dominican Peso|DZD~Algerian Dinar|ECS~Ecuadorian Sucre|ECV~Ecuadorian Unit of Constant Value|EEK~Estonian Kroon|EGP~Egyptian Pound|ERN~Eritrean Nakfa|ESA~Spanish Peseta (A account)|ESB~Spanish Peseta (convertible account)|ESP~Spanish Peseta|ETB~Ethiopian Birr|EUR~Euro|FIM~Finnish Markka|FJD~Fijian Dollar|FKP~Falkland Islands Pound|FRF~French Franc|GBP~British Pound|GEK~Georgian Kupon Larit|GEL~Georgian Lari|GHC~Ghanaian Cedi (1979–2007)|GHS~Ghanaian Cedi|GIP~Gibraltar Pound|GMD~Gambian Dalasi|GNF~Guinean Franc|GNS~Guinean Syli|GQE~Equatorial Guinean Ekwele|GRD~Greek Drachma|GTQ~Guatemalan Quetzal|GWE~Portuguese Guinea Escudo|GWP~Guinea-Bissau Peso|GYD~Guyanaese Dollar|HKD~Hong Kong Dollar|HNL~Honduran Lempira|HRD~Croatian Dinar|HRK~Croatian Kuna|HTG~Haitian Gourde|HUF~Hungarian Forint|IDR~Indonesian Rupiah|IEP~Irish Pound|ILP~Israeli Pound|ILR~Israeli Shekel (1980–1985)|ILS~Israeli New Shekel|INR~Indian Rupee|IQD~Iraqi Dinar|IRR~Iranian Rial|ISJ~Icelandic Króna (1918–1981)|ISK~Icelandic Króna|ITL~Italian Lira|JMD~Jamaican Dollar|JOD~Jordanian Dinar|JPY~Japanese Yen|KES~Kenyan Shilling|KGS~Kyrgystani Som|KHR~Cambodian Riel|KMF~Comorian Franc|KPW~North Korean Won|KRH~South Korean Hwan (1953–1962)|KRO~South Korean Won (1945–1953)|KRW~South Korean Won|KWD~Kuwaiti Dinar|KYD~Cayman Islands Dollar|KZT~Kazakhstani Tenge|LAK~Laotian Kip|LBP~Lebanese Pound|LKR~Sri Lankan Rupee|LRD~Liberian Dollar|LSL~Lesotho Loti|LTL~Lithuanian Litas|LTT~Lithuanian Talonas|LUC~Luxembourgian Convertible Franc|LUF~Luxembourgian Franc|LUL~Luxembourg Financial Franc|LVL~Latvian Lats|LVR~Latvian Ruble|LYD~Libyan Dinar|MAD~Moroccan Dirham|MAF~Moroccan Franc|MCF~Monegasque Franc|MDC~Moldovan Cupon|MDL~Moldovan Leu|MGA~Malagasy Ariary|MGF~Malagasy Franc|MKD~Macedonian Denar|MKN~Macedonian Denar (1992–1993)|MLF~Malian Franc|MMK~Myanmar Kyat|MNT~Mongolian Tugrik|MOP~Macanese Pataca|MRO~Mauritanian Ouguiya (1973–2017)|MRU~Mauritanian Ouguiya|MTL~Maltese Lira|MTP~Maltese Pound|MUR~Mauritian Rupee|MVP~Maldivian Rupee (1947–1981)|MVR~Maldivian Rufiyaa|MWK~Malawian Kwacha|MXN~Mexican Peso|MXP~Mexican Silver Peso (1861–1992)|MXV~Mexican Investment Unit|MYR~Malaysian Ringgit|MZE~Mozambican Escudo|MZM~Mozambican Metical (1980–2006)|MZN~Mozambican Metical|NAD~Namibian Dollar|NGN~Nigerian Naira|NIC~Nicaraguan Córdoba (1988–1991)|NIO~Nicaraguan Córdoba|NLG~Dutch Guilder|NOK~Norwegian Krone|NPR~Nepalese Rupee|NZD~New Zealand Dollar|OMR~Omani Rial|PAB~Panamanian Balboa|PEI~Peruvian Inti|PEN~Peruvian Sol|PES~Peruvian Sol (1863–1965)|PGK~Papua New Guinean Kina|PHP~Philippine Peso|PKR~Pakistani Rupee|PLN~Polish Zloty|PLZ~Polish Zloty (1950–1995)|PTE~Portuguese Escudo|PYG~Paraguayan Guarani|QAR~Qatari Riyal|RHD~Rhodesian Dollar|ROL~Romanian Leu (1952–2006)|RON~Romanian Leu|RSD~Serbian Dinar|RUB~Russian Ruble|RUR~Russian Ruble (1991–1998)|RWF~Rwandan Franc|SAR~Saudi Riyal|SBD~Solomon Islands Dollar|SCR~Seychellois Rupee|SDD~Sudanese Dinar (1992–2007)|SDG~Sudanese Pound|SDP~Sudanese Pound (1957–1998)|SEK~Swedish Krona|SGD~Singapore Dollar|SHP~St. Helena Pound|SIT~Slovenian Tolar|SKK~Slovak Koruna|SLE~Sierra Leonean Leone|SLL~Sierra Leonean Leone (1964—2022)|SOS~Somali Shilling|SRD~Surinamese Dollar|SRG~Surinamese Guilder|SSP~South Sudanese Pound|STD~São Tomé & Príncipe Dobra (1977–2017)|STN~São Tomé & Príncipe Dobra|SUR~Soviet Rouble|SVC~Salvadoran Colón|SYP~Syrian Pound|SZL~Swazi Lilangeni|THB~Thai Baht|TJR~Tajikistani Ruble|TJS~Tajikistani Somoni|TMM~Turkmenistani Manat (1993–2009)|TMT~Turkmenistani Manat|TND~Tunisian Dinar|TOP~Tongan Paʻanga|TPE~Timorese Escudo|TRL~Turkish Lira (1922–2005)|TRY~Turkish Lira|TTD~Trinidad & Tobago Dollar|TWD~New Taiwan Dollar|TZS~Tanzanian Shilling|UAH~Ukrainian Hryvnia|UAK~Ukrainian Karbovanets|UGS~Ugandan Shilling (1966–1987)|UGX~Ugandan Shilling|USD~US Dollar|USN~US Dollar (Next day)|USS~US Dollar (Same day)|UYI~Uruguayan Peso (Indexed Units)|UYP~Uruguayan Peso (1975–1993)|UYU~Uruguayan Peso|UYW~Uruguayan Nominal Wage Index Unit|UZS~Uzbekistani Som|VEB~Venezuelan Bolívar (1871–2008)|VED~Bolívar Soberano|VEF~Venezuelan Bolívar (2008–2018)|VES~Venezuelan Bolívar|VND~Vietnamese Dong|VNN~Vietnamese Dong (1978–1985)|VUV~Vanuatu Vatu|WST~Samoan Tala|XAF~Central African CFA Franc|XAG~Silver|XAU~Gold|XBA~European Composite Unit|XBB~European Monetary Unit|XBC~European Unit of Account (XBC)|XBD~European Unit of Account (XBD)|XCD~East Caribbean Dollar|XCG~Caribbean guilder|XDR~Special Drawing Rights|XEU~European Currency Unit|XFO~French Gold Franc|XFU~French UIC-Franc|XOF~West African CFA Franc|XPD~Palladium|XPF~CFP Franc|XPT~Platinum|XRE~RINET Funds|XSU~Sucre|XTS~Testing Currency Code|XUA~ADB Unit of Account|XXX~Unknown Currency|YDD~Yemeni Dinar|YER~Yemeni Rial|YUD~Yugoslavian Hard Dinar (1966–1990)|YUM~Yugoslavian New Dinar (1994–2002)|YUN~Yugoslavian Convertible Dinar (1990–1992)|YUR~Yugoslavian Reformed Dinar (1992–1993)|ZAL~South African Rand (financial)|ZAR~South African Rand|ZMK~Zambian Kwacha (1968–2012)|ZMW~Zambian Kwacha|ZRN~Zairean New Zaire (1993–1998)|ZRZ~Zairean Zaire (1971–1993)|ZWD~Zimbabwean Dollar (1980–2008)|ZWG~Zimbabwean Gold|ZWL~Zimbabwean Dollar (2009–2024)|ZWR~Zimbabwean Dollar (2008)
        cXXX=¤|¤|Unknown Currency
        Nv=Computer
        Ns=Latn~Latin|Cyrl~Cyrillic|Arab~Arabic|Hans~Simplified Han|Hant~Traditional Han|Jpan~Japanese|Kore~Korean|Grek~Greek|Hebr~Hebrew|Deva~Devanagari|Thai~Thai
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let en_001 = #"""
        <en
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        rsyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yr|-one~{0} yr ago|-other~{0} yr ago
        rnyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yr|-one~{0} yr ago|-other~{0} yr ago
        rsmonth=-1~last mo|0~this mo|1~next mo|+one~in {0} mo|+other~in {0} mo|-one~{0} mo ago|-other~{0} mo ago
        rnmonth=-1~last mo|0~this mo|1~next mo|+one~in {0} mo|+other~in {0} mo|-one~{0} mo ago|-other~{0} mo ago
        rsweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wk|-one~{0} wk ago|-other~{0} wk ago
        rnweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wk|-one~{0} wk ago|-other~{0} wk ago
        rnday=-1~yesterday|0~today|1~tomorrow|+one~in {0} day|+other~in {0} days|-one~{0} day ago|-other~{0} days ago
        rshour=0~this hour|+one~in {0} hr|+other~in {0} hr|-one~{0} hr ago|-other~{0} hr ago
        rnhour=0~this hour|+one~in {0} hr|+other~in {0} hr|-one~{0} hr ago|-other~{0} hr ago
        rsminute=0~this minute|+one~in {0} min|+other~in {0} min|-one~{0} min ago|-other~{0} min ago
        rnminute=0~this minute|+one~in {0} min|+other~in {0} min|-one~{0} min ago|-other~{0} min ago
        rssecond=0~now|+one~in {0} sec|+other~in {0} sec|-one~{0} sec ago|-other~{0} sec ago
        rnsecond=0~now|+one~in {0} sec|+other~in {0} sec|-one~{0} sec ago|-other~{0} sec ago
        rsquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtr|-one~{0} qtr ago|-other~{0} qtr ago
        rnquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtr|-one~{0} qtr ago|-other~{0} qtr ago
        ushour=one~{0} hr|other~{0} hrs
        ussecond=one~{0} sec|other~{0} secs
        las={0} and {1}|{0}, {1}|{0}, {1}|{0} and {1}
        low={0} or {1}|{0}, {1}|{0}, {1}|{0} or {1}
        los={0} or {1}|{0}, {1}|{0}, {1}|{0} or {1}
        lon={0} or {1}|{0}, {1}|{0}, {1}|{0} or {1}
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cJPY=JP¥|¥|Japanese Yen|Japanese yen
        cRUB=RUB|₽|Russian Rouble|one~Russian rouble;other~Russian roubles
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        Nl=aa~Afar|af~Afrikaans|am~Amharic|ar~Arabic|as~Assamese|az~Azerbaijani|be~Belarusian|bg~Bulgarian|bn~Bangla|bo~Tibetan|bs~Bosnian|ca~Catalan|cs~Czech|cy~Welsh|da~Danish|de~German|el~Greek|en~English|eo~Esperanto|es~Spanish|et~Estonian|eu~Basque|fa~Persian|fi~Finnish|fil~Filipino|fr~French|ga~Irish|gl~Galician|gu~Gujarati|he~Hebrew|hi~Hindi|hr~Croatian|hu~Hungarian|hy~Armenian|id~Indonesian|is~Icelandic|it~Italian|ja~Japanese|jv~Javanese|ka~Georgian|kk~Kazakh|km~Khmer|kn~Kannada|ko~Korean|ku~Kurdish|ky~Kyrgyz|la~Latin|lb~Luxembourgish|lo~Lao|lt~Lithuanian|lv~Latvian|mg~Malagasy|mi~Māori|mk~Macedonian|ml~Malayalam|mn~Mongolian|mr~Marathi|ms~Malay|mt~Maltese|my~Burmese|nb~Norwegian Bokmål|ne~Nepali|nl~Dutch|nn~Norwegian Nynorsk|no~Norwegian|or~Odia|pa~Punjabi|pl~Polish|ps~Pashto|pt~Portuguese|qu~Quechua|ro~Romanian|ru~Russian|rw~Kinyarwanda|sa~Sanskrit|sd~Sindhi|si~Sinhala|sk~Slovak|sl~Slovenian|so~Somali|sq~Albanian|sr~Serbian|su~Sundanese|sv~Swedish|sw~Swahili|ta~Tamil|te~Telugu|tg~Tajik|th~Thai|tk~Turkmen|tl~Tagalog|tr~Turkish|tt~Tatar|ug~Uyghur|uk~Ukrainian|ur~Urdu|uz~Uzbek|vi~Vietnamese|wo~Wolof|xh~Xhosa|yi~Yiddish|yo~Yoruba|yue~Cantonese|zh~Chinese|zh_Hans~Chinese, Simplified|zh_Hant~Chinese, Traditional|zu~Zulu
        Nr=001~world|150~Europe|419~Latin America|AC~Ascension Island|AD~Andorra|AE~United Arab Emirates|AF~Afghanistan|AG~Antigua & Barbuda|AI~Anguilla|AL~Albania|AM~Armenia|AO~Angola|AQ~Antarctica|AR~Argentina|AS~American Samoa|AT~Austria|AU~Australia|AW~Aruba|AX~Åland Islands|AZ~Azerbaijan|BA~Bosnia & Herzegovina|BB~Barbados|BD~Bangladesh|BE~Belgium|BF~Burkina Faso|BG~Bulgaria|BH~Bahrain|BI~Burundi|BJ~Benin|BL~St Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivia|BQ~Caribbean Netherlands|BR~Brazil|BS~Bahamas|BT~Bhutan|BV~Bouvet Island|BW~Botswana|BY~Belarus|BZ~Belize|CA~Canada|CC~Cocos (Keeling) Islands|CD~Congo - Kinshasa|CF~Central African Republic|CG~Congo - Brazzaville|CH~Switzerland|CI~Côte d’Ivoire|CK~Cook Islands|CL~Chile|CM~Cameroon|CN~China mainland|CO~Colombia|CP~Clipperton Island|CQ~Sark|CR~Costa Rica|CU~Cuba|CV~Cape Verde|CW~Curaçao|CX~Christmas Island|CY~Cyprus|CZ~Czechia|DE~Germany|DG~Diego Garcia|DJ~Djibouti|DK~Denmark|DM~Dominica|DO~Dominican Republic|DZ~Algeria|EA~Ceuta & Melilla|EC~Ecuador|EE~Estonia|EG~Egypt|EH~Western Sahara|ER~Eritrea|ES~Spain|ET~Ethiopia|EU~European Union|EZ~Eurozone|FI~Finland|FJ~Fiji|FK~Falkland Islands|FM~Micronesia|FO~Faroe Islands|FR~France|GA~Gabon|GB~United Kingdom|GD~Grenada|GE~Georgia|GF~French Guiana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Greenland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Equatorial Guinea|GR~Greece|GS~So. Georgia & So. Sandwich Isl.|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hong Kong|HM~Heard & McDonald Islands|HN~Honduras|HR~Croatia|HT~Haiti|HU~Hungary|IC~Canary Islands|ID~Indonesia|IE~Ireland|IL~Israel|IM~Isle of Man|IN~India|IO~Chagos Archipelago|IQ~Iraq|IR~Iran|IS~Iceland|IT~Italy|JE~Jersey|JM~Jamaica|JO~Jordan|JP~Japan|KE~Kenya|KG~Kyrgyzstan|KH~Cambodia|KI~Kiribati|KM~Comoros|KN~St Kitts & Nevis|KP~North Korea|KR~South Korea|KW~Kuwait|KY~Cayman Islands|KZ~Kazakhstan|LA~Laos|LB~Lebanon|LC~St Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lithuania|LU~Luxembourg|LV~Latvia|LY~Libya|MA~Morocco|MC~Monaco|MD~Moldova|ME~Montenegro|MF~St Martin|MG~Madagascar|MH~Marshall Islands|MK~North Macedonia|ML~Mali|MM~Myanmar (Burma)|MN~Mongolia|MO~Macao|MP~Northern Mariana Islands|MQ~Martinique|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Maldives|MW~Malawi|MX~Mexico|MY~Malaysia|MZ~Mozambique|NA~Namibia|NC~New Caledonia|NE~Niger|NF~Norfolk Island|NG~Nigeria|NI~Nicaragua|NL~Netherlands|NO~Norway|NP~Nepal|NR~Nauru|NU~Niue|NZ~New Zealand|OM~Oman|PA~Panama|PE~Peru|PF~French Polynesia|PG~Papua New Guinea|PH~Philippines|PK~Pakistan|PL~Poland|PM~St Pierre & Miquelon|PN~Pitcairn Islands|PR~Puerto Rico|PS~Palestinian Territories|PT~Portugal|PW~Palau|PY~Paraguay|QA~Qatar|QO~Outlying Oceania|RE~Réunion|RO~Romania|RS~Serbia|RU~Russia|RW~Rwanda|SA~Saudi Arabia|SB~Solomon Islands|SC~Seychelles|SD~Sudan|SE~Sweden|SG~Singapore|SH~St Helena|SI~Slovenia|SJ~Svalbard & Jan Mayen|SK~Slovakia|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~South Sudan|ST~São Tomé & Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syria|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks & Caicos Islands|TD~Chad|TF~French Southern Territories|TG~Togo|TH~Thailand|TJ~Tajikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkmenistan|TN~Tunisia|TO~Tonga|TR~Türkiye|TT~Trinidad & Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzania|UA~Ukraine|UG~Uganda|UM~US Outlying Islands|UN~United Nations|US~United States|UY~Uruguay|UZ~Uzbekistan|VA~Vatican City|VC~St Vincent & the Grenadines|VE~Venezuela|VG~British Virgin Islands|VI~US Virgin Islands|VN~Vietnam|VU~Vanuatu|WF~Wallis & Futuna|WS~Samoa|XA~Pseudo-Accents|XB~Pseudo-Bidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~South Africa|ZM~Zambia|ZW~Zimbabwe|ZZ~Unknown Region
        """#
    private static let en_GB = #"""
        <en_001
        ks=0k|00k|000k|0m|00m|000m|0bn|00bn|000bn|0tn|00tn|000tn
        aw=am|pm
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|EMMMMd~E d MMMM|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~dd/MM/y G|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E dd/MM|MMM~LLL|MMMEEEEd~EEEE d MMM|MMMEd~E d MMM|MMMMEEEEd~EEEE d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEEEEd~EEEE, d MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMMEEEEd~EEEE, d MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        law={0} and {1}|{0}, {1}|{0}, {1}|{0} and {1}
        zEurope_Western=Western European Time|Western European Standard Time|Western European Summer Time|WET|WET|WEST
        zEurope_Central=Central European Time|Central European Standard Time|Central European Summer Time|CET|CET|CEST
        zEurope_Eastern=Eastern European Time|Eastern European Standard Time|Eastern European Summer Time|EET|EET|EEST
        zGulf=|Gulf Standard Time|||GST|
        zOwn=Coordinated Universal Time|British Summer Time|Irish Standard Time|BST
        """#
    private static let en_AU = #"""
        <en_001
        n=.|,|%|+|-|e|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        cn=Su|M|Tu|W|Th|F|Sa
        Es=Su|Mon|Tu|Wed|Th|Fri|Sat
        cs=Su|Mo|Tu|We|Th|Fr|Sa
        Bw=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~midday
        Ba=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~midday
        Bn=afternoon1~in the afternoon|evening1~in the evening|morning1~in the morning|night1~at night|noon~midday
        aw=am|pm
        an=am|pm
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d/M/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE d MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEEEEd~EEEE d MMM|MMMEd~E, d MMM|MMMMEEEEd~EEEE d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEEEEd~EEEE d MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMMEEEEd~EEEE d MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        rsyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yrs|-one~{0} yr ago|-other~{0} yrs ago
        rnyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yrs|-one~{0} yr ago|-other~{0} yrs ago
        rsweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wks|-one~{0} wk ago|-other~{0} wks ago
        rnweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wks|-one~{0} wk ago|-other~{0} wks ago
        rshour=0~this hour|+one~in {0} hr|+other~in {0} hrs|-one~{0} hr ago|-other~{0} hrs ago
        rnhour=0~this hour|+one~in {0} hr|+other~in {0} hrs|-one~{0} hr ago|-other~{0} hrs ago
        rsminute=0~this minute|+one~in {0} min|+other~in {0} mins|-one~{0} min ago|-other~{0} mins ago
        rnminute=0~this minute|+one~in {0} min|+other~in {0} mins|-one~{0} min ago|-other~{0} mins ago
        rssecond=0~now|+one~in {0} sec|+other~in {0} secs|-one~{0} sec ago|-other~{0} secs ago
        rnsecond=0~now|+one~in {0} sec|+other~in {0} secs|-one~{0} sec ago|-other~{0} secs ago
        rsquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        rnquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        usmonth={0} m.
        usminute=one~{0} min|other~{0} min.
        ussecond={0} sec.
        cUSD=USD|$|US Dollar|one~US dollar;other~US dollars
        cEUR=EUR|€|Euro|one~euro;other~euros
        cGBP=GBP|£|British Pound|one~British pound;other~British pounds
        cJPY=JPY|¥|Japanese Yen|Japanese yen
        cBRL=BRL|R$|Brazilian Real|one~Brazilian real;other~Brazilian reals
        cCNY=CNY|¥|Chinese Yuan|Chinese yuan
        cINR=INR|₹|Indian Rupee|one~Indian rupee;other~Indian rupees
        cCAD=CAD|$|Canadian Dollar|one~Canadian dollar;other~Canadian dollars
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        cMXN=MXN|$|Mexican Peso|one~Mexican peso;other~Mexican pesos
        cKRW=KRW|₩|South Korean Won|South Korean won
        cSEK=SEK|Kr|Swedish Krona|one~Swedish krona;other~Swedish kronor
        cTRY=TRY|₺|Turkish Lira|one~Turkish lira;other~Turkish lire
        cILS=ILS|₪|Israeli Shekel|one~Israeli shekel;other~Israeli sheckles
        cNZD=NZD|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        cHKD=HKD|$|Hong Kong Dollar|one~Hong Kong dollar;other~Hong Kong dollars
        cTWD=TWD|$|New Taiwan Dollar|one~New Taiwan dollar;other~New Taiwan dollars
        cPHP=PHP|₱|Philippine Peso|one~Philippine peso;other~Philippine pesos
        cVND=VND|₫|Vietnamese Dong|one~Vietnamese dong;other~Vietnamese dongs
        cEGP=EGP|£|Egyptian Pound|one~Egyptian pound;other~Egyptian pounds
        zMoscow=Moscow Time|Moscow Standard Time|Moscow Daylight Time|||
        zGulf=|Gulf Standard Time|||Gulf ST|
        zChina=China Time|China Standard Time|China Summer Time|||
        zJapan=Japan Time|Japan Standard Time|Japan Summer Time|||
        zKorea=Korea Time|Korean Standard Time|Korean Summer Time|||
        zAustralia_Western=Australian Western Time|Australian Western Standard Time|Australian Western Daylight Time|AWT|AWST|AWDT
        zAustralia_Central=Australian Central Time|Australian Central Standard Time|Australian Central Daylight Time|ACT|ACST|ACDT
        zAustralia_Eastern=Australian Eastern Time|Australian Eastern Standard Time|Australian Eastern Daylight Time|AET|AEST|AEDT
        zLord_Howe=Lord Howe Time|Lord Howe Standard Time|Lord Howe Daylight Time|LHT|LHST|LHDT
        zNew_Zealand=New Zealand Time|New Zealand Standard Time|New Zealand Daylight Time|NZT|NZST|NZDT
        zAfrica_Eastern=|Eastern Africa Time||||
        Nl=aa~Afar|af~Afrikaans|am~Amharic|ar~Arabic|as~Assamese|az~Azerbaijani|be~Belarusian|bg~Bulgarian|bn~Bengali|bo~Tibetan|bs~Bosnian|ca~Catalan|cs~Czech|cy~Welsh|da~Danish|de~German|el~Greek|en~English|eo~Esperanto|es~Spanish|et~Estonian|eu~Basque|fa~Persian|fi~Finnish|fil~Filipino|fr~French|ga~Irish|gl~Galician|gu~Gujarati|he~Hebrew|hi~Hindi|hr~Croatian|hu~Hungarian|hy~Armenian|id~Indonesian|is~Icelandic|it~Italian|ja~Japanese|jv~Javanese|ka~Georgian|kk~Kazakh|km~Khmer|kn~Kannada|ko~Korean|ku~Kurdish|ky~Kyrgyz|la~Latin|lb~Luxembourgish|lo~Lao|lt~Lithuanian|lv~Latvian|mg~Malagasy|mi~Māori|mk~Macedonian|ml~Malayalam|mn~Mongolian|mr~Marathi|ms~Malay|mt~Maltese|my~Burmese|nb~Norwegian Bokmål|ne~Nepali|nl~Dutch|nn~Norwegian Nynorsk|no~Norwegian|or~Odia|pa~Punjabi|pl~Polish|ps~Pashto|pt~Portuguese|qu~Quechua|ro~Romanian|ru~Russian|rw~Kinyarwanda|sa~Sanskrit|sd~Sindhi|si~Sinhala|sk~Slovak|sl~Slovenian|so~Somali|sq~Albanian|sr~Serbian|su~Sundanese|sv~Swedish|sw~Swahili|ta~Tamil|te~Telugu|tg~Tajik|th~Thai|tk~Turkmen|tl~Tagalog|tr~Turkish|tt~Tatar|ug~Uyghur|uk~Ukrainian|ur~Urdu|uz~Uzbek|vi~Vietnamese|wo~Wolof|xh~Xhosa|yi~Yiddish|yo~Yoruba|yue~Cantonese|zh~Chinese|zh_Hans~Chinese, Simplified|zh_Hant~Chinese, Traditional|zu~Zulu
        Nr=001~World|150~Europe|419~Latin America|AC~Ascension Island|AD~Andorra|AE~United Arab Emirates|AF~Afghanistan|AG~Antigua & Barbuda|AI~Anguilla|AL~Albania|AM~Armenia|AO~Angola|AQ~Antarctica|AR~Argentina|AS~American Samoa|AT~Austria|AU~Australia|AW~Aruba|AX~Åland Islands|AZ~Azerbaijan|BA~Bosnia & Herzegovina|BB~Barbados|BD~Bangladesh|BE~Belgium|BF~Burkina Faso|BG~Bulgaria|BH~Bahrain|BI~Burundi|BJ~Benin|BL~St. Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivia|BQ~Caribbean Netherlands|BR~Brazil|BS~Bahamas|BT~Bhutan|BV~Bouvet Island|BW~Botswana|BY~Belarus|BZ~Belize|CA~Canada|CC~Cocos (Keeling) Islands|CD~Congo - Kinshasa|CF~Central African Republic|CG~Congo - Brazzaville|CH~Switzerland|CI~Côte d’Ivoire|CK~Cook Islands|CL~Chile|CM~Cameroon|CN~China mainland|CO~Colombia|CP~Clipperton Island|CQ~Sark|CR~Costa Rica|CU~Cuba|CV~Cape Verde|CW~Curaçao|CX~Christmas Island|CY~Cyprus|CZ~Czechia|DE~Germany|DG~Diego Garcia|DJ~Djibouti|DK~Denmark|DM~Dominica|DO~Dominican Republic|DZ~Algeria|EA~Ceuta & Melilla|EC~Ecuador|EE~Estonia|EG~Egypt|EH~Western Sahara|ER~Eritrea|ES~Spain|ET~Ethiopia|EU~European Union|EZ~Eurozone|FI~Finland|FJ~Fiji|FK~Falkland Islands|FM~Micronesia|FO~Faroe Islands|FR~France|GA~Gabon|GB~United Kingdom|GD~Grenada|GE~Georgia|GF~French Guiana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Greenland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Equatorial Guinea|GR~Greece|GS~So. Georgia & So. Sandwich Isl.|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hong Kong|HM~Heard & McDonald Islands|HN~Honduras|HR~Croatia|HT~Haiti|HU~Hungary|IC~Canary Islands|ID~Indonesia|IE~Ireland|IL~Israel|IM~Isle of Man|IN~India|IO~Chagos Archipelago|IQ~Iraq|IR~Iran|IS~Iceland|IT~Italy|JE~Jersey|JM~Jamaica|JO~Jordan|JP~Japan|KE~Kenya|KG~Kyrgyzstan|KH~Cambodia|KI~Kiribati|KM~Comoros|KN~St. Kitts & Nevis|KP~North Korea|KR~South Korea|KW~Kuwait|KY~Cayman Islands|KZ~Kazakhstan|LA~Laos|LB~Lebanon|LC~St. Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lithuania|LU~Luxembourg|LV~Latvia|LY~Libya|MA~Morocco|MC~Monaco|MD~Moldova|ME~Montenegro|MF~St. Martin|MG~Madagascar|MH~Marshall Islands|MK~North Macedonia|ML~Mali|MM~Myanmar (Burma)|MN~Mongolia|MO~Macao|MP~Northern Mariana Islands|MQ~Martinique|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Maldives|MW~Malawi|MX~Mexico|MY~Malaysia|MZ~Mozambique|NA~Namibia|NC~New Caledonia|NE~Niger|NF~Norfolk Island|NG~Nigeria|NI~Nicaragua|NL~Netherlands|NO~Norway|NP~Nepal|NR~Nauru|NU~Niue|NZ~New Zealand|OM~Oman|PA~Panama|PE~Peru|PF~French Polynesia|PG~Papua New Guinea|PH~Philippines|PK~Pakistan|PL~Poland|PM~St Pierre & Miquelon|PN~Pitcairn Islands|PR~Puerto Rico|PS~Palestinian Territories|PT~Portugal|PW~Palau|PY~Paraguay|QA~Qatar|QO~Outlying Oceania|RE~Réunion|RO~Romania|RS~Serbia|RU~Russia|RW~Rwanda|SA~Saudi Arabia|SB~Solomon Islands|SC~Seychelles|SD~Sudan|SE~Sweden|SG~Singapore|SH~St Helena|SI~Slovenia|SJ~Svalbard & Jan Mayen|SK~Slovakia|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~South Sudan|ST~São Tomé & Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syria|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks & Caicos Islands|TD~Chad|TF~French Southern Territories|TG~Togo|TH~Thailand|TJ~Tajikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkmenistan|TN~Tunisia|TO~Tonga|TR~Türkiye|TT~Trinidad & Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzania|UA~Ukraine|UG~Uganda|UM~US Outlying Islands|UN~United Nations|US~United States|UY~Uruguay|UZ~Uzbekistan|VA~Vatican City|VC~St. Vincent & Grenadines|VE~Venezuela|VG~British Virgin Islands|VI~US Virgin Islands|VN~Vietnam|VU~Vanuatu|WF~Wallis & Futuna|WS~Samoa|XA~Pseudo-Accents|XB~Pseudo-Bidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~South Africa|ZM~Zambia|ZW~Zimbabwe|ZZ~Unknown Region
        """#
    private static let en_CA = #"""
        <en
        Bn=afternoon1~aft|evening1~eve|morning1~mor|night1~night|noon~n
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, MMMM d, y|MMMM d, y|MMM d, y|y-MM-dd|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, MMM d, y G|GyMMMd~MMM d, y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, MM-dd|MMM~LLL|MMMEd~E, MMM d|MMMMd~MMMM d|MMMd~MMM d|MMdd~MM-dd|Md~MM-dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y-MM|yMEd~E, y-MM-dd|yMMM~MMM y|yMMMEd~E, MMM d, y|yMMMM~MMMM y|yMMMd~MMM d, y|yMd~y-MM-dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        rsyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yrs|-one~{0} yr ago|-other~{0} yrs ago
        rnyear=-1~last yr|0~this yr|1~next yr|+one~in {0} yr|+other~in {0} yrs|-one~{0} yr ago|-other~{0} yrs ago
        rsmonth=-1~last mo|0~this mo|1~next mo|+one~in {0} mo|+other~in {0} mos|-one~{0} mo ago|-other~{0} mos ago
        rnmonth=-1~last mo|0~this mo|1~next mo|+one~in {0} mo|+other~in {0} mos|-one~{0} mo ago|-other~{0} mos ago
        rsweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wks|-one~{0} wk ago|-other~{0} wks ago
        rnweek=-1~last wk|0~this wk|1~next wk|+one~in {0} wk|+other~in {0} wks|-one~{0} wk ago|-other~{0} wks ago
        rshour=0~this hour|+one~in {0} hr|+other~in {0} hrs|-one~{0} hr ago|-other~{0} hrs ago
        rnhour=0~this hour|+one~in {0} hr|+other~in {0} hrs|-one~{0} hr ago|-other~{0} hrs ago
        rsminute=0~this minute|+one~in {0} min|+other~in {0} mins|-one~{0} min ago|-other~{0} mins ago
        rnminute=0~this minute|+one~in {0} min|+other~in {0} mins|-one~{0} min ago|-other~{0} mins ago
        rssecond=0~now|+one~in {0} sec|+other~in {0} secs|-one~{0} sec ago|-other~{0} secs ago
        rnsecond=0~now|+one~in {0} sec|+other~in {0} secs|-one~{0} sec ago|-other~{0} secs ago
        rsquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        rnquarter=-1~last qtr.|0~this qtr.|1~next qtr.|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        usmonth=one~{0} mo|other~{0} mos
        ushour=one~{0} hr|other~{0} hrs
        usminute=one~{0} min|other~{0} mins
        unminute={0}min
        ussecond=one~{0} sec.|other~{0} secs.
        usmillisecond=one~{0} millisec|other~{0} millisecs
        usmicrosecond=one~{0} μsec|other~{0} μsecs
        usnanosecond=one~{0} nanosec|other~{0} nanosecs
        usbyte=one~{0} byte|other~{0} bytes
        law={0} and {1}|{0}, {1}|{0}, {1}|{0} and {1}
        las={0} and {1}|{0}, {1}|{0}, {1}|{0}, and {1}
        lan={0} and {1}|{0}, {1}|{0}, {1}|{0}, and {1}
        low={0} or {1}|{0}, {1}|{0}, {1}|{0} or {1}
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cJPY=JP¥|¥|Japanese Yen|Japanese yen
        cCAD=$|$|Canadian Dollar|one~Canadian dollar;other~Canadian dollars
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} Time|{0} Standard Time|{0} Daylight Saving Time
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Saving Time|ET|EST|EDT
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Saving Time|CT|CST|CDT
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Saving Time|AKT|AKST|AKDT
        zBrasilia=Brasilia Time|Brasilia Standard Time|Brasilia Summer Time|BRT||BRST
        zArgentina=Argentina Time|Argentina Standard Time|Argentina Summer Time|ART||
        zColombia=Colombia Time|Colombia Standard Time|Colombia Summer Time|||COST
        zGulf=|Gulf Standard Time|||Gulf Time|
        zIndia=|India Standard Time|||IST|
        zPakistan=Pakistan Time|Pakistan Standard Time|Pakistan Summer Time||PKT|
        zIndochina=|Indochina Time|||ICT|
        zAustralia_Western=Western Australia Time|Australian Western Standard Time|Australian Western Daylight Time||AWST|AWDT
        zAustralia_Eastern=Eastern Australia Time|Australian Eastern Standard Time|Australian Eastern Daylight Time|AET|AEST|AEDT
        Nl=aa~Afar|af~Afrikaans|am~Amharic|ar~Arabic|as~Assamese|az~Azerbaijani|be~Belarusian|bg~Bulgarian|bn~Bengali|bo~Tibetan|bs~Bosnian|ca~Catalan|cs~Czech|cy~Welsh|da~Danish|de~German|el~Greek|en~English|eo~Esperanto|es~Spanish|et~Estonian|eu~Basque|fa~Persian|fi~Finnish|fil~Filipino|fr~French|ga~Irish|gl~Galician|gu~Gujarati|he~Hebrew|hi~Hindi|hr~Croatian|hu~Hungarian|hy~Armenian|id~Indonesian|is~Icelandic|it~Italian|ja~Japanese|jv~Javanese|ka~Georgian|kk~Kazakh|km~Khmer|kn~Kannada|ko~Korean|ku~Kurdish|ky~Kyrgyz|la~Latin|lb~Luxembourgish|lo~Lao|lt~Lithuanian|lv~Latvian|mg~Malagasy|mi~Māori|mk~Macedonian|ml~Malayalam|mn~Mongolian|mr~Marathi|ms~Malay|mt~Maltese|my~Burmese|nb~Norwegian Bokmål|ne~Nepali|nl~Dutch|nn~Norwegian Nynorsk|no~Norwegian|or~Odia|pa~Punjabi|pl~Polish|ps~Pashto|pt~Portuguese|qu~Quechua|ro~Romanian|ru~Russian|rw~Kinyarwanda|sa~Sanskrit|sd~Sindhi|si~Sinhala|sk~Slovak|sl~Slovenian|so~Somali|sq~Albanian|sr~Serbian|su~Sundanese|sv~Swedish|sw~Swahili|ta~Tamil|te~Telugu|tg~Tajik|th~Thai|tk~Turkmen|tl~Tagalog|tr~Turkish|tt~Tatar|ug~Uyghur|uk~Ukrainian|ur~Urdu|uz~Uzbek|vi~Vietnamese|wo~Wolof|xh~Xhosa|yi~Yiddish|yo~Yoruba|yue~Cantonese|zh~Chinese|zh_Hans~Chinese, Simplified|zh_Hant~Chinese, Traditional|zu~Zulu
        Nr=001~world|150~Europe|419~Latin America|AC~Ascension Island|AD~Andorra|AE~United Arab Emirates|AF~Afghanistan|AG~Antigua and Barbuda|AI~Anguilla|AL~Albania|AM~Armenia|AO~Angola|AQ~Antarctica|AR~Argentina|AS~American Samoa|AT~Austria|AU~Australia|AW~Aruba|AX~Åland Islands|AZ~Azerbaijan|BA~Bosnia and Herzegovina|BB~Barbados|BD~Bangladesh|BE~Belgium|BF~Burkina Faso|BG~Bulgaria|BH~Bahrain|BI~Burundi|BJ~Benin|BL~Saint-Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivia|BQ~Caribbean Netherlands|BR~Brazil|BS~Bahamas|BT~Bhutan|BV~Bouvet Island|BW~Botswana|BY~Belarus|BZ~Belize|CA~Canada|CC~Cocos (Keeling) Islands|CD~Congo - Kinshasa|CF~Central African Republic|CG~Congo - Brazzaville|CH~Switzerland|CI~Côte d’Ivoire|CK~Cook Islands|CL~Chile|CM~Cameroon|CN~China mainland|CO~Colombia|CP~Clipperton Island|CQ~Sark|CR~Costa Rica|CU~Cuba|CV~Cape Verde|CW~Curaçao|CX~Christmas Island|CY~Cyprus|CZ~Czechia|DE~Germany|DG~Diego Garcia|DJ~Djibouti|DK~Denmark|DM~Dominica|DO~Dominican Republic|DZ~Algeria|EA~Ceuta and Melilla|EC~Ecuador|EE~Estonia|EG~Egypt|EH~Western Sahara|ER~Eritrea|ES~Spain|ET~Ethiopia|EU~European Union|EZ~Eurozone|FI~Finland|FJ~Fiji|FK~Falkland Islands|FM~Micronesia|FO~Faroe Islands|FR~France|GA~Gabon|GB~United Kingdom|GD~Grenada|GE~Georgia|GF~French Guiana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Greenland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Equatorial Guinea|GR~Greece|GS~South Georgia and South Sandwich Islands|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hong Kong|HM~Heard and McDonald Islands|HN~Honduras|HR~Croatia|HT~Haiti|HU~Hungary|IC~Canary Islands|ID~Indonesia|IE~Ireland|IL~Israel|IM~Isle of Man|IN~India|IO~Chagos Archipelago|IQ~Iraq|IR~Iran|IS~Iceland|IT~Italy|JE~Jersey|JM~Jamaica|JO~Jordan|JP~Japan|KE~Kenya|KG~Kyrgyzstan|KH~Cambodia|KI~Kiribati|KM~Comoros|KN~Saint Kitts and Nevis|KP~North Korea|KR~South Korea|KW~Kuwait|KY~Cayman Islands|KZ~Kazakhstan|LA~Laos|LB~Lebanon|LC~Saint Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lithuania|LU~Luxembourg|LV~Latvia|LY~Libya|MA~Morocco|MC~Monaco|MD~Moldova|ME~Montenegro|MF~Saint Martin|MG~Madagascar|MH~Marshall Islands|MK~North Macedonia|ML~Mali|MM~Myanmar (Burma)|MN~Mongolia|MO~Macao|MP~Northern Mariana Islands|MQ~Martinique|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Maldives|MW~Malawi|MX~Mexico|MY~Malaysia|MZ~Mozambique|NA~Namibia|NC~New Caledonia|NE~Niger|NF~Norfolk Island|NG~Nigeria|NI~Nicaragua|NL~Netherlands|NO~Norway|NP~Nepal|NR~Nauru|NU~Niue|NZ~New Zealand|OM~Oman|PA~Panama|PE~Peru|PF~French Polynesia|PG~Papua New Guinea|PH~Philippines|PK~Pakistan|PL~Poland|PM~Saint-Pierre-et-Miquelon|PN~Pitcairn Islands|PR~Puerto Rico|PS~Palestinian territories|PT~Portugal|PW~Palau|PY~Paraguay|QA~Qatar|QO~Outlying Oceania|RE~Réunion|RO~Romania|RS~Serbia|RU~Russia|RW~Rwanda|SA~Saudi Arabia|SB~Solomon Islands|SC~Seychelles|SD~Sudan|SE~Sweden|SG~Singapore|SH~Saint Helena|SI~Slovenia|SJ~Svalbard and Jan Mayen|SK~Slovakia|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~South Sudan|ST~São Tomé and Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syria|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks and Caicos Islands|TD~Chad|TF~French Southern Territories|TG~Togo|TH~Thailand|TJ~Tajikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkmenistan|TN~Tunisia|TO~Tonga|TR~Türkiye|TT~Trinidad and Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzania|UA~Ukraine|UG~Uganda|UM~US Outlying Islands|UN~United Nations|US~United States|UY~Uruguay|UZ~Uzbekistan|VA~Vatican City|VC~Saint Vincent and the Grenadines|VE~Venezuela|VG~British Virgin Islands|VI~US Virgin Islands|VN~Vietnam|VU~Vanuatu|WF~Wallis and Futuna|WS~Samoa|XA~Pseudo-Accents|XB~Pseudo-Bidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~South Africa|ZM~Zambia|ZW~Zimbabwe|ZZ~Unknown Region
        cXXX=¤|¤|unknown currency
        """#
    private static let en_IN = #"""
        <en_001
        n=.|,|%|+|-|E|∞|NaN|1|#,##,##0.###|#,##,##0%|¤#,##,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0K|00K|0L|00L|0Cr|00Cr|000Cr|0KCr|00KCr|0LCr|00LCr|000LCr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E, h:mm B|EBhms~E, h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEEEEd~EEEE, d MMM|MMMEd~E, d MMM|MMMMEEEEd~EEEE, d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEEEEd~EEEE, d MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMMEEEEd~EEEE, d MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, and {1}
        cUSD=$|$|US Dollar|one~US dollar;other~US dollars
        zGulf=|Gulf Standard Time|||GST|
        zIndia=|India Standard Time|||IST|
        """#
    private static let pt = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        ks=0 mil|00 mil|000 mil|0 mi|00 mi|000 mi|0 bi|00 bi|000 bi|0 tri|00 tri|000 tri
        kl=0 mil|00 mil|000 mil|one~0 milhão;other~0 milhões|one~00 milhão;other~00 milhões|one~000 milhão;other~000 milhões|one~0 bilhão;other~0 bilhões|one~00 bilhão;other~00 bilhões|one~000 bilhão;other~000 bilhões|one~0 trilhão;other~0 trilhões|one~00 trilhão;other~00 trilhões|one~000 trilhão;other~000 trilhões
        Mw=janeiro|fevereiro|março|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro
        Ma=jan.|fev.|mar.|abr.|mai.|jun.|jul.|ago.|set.|out.|nov.|dez.
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=domingo|segunda-feira|terça-feira|quarta-feira|quinta-feira|sexta-feira|sábado
        Ea=dom.|seg.|ter.|qua.|qui.|sex.|sáb.
        En=D|S|T|Q|Q|S|S
        Es=dom.|seg.|ter.|qua.|qui.|sex.|sáb.
        Qw=1º trimestre|2º trimestre|3º trimestre|4º trimestre
        Qa=T1|T2|T3|T4
        Qn=1|2|3|4
        Gw=antes de Cristo|depois de Cristo
        Ga=a.C.|d.C.
        Gn=a.C.|d.C.
        Ba=afternoon1~da tarde|evening1~da noite|morning1~da manhã|night1~da madrugada|noon~meio-dia
        cap=1
        aw=AM|PM
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d 'de' MMM 'de' y|dd/MM/y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        Dt={1} 'às' {0}|{1} 'às' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E, d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM 'de' y G|GyMMMEd~E, d 'de' MMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~dd/MM/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d 'de' MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d 'de' MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMM~MM/y|yMMM~MMM 'de' y|yMMMEd~E, d 'de' MMM 'de' y|yMMMM~MMMM 'de' y|yMMMMEd~E, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d 'de' MMM 'de' y|yMd~dd/MM/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|ano|trimestre|mês|semana|dia da semana|dia|hora|minuto|segundo|fuso horário
        rwyear=-1~ano passado|0~este ano|1~próximo ano|+one~em {0} ano|+other~em {0} anos|-one~há {0} ano|-other~há {0} anos
        rsyear=-1~ano passado|0~este ano|1~próximo ano|+one~em {0} ano|+other~em {0} anos|-one~há {0} ano|-other~há {0} anos
        rnyear=-1~ano passado|0~este ano|1~próximo ano|+one~em {0} ano|+other~em {0} anos|-one~há {0} ano|-other~há {0} anos
        rwmonth=-1~mês passado|0~este mês|1~próximo mês|+one~em {0} mês|+other~em {0} meses|-one~há {0} mês|-other~há {0} meses
        rsmonth=-1~mês passado|0~este mês|1~próximo mês|+one~em {0} mês|+other~em {0} meses|-one~há {0} mês|-other~há {0} meses
        rnmonth=-1~mês passado|0~este mês|1~próximo mês|+one~em {0} mês|+other~em {0} meses|-one~há {0} mês|-other~há {0} meses
        rwweek=-1~semana passada|0~esta semana|1~próxima semana|+one~em {0} semana|+other~em {0} semanas|-one~há {0} semana|-other~há {0} semanas
        rsweek=-1~semana passada|0~esta semana|1~próxima semana|+one~em {0} sem.|+other~em {0} sem.|-one~há {0} sem.|-other~há {0} sem.
        rnweek=-1~semana passada|0~esta semana|1~próxima semana|+one~em {0} sem.|+other~em {0} sem.|-one~há {0} sem.|-other~há {0} sem.
        rwday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~em {0} dia|+other~em {0} dias|-one~há {0} dia|-other~há {0} dias
        rsday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~em {0} dia|+other~em {0} dias|-one~há {0} dia|-other~há {0} dias
        rnday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~em {0} dia|+other~em {0} dias|-one~há {0} dia|-other~há {0} dias
        rwhour=0~esta hora|+one~em {0} hora|+other~em {0} horas|-one~há {0} hora|-other~há {0} horas
        rshour=0~esta hora|+one~em {0} h|+other~em {0} h|-one~há {0} h|-other~há {0} h
        rnhour=0~esta hora|+one~em {0} h|+other~em {0} h|-one~há {0} h|-other~há {0} h
        rwminute=0~este minuto|+one~em {0} minuto|+other~em {0} minutos|-one~há {0} minuto|-other~há {0} minutos
        rsminute=0~este minuto|+one~em {0} min.|+other~em {0} min.|-one~há {0} min.|-other~há {0} min.
        rnminute=0~este minuto|+one~em {0} min.|+other~em {0} min.|-one~há {0} min.|-other~há {0} min.
        rwsecond=0~agora|+one~em {0} segundo|+other~em {0} segundos|-one~há {0} segundo|-other~há {0} segundos
        rssecond=0~agora|+one~em {0} seg.|+other~em {0} seg.|-one~há {0} seg.|-other~há {0} seg.
        rnsecond=0~agora|+one~em {0} seg.|+other~em {0} seg.|-one~há {0} seg.|-other~há {0} seg.
        rwquarter=-1~último trimestre|0~este trimestre|1~próximo trimestre|+one~em {0} trimestre|+other~em {0} trimestres|-one~há {0} trimestre|-other~há {0} trimestres
        rsquarter=-1~último trimestre|0~este trimestre|1~próximo trimestre|+one~em {0} trim.|+other~em {0} trim.|-one~há {0} trim.|-other~há {0} trim.
        rnquarter=-1~último trimestre|0~este trimestre|1~próximo trimestre|+one~em {0} trim.|+other~em {0} trim.|-one~há {0} trim.|-other~há {0} trim.
        uwyear=one~{0} ano|other~{0} anos
        usyear=one~{0} ano|other~{0} anos
        unyear=one~{0} ano|other~{0} anos
        uwmonth=one~{0} mês|other~{0} meses
        usmonth=one~{0} mês|other~{0} meses
        unmonth=one~{0} mês|other~{0} meses
        uwweek=one~{0} semana|other~{0} semanas
        usweek={0} sem.
        unweek={0} sem.
        uwday=one~{0} dia|other~{0} dias
        usday=one~{0} dia|other~{0} dias
        unday=one~{0} dia|other~{0} dias
        uwhour=one~{0} hora|other~{0} horas
        ushour={0} h
        unhour={0}h
        uwminute=one~{0} minuto|other~{0} minutos
        usminute={0} min
        unminute={0}min
        uwsecond=one~{0} segundo|other~{0} segundos
        ussecond={0} seg
        unsecond={0}s
        uwmillisecond=one~{0} milissegundo|other~{0} milissegundos
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} microssegundo|other~{0} microssegundos
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanossegundo|other~{0} nanossegundos
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=one~{0} byte|other~{0} bytes
        usbyte=one~{0} byte|other~{0} bytes
        unbyte={0} B
        uwkilobyte=one~{0} kilobyte|other~{0} kilobytes
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=one~{0} megabyte|other~{0} megabytes
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=one~{0} gigabyte|other~{0} gigabytes
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=one~{0} terabyte|other~{0} terabytes
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=one~{0} petabyte|other~{0} petabytes
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        las={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        los={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        lon={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        luw={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lus={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|Dólar americano|one~Dólar americano;other~Dólares americanos
        cEUR=€|€|Euro|one~Euro;other~Euros
        cGBP=£|£|Libra esterlina|one~Libra esterlina;other~Libras esterlinas
        cJPY=JP¥|¥|Iene japonês|one~Iene japonês;other~Ienes japoneses
        cBRL=R$|R$|Real brasileiro|one~Real brasileiro;other~Reais brasileiros
        cCNY=CN¥|¥|Yuan chinês|one~Yuan chinês;other~Yuans chineses
        cINR=₹|₹|Rupia indiana|one~Rupia indiana;other~Rupias indianas
        cCAD=CA$|$|Dólar canadense|one~Dólar canadense;other~Dólares canadenses
        cAUD=AU$|$|Dólar australiano|one~Dólar australiano;other~Dólares australianos
        cMXN=MX$|$|Peso mexicano|one~Peso mexicano;other~Pesos mexicanos
        cKRW=₩|₩|Won sul-coreano|one~Won sul-coreano;other~Wons sul-coreanos
        cCHF=CHF||Franco suíço|one~Franco suíço;other~Francos suíços
        cSEK=SEK|kr|Coroa sueca|one~Coroa sueca;other~Coroas suecas
        cNOK=NOK|kr|Coroa norueguesa|one~Coroa norueguesa;other~Coroas norueguesas
        cDKK=DKK|kr|Coroa dinamarquesa|one~Coroa dinamarquesa;other~Coroas dinamarquesas
        cPLN=PLN|zł|Zloty polonês|one~Zloty polonês;other~Zlotys poloneses
        cCZK=CZK|Kč|Coroa tcheca|one~Coroa tcheca;other~Coroas tchecas
        cHUF=HUF|Ft|Florim húngaro|one~Florim húngaro;other~Florins húngaros
        cTRY=TRY|₺|Lira turca|one~Lira turca;other~Liras turcas
        cRUB=RUB|₽|Rublo russo|one~Rublo russo;other~Rublos russos
        cUAH=UAH|₴|Hryvnia ucraniano|one~Hryvnia ucraniano;other~Hryvnias ucranianos
        cILS=₪|₪|Novo shekel israelense|one~Novo shekel israelense;other~Novos shekels israelenses
        cZAR=ZAR|R|Rand sul-africano|one~Rand sul-africano;other~Rands sul-africanos
        cARS=ARS|$|Peso argentino|one~Peso argentino;other~Pesos argentinos
        cCLP=CLP|$|Peso chileno|one~Peso chileno;other~Pesos chilenos
        cCOP=COP|$|Peso colombiano|one~Peso colombiano;other~Pesos colombianos
        cPEN=PEN||Novo sol peruano|one~Novo sol peruano;other~Novos sóis peruanos
        cNZD=NZ$|$|Dólar neozelandês|one~Dólar neozelandês;other~Dólares neozelandeses
        cHKD=HK$|$|Dólar de Hong Kong|one~Dólar de Hong Kong;other~Dólares de Hong Kong
        cSGD=SGD|$|Dólar singapuriano|one~Dólar singapuriano;other~Dólares singapurianos
        cTWD=NT$|NT$|Novo dólar taiwanês|one~Novo dólar taiwanês;other~Novos dólares taiwaneses
        cTHB=฿|฿|Baht tailandês|one~Baht tailandês;other~Bahts tailandeses
        cIDR=IDR|Rp|Rupia indonésia|one~Rupia indonésia;other~Rupias indonésias
        cMYR=MYR|RM|Ringgit malaio|one~Ringgit malaio;other~Ringgits malaios
        cPHP=PHP|₱|Peso filipino|one~Peso filipino;other~Pesos filipinos
        cVND=₫|₫|Dong vietnamita|one~Dong vietnamita;other~Dongs vietnamitas
        cSAR=SAR||Riyal saudita|one~Riyal saudita;other~Riyales sauditas
        cAED=AED||Dirham dos Emirados Árabes Unidos|one~Dirham dos EAU;other~Dirhams dos EAU
        cEGP=EGP|E£|Libra egípcia|one~Libra egípcia;other~Libras egípcias
        cNGN=NGN|₦|Naira nigeriana|one~Naira nigeriana;other~Nairas nigerianas
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Horário {0}|Horário Padrão: {0}|Horário de Verão: {0}
        zAmerica_Eastern=Horário do Leste|Horário Padrão do Leste|Horário de Verão do Leste|||
        zAmerica_Central=Horário Central|Horário Padrão Central|Horário de Verão Central|||
        zAmerica_Mountain=Horário das Montanhas|Horário Padrão das Montanhas|Horário de Verão das Montanhas|||
        zAmerica_Pacific=Horário do Pacífico|Horário Padrão do Pacífico|Horário de Verão do Pacífico|||
        zAlaska=Horário do Alasca|Horário Padrão do Alasca|Horário de Verão do Alasca|||
        zHawaii_Aleutian=Horário do Havaí e Ilhas Aleutas|Horário Padrão do Havaí e Ilhas Aleutas|Horário de Verão do Havaí e Ilhas Aleutas|||
        zAtlantic=Horário do Atlântico|Horário Padrão do Atlântico|Horário de Verão do Atlântico|||
        zBrasilia=Horário de Brasília|Horário Padrão de Brasília|Horário de Verão de Brasília|BRT|BRT|BRST
        zArgentina=Horário da Argentina|Horário Padrão da Argentina|Horário de Verão da Argentina|||
        zChile=Horário do Chile|Horário Padrão do Chile|Horário de Verão do Chile|||
        zColombia=Horário da Colômbia|Horário Padrão da Colômbia|Horário de Verão da Colômbia|||
        zGMT=|Horário do Meridiano de Greenwich||||
        zEurope_Western=Horário da Europa Ocidental|Horário Padrão da Europa Ocidental|Horário de Verão da Europa Ocidental|||
        zEurope_Central=Horário da Europa Central|Horário Padrão da Europa Central|Horário de Verão da Europa Central|||
        zEurope_Eastern=Horário da Europa Oriental|Horário Padrão da Europa Oriental|Horário de Verão da Europa Oriental|||
        zMoscow=Horário de Moscou|Horário Padrão de Moscou|Horário de Verão de Moscou|||
        zIsrael=Horário de Israel|Horário Padrão de Israel|Horário de Verão de Israel|||
        zGulf=|Horário do Golfo||||
        zIndia=|Horário Padrão da Índia||||
        zPakistan=Horário do Paquistão|Horário Padrão do Paquistão|Horário de Verão do Paquistão|||
        zIndochina=|Horário da Indochina||||
        zChina=Horário da China|Horário Padrão da China|Horário de Verão da China|||
        zHong_Kong=Horário de Hong Kong|Horário Padrão de Hong Kong|Horário de Verão de Hong Kong|||
        zSingapore=|Horário Padrão de Singapura||||
        zJapan=Horário do Japão|Horário Padrão do Japão|Horário de Verão do Japão|||
        zKorea=Horário da Coreia|Horário Padrão da Coreia|Horário de Verão da Coreia|||
        zAustralia_Western=Horário da Austrália Ocidental|Horário Padrão da Austrália Ocidental|Horário de Verão da Austrália Ocidental|||
        zAustralia_Central=Horário da Austrália Central|Horário Padrão da Austrália Central|Horário de Verão da Austrália Central|||
        zAustralia_Eastern=Horário da Austrália Oriental|Horário Padrão da Austrália Oriental|Horário de Verão da Austrália Oriental|||
        zLord_Howe=Horário de Lord Howe|Horário Padrão de Lord Howe|Horário de Verão de Lord Howe|||
        zNew_Zealand=Horário da Nova Zelândia|Horário Padrão da Nova Zelândia|Horário de Verão da Nova Zelândia|||
        zAfrica_Southern=|Horário da África do Sul||||
        zAfrica_Western=Horário da África Ocidental|Horário Padrão da África Ocidental|Horário de Verão da África Ocidental|||
        zAfrica_Eastern=|Horário da África Oriental||||
        zOwn=Horário Universal Coordenado|Horário de Verão Britânico|Horário Padrão Irlandês|
        Nl=aa~afar|af~africâner|am~amárico|ar~árabe|as~assamês|az~azerbaijano|be~bielorrusso|bg~búlgaro|bn~bengali|bo~tibetano|bs~bósnio|ca~catalão|cs~tcheco|cy~galês|da~dinamarquês|de~alemão|el~grego|en~inglês|eo~esperanto|es~espanhol|et~estoniano|eu~basco|fa~persa|fi~finlandês|fil~filipino|fr~francês|ga~irlandês|gl~galego|gu~guzerate|he~hebraico|hi~híndi|hr~croata|hu~húngaro|hy~armênio|id~indonésio|is~islandês|it~italiano|ja~japonês|jv~javanês|ka~georgiano|kk~cazaque|km~khmer|kn~canarim|ko~coreano|ku~curdo|ky~quirguiz|la~latim|lb~luxemburguês|lo~laosiano|lt~lituano|lv~letão|mg~malgaxe|mi~maori|mk~macedônio|ml~malaiala|mn~mongol|mr~marati|ms~malaio|mt~maltês|my~birmanês|nb~bokmål norueguês|ne~nepalês|nl~holandês|nn~nynorsk norueguês|no~norueguês|or~oriá|pa~panjabi|pl~polonês|ps~pashto|pt~português|qu~quíchua|ro~romeno|ru~russo|rw~quiniaruanda|sa~sânscrito|sd~sindi|si~cingalês|sk~eslovaco|sl~esloveno|so~somali|sq~albanês|sr~sérvio|su~sundanês|sv~sueco|sw~suaíli|ta~tâmil|te~télugo|tg~tadjique|th~tailandês|tk~turcomeno|tl~tagalo|tr~turco|tt~tártaro|ug~uigur|uk~ucraniano|ur~urdu|uz~uzbeque|vi~vietnamita|wo~uolofe|xh~xhosa|yi~iídiche|yo~iorubá|yue~cantonês|zh~chinês|zh_Hans~chinês simplificado|zh_Hant~chinês tradicional|zu~zulu
        Nr=001~Mundo|150~Europa|419~América Latina|AC~Ilha de Ascensão|AD~Andorra|AE~Emirados Árabes Unidos|AF~Afeganistão|AG~Antígua e Barbuda|AI~Anguila|AL~Albânia|AM~Armênia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Áustria|AU~Austrália|AW~Aruba|AX~Ilhas Aland|AZ~Azerbaijão|BA~Bósnia e Herzegovina|BB~Barbados|BD~Bangladesh|BE~Bélgica|BF~Burquina Faso|BG~Bulgária|BH~Barein|BI~Burundi|BJ~Benin|BL~São Bartolomeu|BM~Bermudas|BN~Brunei|BO~Bolívia|BQ~Países Baixos Caribenhos|BR~Brasil|BS~Bahamas|BT~Butão|BV~Ilha Bouvet|BW~Botsuana|BY~Bielorrússia|BZ~Belize|CA~Canadá|CC~Ilhas Cocos (Keeling)|CD~Congo - Kinshasa|CF~República Centro-Africana|CG~República do Congo|CH~Suíça|CI~Côte d’Ivoire|CK~Ilhas Cook|CL~Chile|CM~Camarões|CN~China continental|CO~Colômbia|CP~Ilha de Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curaçau|CX~Ilha Christmas|CY~Chipre|CZ~Tchéquia|DE~Alemanha|DG~Diego Garcia|DJ~Djibuti|DK~Dinamarca|DM~Dominica|DO~República Dominicana|DZ~Argélia|EA~Ceuta e Melilla|EC~Equador|EE~Estônia|EG~Egito|EH~Saara Ocidental|ER~Eritreia|ES~Espanha|ET~Etiópia|EU~União Europeia|EZ~zona do euro|FI~Finlândia|FJ~Fiji|FK~Ilhas Malvinas|FM~Micronésia|FO~Ilhas Faroé|FR~França|GA~Gabão|GB~Reino Unido|GD~Granada|GE~Geórgia|GF~Guiana Francesa|GG~Guernsey|GH~Gana|GI~Gibraltar|GL~Groenlândia|GM~Gâmbia|GN~Guiné|GP~Guadalupe|GQ~Guiné Equatorial|GR~Grécia|GS~Ilhas Geórgia do Sul e Sandwich do Sul|GT~Guatemala|GU~Guam|GW~Guiné-Bissau|GY~Guiana|HK~Hong Kong|HM~Ilhas Heard e McDonald|HN~Honduras|HR~Croácia|HT~Haiti|HU~Hungria|IC~Ilhas Canárias|ID~Indonésia|IE~Irlanda|IL~Israel|IM~Ilha de Man|IN~Índia|IO~Arquipélago de Chagos|IQ~Iraque|IR~Irã|IS~Islândia|IT~Itália|JE~Jersey|JM~Jamaica|JO~Jordânia|JP~Japão|KE~Quênia|KG~Quirguistão|KH~Camboja|KI~Quiribati|KM~Comores|KN~São Cristóvão e Névis|KP~Coreia do Norte|KR~Coreia do Sul|KW~Kuwait|KY~Ilhas Cayman|KZ~Cazaquistão|LA~Laos|LB~Líbano|LC~Santa Lúcia|LI~Liechtenstein|LK~Sri Lanka|LR~Libéria|LS~Lesoto|LT~Lituânia|LU~Luxemburgo|LV~Letônia|LY~Líbia|MA~Marrocos|MC~Mônaco|MD~Moldávia|ME~Montenegro|MF~Saint-Martin|MG~Madagascar|MH~Ilhas Marshall|MK~Macedônia do Norte|ML~Mali|MM~Mianmar (Birmânia)|MN~Mongólia|MO~Macau|MP~Ilhas Marianas do Norte|MQ~Martinica|MR~Mauritânia|MS~Montserrat|MT~Malta|MU~Maurício|MV~Maldivas|MW~Malaui|MX~México|MY~Malásia|MZ~Moçambique|NA~Namíbia|NC~Nova Caledônia|NE~Níger|NF~Ilha Norfolk|NG~Nigéria|NI~Nicarágua|NL~Países Baixos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nova Zelândia|OM~Omã|PA~Panamá|PE~Peru|PF~Polinésia Francesa|PG~Papua-Nova Guiné|PH~Filipinas|PK~Paquistão|PL~Polônia|PM~São Pedro e Miquelão|PN~Ilhas Pitcairn|PR~Porto Rico|PS~Territórios palestinos|PT~Portugal|PW~Palau|PY~Paraguai|QA~Catar|QO~Oceania Remota|RE~Reunião|RO~Romênia|RS~Sérvia|RU~Rússia|RW~Ruanda|SA~Arábia Saudita|SB~Ilhas Salomão|SC~Seicheles|SD~Sudão|SE~Suécia|SG~Singapura|SH~Santa Helena|SI~Eslovênia|SJ~Svalbard e Jan Mayen|SK~Eslováquia|SL~Serra Leoa|SM~San Marino|SN~Senegal|SO~Somália|SR~Suriname|SS~Sudão do Sul|ST~São Tomé e Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Síria|SZ~Essuatíni|TA~Tristão da Cunha|TC~Ilhas Turcas e Caicos|TD~Chade|TF~Territórios Franceses do Sul|TG~Togo|TH~Tailândia|TJ~Tadjiquistão|TK~Tokelau|TL~Timor-Leste|TM~Turcomenistão|TN~Tunísia|TO~Tonga|TR~Turquia|TT~Trinidad e Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzânia|UA~Ucrânia|UG~Uganda|UM~Ilhas Menores Distantes dos EUA|UN~Nações Unidas|US~Estados Unidos|UY~Uruguai|UZ~Uzbequistão|VA~Cidade do Vaticano|VC~São Vicente e Granadinas|VE~Venezuela|VG~Ilhas Virgens Britânicas|VI~Ilhas Virgens Americanas|VN~Vietnã|VU~Vanuatu|WF~Wallis e Futuna|WS~Samoa|XA~Pseudossotaques|XB~Pseudobidirecional|XK~Kosovo|YE~Iêmen|YT~Mayotte|ZA~África do Sul|ZM~Zâmbia|ZW~Zimbábue|ZZ~Região desconhecida
        cXXX=¤|¤|Moeda desconhecida
        Nv=computador
        Ns=Latn~latim|Cyrl~cirílico|Arab~árabe|Hans~han simplificado|Hant~han tradicional|Jpan~japonês|Kore~coreano|Grek~grego|Hebr~hebraico|Deva~devanágari|Thai~tailandês
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let pt_PT = #"""
        <pt
        n=,| |%|+|-|E|∞|NaN|2|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 mil|00 mil|000 mil|0 M|00 M|000 M|0 mM|00 mM|000 mM|0 Bi|00 Bi|000 Bi
        kl=0 mil|00 mil|000 mil|one~0 milhão;other~0 milhões|00 milhões|000 milhões|0 mil milhões|00 mil milhões|000 mil milhões|one~0 bilião;other~0 biliões|00 biliões|000 biliões
        Ea=domingo|segunda|terça|quarta|quinta|sexta|sábado
        Qw=1.º trimestre|2.º trimestre|3.º trimestre|4.º trimestre
        Bn=afternoon1~tarde|evening1~noite|morning1~manhã|night1~madrugada|noon~meio-dia
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|dd/MM/y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E, d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM 'de' y G|GyMMMEd~E, d 'de' MMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~dd/MM/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d/MM|MMMMEd~ccc, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d/MM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMM~MM/y|yMMM~MM/y|yMMMEEEEd~EEEE, d/MM/y|yMMMEd~E, d/MM/y|yMMMM~MMMM 'de' y|yMMMMEd~ccc, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d/MM/y|yMd~dd/MM/y|yQQQ~QQQQ 'de' y|yQQQQ~QQQQ 'de' y
        rwyear=-1~ano passado|0~este ano|1~próximo ano|+one~dentro de {0} ano|+other~dentro de {0} anos|-one~há {0} ano|-other~há {0} anos
        rsyear=-1~ano passado|0~este ano|1~próximo ano|+one~dentro de {0} ano|+other~dentro de {0} anos|-one~há {0} ano|-other~há {0} anos
        rnyear=-1~ano passado|0~este ano|1~próximo ano|+one~+{0} ano|+other~+{0} anos|-one~-{0} ano|-other~-{0} anos
        rwmonth=-1~mês passado|0~este mês|1~próximo mês|+one~dentro de {0} mês|+other~dentro de {0} meses|-one~há {0} mês|-other~há {0} meses
        rsmonth=-1~mês passado|0~este mês|1~próximo mês|+one~dentro de {0} mês|+other~dentro de {0} meses|-one~há {0} mês|-other~há {0} meses
        rnmonth=-1~mês passado|0~este mês|1~próximo mês|+one~+{0} mês|+other~+{0} meses|-one~-{0} mês|-other~-{0} meses
        rwweek=-1~semana passada|0~esta semana|1~próxima semana|+one~dentro de {0} semana|+other~dentro de {0} semanas|-one~há {0} semana|-other~há {0} semanas
        rsweek=-1~semana passada|0~esta semana|1~próxima semana|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~há {0} sem.|-other~há {0} sem.
        rnweek=-1~semana passada|0~esta semana|1~próxima semana|+one~+{0} sem.|+other~+{0} sem.|-one~-{0} sem.|-other~-{0} sem.
        rwday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~dentro de {0} dia|+other~dentro de {0} dias|-one~há {0} dia|-other~há {0} dias
        rsday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~dentro de {0} dia|+other~dentro de {0} dias|-one~há {0} dia|-other~há {0} dias
        rnday=-1~ontem|-2~anteontem|0~hoje|1~amanhã|2~depois de amanhã|+one~+{0} dia|+other~+{0} dias|-one~-{0} dia|-other~-{0} dias
        rwhour=0~esta hora|+one~dentro de {0} hora|+other~dentro de {0} horas|-one~há {0} hora|-other~há {0} horas
        rshour=0~esta hora|+one~dentro de {0} h|+other~dentro de {0} h|-one~há {0} h|-other~há {0} h
        rnhour=0~esta hora|+one~+{0} h|+other~+{0} h|-one~-{0} h|-other~-{0} h
        rwminute=0~este minuto|+one~dentro de {0} minuto|+other~dentro de {0} minutos|-one~há {0} minuto|-other~há {0} minutos
        rsminute=0~este minuto|+one~dentro de {0} min|+other~dentro de {0} min|-one~há {0} min|-other~há {0} min
        rnminute=0~este minuto|+one~+{0} min|+other~+{0} min|-one~-{0} min|-other~-{0} min
        rwsecond=0~agora|+one~dentro de {0} segundo|+other~dentro de {0} segundos|-one~há {0} segundo|-other~há {0} segundos
        rssecond=0~agora|+one~dentro de {0} s|+other~dentro de {0} s|-one~há {0} s|-other~há {0} s
        rnsecond=0~agora|+one~+{0} s|+other~+{0} s|-one~-{0} s|-other~-{0} s
        rwquarter=-1~trimestre passado|0~este trimestre|1~próximo trimestre|+one~dentro de {0} trimestre|+other~dentro de {0} trimestres|-one~há {0} trimestre|-other~há {0} trimestres
        rsquarter=-1~trim. passado|0~este trim.|1~próximo trim.|+one~dentro de {0} trim.|+other~dentro de {0} trim.|-one~há {0} trim.|-other~há {0} trim.
        rnquarter=-1~trim. passado|0~este trim.|1~próximo trim.|+one~+{0} trim.|+other~+{0} trim.|-one~-{0} trim.|-other~-{0} trim.
        usbyte={0} byte
        cUSD=US$|$|dólar dos Estados Unidos|one~dólar dos Estados Unidos;other~dólares dos Estados Unidos
        cEUR=€|€|euro|one~euro;other~euros
        cGBP=£|£|libra esterlina britânica|one~libra esterlina britânica;other~libras esterlinas britânicas
        cJPY=JP¥|¥|iene japonês|one~iene japonês;other~ienes japoneses
        cBRL=R$|R$|real brasileiro|one~real brasileiro;other~reais brasileiros
        cCNY=CN¥|¥|yuan|one~yuan;other~yuans
        cINR=₹|₹|rupia indiana|one~rupia indiana;other~rupias indianas
        cCAD=CA$|$|dólar canadiano|one~dólar canadiano;other~dólares canadianos
        cAUD=AU$|$|dólar australiano|one~dólar australiano;other~dólares australianos
        cMXN=MX$|$|peso mexicano|one~peso mexicano;other~pesos mexicanos
        cKRW=₩|₩|won sul-coreano|one~won sul-coreano;other~wons sul-coreano
        cCHF=CHF||franco suíço|one~franco suíço;other~francos suíços
        cSEK=SEK|kr|coroa sueca|one~coroa sueca;other~coroas suecas
        cNOK=NOK|kr|coroa norueguesa|one~coroa norueguesa;other~coroas norueguesas
        cDKK=DKK|kr|coroa dinamarquesa|one~coroa dinamarquesa;other~coroas dinamarquesas
        cPLN=PLN|zł|zloti polaco|one~zloti polaco;other~zlotis polacos
        cCZK=CZK|Kč|coroa checa|one~coroa checa;other~coroas checas
        cHUF=HUF|Ft|forint húngaro|one~forint húngaro;other~forints húngaros
        cTRY=TRY|₺|lira turca|one~lira turca;other~liras turcas
        cRUB=RUB|₽|rublo russo|one~rublo russo;other~rublos russos
        cUAH=UAH|₴|hryvnia ucraniano|one~hryvnia ucraniano;other~hryvnias ucranianos
        cILS=₪|₪|sheqel novo israelita|one~sheqel novo israelita;other~sheqels novos israelitas
        cZAR=ZAR|R|rand sul-africano|one~rand sul-africano;other~rands sul-africanos
        cARS=ARS|$|peso argentino|one~peso argentino;other~pesos argentinos
        cCLP=CLP|$|peso chileno|one~peso chileno;other~pesos chilenos
        cCOP=COP|$|peso colombiano|one~peso colombiano;other~pesos colombianos
        cPEN=PEN||sol peruano|one~sol peruano;other~sóis peruanos
        cNZD=NZ$|$|dólar neozelandês|one~dólar neozelandês;other~dólares neozelandeses
        cHKD=HK$|$|dólar de Hong Kong|one~dólar de Hong Kong;other~dólares de Hong Kong
        cSGD=SGD|$|dólar singapuriano|one~dólar singapuriano;other~dólares singapurianos
        cTWD=NT$|NT$|novo dólar taiwanês|one~novo dólar taiwanês;other~novos dólares taiwaneses
        cTHB=฿|฿|baht tailandês|one~baht tailandês;other~bahts tailandeses
        cIDR=IDR|Rp|rupia indonésia|one~rupia indonésia;other~rupias indonésias
        cMYR=MYR|RM|ringgit malaio|one~ringgit malaio;other~ringgits malaios
        cPHP=PHP|₱|peso filipino|one~peso filipino;other~pesos filipinos
        cVND=₫|₫|dong vietnamita|one~dong vietnamita;other~dongs vietnamitas
        cSAR=SAR||rial saudita|one~rial saudita;other~riais sauditas
        cAED=AED||dirham dos Emirados Árabes Unidos|one~dirham dos Emirados Árabes Unidos;other~sdirham dos Emirados Árabes Unidos
        cEGP=EGP|E£|libra egípcia|one~libra egípcia;other~libras egípcias
        cNGN=NGN|₦|naira nigeriana|one~naira nigeriana;other~nairas nigerianas
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Hora de {0}|Hora padrão de {0}|Hora padrão de {0}
        zAmerica_Eastern=Hora oriental norte-americana|Hora padrão oriental norte-americana|Hora de verão oriental norte-americana|||
        zAmerica_Central=Hora central norte-americana|Hora padrão central norte-americana|Hora de verão central norte-americana|||
        zAmerica_Mountain=Hora de montanha norte-americana|Hora padrão de montanha norte-americana|Hora de verão de montanha norte-americana|||
        zAmerica_Pacific=Hora do Pacífico norte-americana|Hora padrão do Pacífico norte-americana|Hora de verão do Pacífico norte-americana|||
        zAlaska=Hora do Alasca|Hora padrão do Alasca|Hora de verão do Alasca|||
        zHawaii_Aleutian=Hora do Havai e Aleutas|Hora padrão do Havai e Aleutas|Hora de verão do Havai e Aleutas|||
        zAtlantic=Hora do Atlântico|Hora padrão do Atlântico|Hora de verão do Atlântico|||
        zBrasilia=Hora de Brasília|Hora padrão de Brasília|Hora de verão de Brasília|||
        zArgentina=Hora da Argentina|Hora padrão da Argentina|Hora de verão da Argentina|||
        zChile=Hora do Chile|Hora padrão do Chile|Hora de verão do Chile|||
        zColombia=Hora da Colômbia|Hora padrão da Colômbia|Hora de verão da Colômbia|||
        zGMT=|Hora de Greenwich||||
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|WET|WET|WEST
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|CET|CET|CEST
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|EET|EET|EEST
        zMoscow=Hora de Moscovo|Hora padrão de Moscovo|Hora de verão de Moscovo|||
        zIsrael=Hora de Israel|Hora padrão de Israel|Hora de verão de Israel|||
        zGulf=|Hora padrão do Golfo||||
        zIndia=|Hora padrão da Índia||||
        zPakistan=Hora do Paquistão|Hora padrão do Paquistão|Hora de verão do Paquistão|||
        zIndochina=|Hora da Indochina||||
        zChina=Hora da China|Hora padrão da China|Hora de verão da China|||
        zHong_Kong=Hora de Hong Kong|Hora padrão de Hong Kong|Hora de verão de Hong Kong|||
        zSingapore=|Hora padrão de Singapura||||
        zJapan=Hora do Japão|Hora padrão do Japão|Hora de verão do Japão|||
        zKorea=Hora da Coreia|Hora padrão da Coreia|Hora de verão da Coreia|||
        zAustralia_Western=Hora da Austrália Ocidental|Hora padrão da Austrália Ocidental|Hora de verão da Austrália Ocidental|||
        zAustralia_Central=Hora da Austrália Central|Hora padrão da Austrália Central|Hora de verão da Austrália Central|||
        zAustralia_Eastern=Hora da Austrália Oriental|Hora padrão da Austrália Oriental|Hora de verão da Austrália Oriental|||
        zLord_Howe=Hora de Lord Howe|Hora padrão de Lord Howe|Hora de verão de Lord Howe|||
        zNew_Zealand=Hora da Nova Zelândia|Hora padrão da Nova Zelândia|Hora de verão da Nova Zelândia|||
        zAfrica_Southern=|Hora da África do Sul||||
        zAfrica_Western=Hora da África Ocidental|Hora padrão da África Ocidental|Hora de verão da África Ocidental|||
        zAfrica_Eastern=|Hora da África Oriental||||
        zOwn=Hora Coordenada Universal|Hora de verão Britânica|Hora de verão da Irlanda|
        Nl=aa~afar|af~africanês|am~amárico|ar~árabe|as~assamês|az~azerbaijano|be~bielorrusso|bg~búlgaro|bn~bengalês|bo~tibetano|bs~bósnio|ca~catalão|cs~checo|cy~galês|da~dinamarquês|de~alemão|el~grego|en~inglês|eo~esperanto|es~espanhol|et~estónio|eu~basco|fa~persa|fi~finlandês|fil~filipino|fr~francês|ga~irlandês|gl~galego|gu~guzerate|he~hebraico|hi~hindi|hr~croata|hu~húngaro|hy~arménio|id~indonésio|is~islandês|it~italiano|ja~japonês|jv~javanês|ka~georgiano|kk~cazaque|km~khmer|kn~canarim|ko~coreano|ku~curdo|ky~quirguiz|la~latim|lb~luxemburguês|lo~laosiano|lt~lituano|lv~letão|mg~malgaxe|mi~maori|mk~macedónio|ml~malaiala|mn~mongol|mr~marata|ms~malaio|mt~maltês|my~birmanês|nb~norueguês bokmål|ne~nepalês|nl~neerlandês|nn~norueguês nynorsk|no~norueguês|or~oriá|pa~panjabi|pl~polaco|ps~pastó|pt~português|qu~quíchua|ro~romeno|ru~russo|rw~quiniaruanda|sa~sânscrito|sd~sindi|si~cingalês|sk~eslovaco|sl~esloveno|so~somali|sq~albanês|sr~sérvio|su~sundanês|sv~sueco|sw~suaíli|ta~tâmil|te~telugu|tg~tajique|th~tailandês|tk~turcomano|tl~tagalo|tr~turco|tt~tatar|ug~uigur|uk~ucraniano|ur~urdu|uz~usbeque|vi~vietnamita|wo~uólofe|xh~xosa|yi~iídiche|yo~ioruba|yue~cantonês|zh~chinês|zh_Hans~chinês simplificado|zh_Hant~chinês tradicional|zu~zulu
        Nr=001~Mundo|150~Europa|419~América Latina|AC~Ilha de Ascensão|AD~Andorra|AE~Emirados Árabes Unidos|AF~Afeganistão|AG~Antígua e Barbuda|AI~Anguila|AL~Albânia|AM~Arménia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Áustria|AU~Austrália|AW~Aruba|AX~Alanda|AZ~Azerbaijão|BA~Bósnia e Herzegovina|BB~Barbados|BD~Bangladeche|BE~Bélgica|BF~Burquina Faso|BG~Bulgária|BH~Barém|BI~Burundi|BJ~Benim|BL~São Bartolomeu|BM~Bermudas|BN~Brunei|BO~Bolívia|BQ~Países Baixos Caribenhos|BR~Brasil|BS~Baamas|BT~Butão|BV~Ilha Bouvet|BW~Botsuana|BY~Bielorrússia|BZ~Belize|CA~Canadá|CC~Ilhas dos Cocos (Keeling)|CD~Congo-Kinshasa|CF~República Centro-Africana|CG~Congo-Brazzaville|CH~Suíça|CI~Côte d’Ivoire|CK~Ilhas Cook|CL~Chile|CM~Camarões|CN~China continental|CO~Colômbia|CP~Ilha de Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curaçau|CX~Ilha do Natal|CY~Chipre|CZ~Chéquia|DE~Alemanha|DG~Diego Garcia|DJ~Jibuti|DK~Dinamarca|DM~Domínica|DO~República Dominicana|DZ~Argélia|EA~Ceuta e Melilha|EC~Equador|EE~Estónia|EG~Egito|EH~Sara Ocidental|ER~Eritreia|ES~Espanha|ET~Etiópia|EU~União Europeia|EZ~Zona Euro|FI~Finlândia|FJ~Fiji|FK~Ilhas Falkland|FM~Micronésia|FO~Ilhas Faroé|FR~França|GA~Gabão|GB~Reino Unido|GD~Granada|GE~Geórgia|GF~Guiana Francesa|GG~Guernesey|GH~Gana|GI~Gibraltar|GL~Gronelândia|GM~Gâmbia|GN~Guiné|GP~Guadalupe|GQ~Guiné Equatorial|GR~Grécia|GS~Ilhas Geórgia do Sul e Sandwich do Sul|GT~Guatemala|GU~Guame|GW~Guiné-Bissau|GY~Guiana|HK~Hong Kong|HM~Ilhas Heard e McDonald|HN~Honduras|HR~Croácia|HT~Haiti|HU~Hungria|IC~Ilhas Canárias|ID~Indonésia|IE~Irlanda|IL~Israel|IM~Ilha de Man|IN~Índia|IO~Arquipélago de Chagos|IQ~Iraque|IR~Irão|IS~Islândia|IT~Itália|JE~Jersey|JM~Jamaica|JO~Jordânia|JP~Japão|KE~Quénia|KG~Quirguistão|KH~Camboja|KI~Quiribáti|KM~Comores|KN~São Cristóvão e Neves|KP~Coreia do Norte|KR~Coreia do Sul|KW~Koweit|KY~Ilhas Caimão|KZ~Cazaquistão|LA~Laos|LB~Líbano|LC~Santa Lúcia|LI~Listenstaine|LK~Sri Lanca|LR~Libéria|LS~Lesoto|LT~Lituânia|LU~Luxemburgo|LV~Letónia|LY~Líbia|MA~Marrocos|MC~Mónaco|MD~Moldávia|ME~Montenegro|MF~Saint-Martin|MG~Madagáscar|MH~Ilhas Marshall|MK~Macedónia do Norte|ML~Mali|MM~Mianmar (Birmânia)|MN~Mongólia|MO~Macau|MP~Ilhas Marianas do Norte|MQ~Martinica|MR~Mauritânia|MS~Monserrate|MT~Malta|MU~Maurícia|MV~Maldivas|MW~Maláui|MX~México|MY~Malásia|MZ~Moçambique|NA~Namíbia|NC~Nova Caledónia|NE~Níger|NF~Ilha Norfolk|NG~Nigéria|NI~Nicarágua|NL~Países Baixos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niuê|NZ~Nova Zelândia|OM~Omã|PA~Panamá|PE~Peru|PF~Polinésia Francesa|PG~Papua-Nova Guiné|PH~Filipinas|PK~Paquistão|PL~Polónia|PM~São Pedro e Miquelão|PN~Ilhas Pitcairn|PR~Porto Rico|PS~Territórios palestinianos|PT~Portugal|PW~Palau|PY~Paraguai|QA~Catar|QO~Oceânia Insular|RE~Reunião|RO~Roménia|RS~Sérvia|RU~Rússia|RW~Ruanda|SA~Arábia Saudita|SB~Ilhas Salomão|SC~Seicheles|SD~Sudão|SE~Suécia|SG~Singapura|SH~Santa Helena|SI~Eslovénia|SJ~Svalbard e Jan Mayen|SK~Eslováquia|SL~Serra Leoa|SM~São Marinho|SN~Senegal|SO~Somália|SR~Suriname|SS~Sudão do Sul|ST~São Tomé e Príncipe|SV~Salvador|SX~São Martinho (Sint Maarten)|SY~Síria|SZ~Essuatíni|TA~Tristão da Cunha|TC~Ilhas Turcas e Caicos|TD~Chade|TF~Territórios Austrais Franceses|TG~Togo|TH~Tailândia|TJ~Tajiquistão|TK~Toquelau|TL~Timor-Leste|TM~Turquemenistão|TN~Tunísia|TO~Tonga|TR~Turquia|TT~Trindade e Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzânia|UA~Ucrânia|UG~Uganda|UM~Ilhas Menores Afastadas dos EUA|UN~Nações Unidas|US~Estados Unidos|UY~Uruguai|UZ~Usbequistão|VA~Cidade do Vaticano|VC~São Vicente e Granadinas|VE~Venezuela|VG~Ilhas Virgens Britânicas|VI~Ilhas Virgens dos EUA|VN~Vietname|VU~Vanuatu|WF~Wallis e Futuna|WS~Samoa|XA~Pseudoacentos|XB~Pseudobidirecional|XK~Kosovo|YE~Iémen|YT~Maiote|ZA~África do Sul|ZM~Zâmbia|ZW~Zimbabué|ZZ~Região desconhecida
        cXXX=¤|¤|moeda desconhecida
        q=«|»|“|”
        """#
    private static let es = #"""
        n=,|.|%|+|-|E|∞|NaN|2|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 mil|00 mil|000 mil|0 M|00 M|000 M|0000 M|00 mil M|000 mil M|0 B|00 B|000 B
        kl=0 mil|00 mil|000 mil|one~0 millón;other~0 millones|00 millones|000 millones|0 mil millones|00 mil millones|000 mil millones|one~0 billón;other~0 billones|00 billones|000 billones
        Mw=enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre
        Ma=ene|feb|mar|abr|may|jun|jul|ago|sept|oct|nov|dic
        Mn=E|F|M|A|M|J|J|A|S|O|N|D
        Ew=domingo|lunes|martes|miércoles|jueves|viernes|sábado
        Ea=dom|lun|mar|mié|jue|vie|sáb
        En=D|L|M|X|J|V|S
        Es=DO|LU|MA|MI|JU|VI|SA
        Qw=1.er trimestre|2.º trimestre|3.er trimestre|4.º trimestre
        Qa=T1|T2|T3|T4
        Qn=1|2|3|4
        Gw=antes de Cristo|después de Cristo
        Ga=a. C.|d. C.
        Gn=a. C.|d. C.
        Bw=afternoon1~de la tarde|morning1~de la madrugada|morning2~de la mañana|night1~de la noche|noon~del mediodía
        Ba=afternoon1~de la tarde|morning1~de la madrugada|morning2~de la mañana|night1~de la noche|noon~del mediodía
        Bn=afternoon1~de la tarde|morning1~de la madrugada|morning2~de la mañana|night1~de la noche|noon~del mediodía
        aw=a. m.|p. m.
        an=a.m.|p.m.
        D=H:mm:ss (zzzz)|H:mm:ss z|H:mm:ss|H:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, H:mm|EHms~E, H:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmsvvvv~H:mm:ss (vvvv)|Hmv~H:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMd~d/M|MMdd~d/M|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~EEE, d/M/y|yMM~M/y|yMMM~MMM y|yMMMEd~EEE, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ 'de' y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|año|trimestre|mes|semana|día de la semana|día|hora|minuto|segundo|zona horaria
        rwyear=-1~el año pasado|0~este año|1~el próximo año|+one~dentro de {0} año|+other~dentro de {0} años|-one~hace {0} año|-other~hace {0} años
        rsyear=-1~el año pasado|0~este año|1~el próximo año|+one~dentro de {0} a|+other~dentro de {0} a|-one~hace {0} a|-other~hace {0} a
        rnyear=-1~el año pasado|0~este año|1~el próximo año|+one~dentro de {0} a|+other~dentro de {0} a|-one~hace {0} a|-other~hace {0} a
        rwmonth=-1~el mes pasado|0~este mes|1~el próximo mes|+one~dentro de {0} mes|+other~dentro de {0} meses|-one~hace {0} mes|-other~hace {0} meses
        rsmonth=-1~el mes pasado|0~este mes|1~el próximo mes|+one~dentro de {0} m|+other~dentro de {0} m|-one~hace {0} m|-other~hace {0} m
        rnmonth=-1~el mes pasado|0~este mes|1~el próximo mes|+one~dentro de {0} m|+other~dentro de {0} m|-one~hace {0} m|-other~hace {0} m
        rwweek=-1~la semana pasada|0~esta semana|1~la próxima semana|+one~dentro de {0} semana|+other~dentro de {0} semanas|-one~hace {0} semana|-other~hace {0} semanas
        rsweek=-1~sem. ant.|0~esta sem.|1~próx. sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rnweek=-1~sem. ant.|0~esta sem.|1~próx. sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rwday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        rsday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} d|+other~dentro de {0} d|-one~hace {0} d|-other~hace {0} d
        rnday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} d|+other~dentro de {0} d|-one~hace {0} d|-other~hace {0} d
        rwhour=0~esta hora|+one~dentro de {0} hora|+other~dentro de {0} horas|-one~hace {0} hora|-other~hace {0} horas
        rshour=0~esta hora|+one~dentro de {0} h|+other~dentro de {0} h|-one~hace {0} h|-other~hace {0} h
        rnhour=0~esta hora|+one~dentro de {0} h|+other~dentro de {0} h|-one~hace {0} h|-other~hace {0} h
        rwminute=0~este minuto|+one~dentro de {0} minuto|+other~dentro de {0} minutos|-one~hace {0} minuto|-other~hace {0} minutos
        rsminute=0~este minuto|+one~dentro de {0} min|+other~dentro de {0} min|-one~hace {0} min|-other~hace {0} min
        rnminute=0~este minuto|+one~dentro de {0} min|+other~dentro de {0} min|-one~hace {0} min|-other~hace {0} min
        rwsecond=0~ahora|+one~dentro de {0} segundo|+other~dentro de {0} segundos|-one~hace {0} segundo|-other~hace {0} segundos
        rssecond=0~ahora|+one~dentro de {0} s|+other~dentro de {0} s|-one~hace {0} s|-other~hace {0} s
        rnsecond=0~ahora|+one~dentro de {0} s|+other~dentro de {0} s|-one~hace {0} s|-other~hace {0} s
        rwquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~dentro de {0} trimestre|+other~dentro de {0} trimestres|-one~hace {0} trimestre|-other~hace {0} trimestres
        rsquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~dentro de {0} trim.|+other~dentro de {0} trim.|-one~hace {0} trim.|-other~hace {0} trim.
        rnquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~dentro de {0} trim.|+other~dentro de {0} trim.|-one~hace {0} trim.|-other~hace {0} trim.
        uwyear=one~{0} año|other~{0} años
        usyear={0} a
        unyear={0} a
        uwmonth=one~{0} mes|other~{0} meses
        usmonth={0} m.
        unmonth={0} m
        uwweek=one~{0} semana|other~{0} semanas
        usweek={0} sem.
        unweek={0} sem
        uwday=one~{0} día|other~{0} días
        usday={0} d
        unday={0} d
        uwhour=one~{0} hora|other~{0} horas
        ushour={0} h
        unhour={0} h
        uwminute=one~{0} minuto|other~{0} minutos
        usminute={0} min
        unminute={0} min
        uwsecond=one~{0} segundo|other~{0} segundos
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=one~{0} milisegundo|other~{0} milisegundos
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} microsegundo|other~{0} microsegundos
        usmicrosecond={0} μs
        unmicrosecond={0}μs
        uwnanosecond=one~{0} nanosegundo|other~{0} nanosegundos
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte=one~{0} byte|other~{0} bytes
        usbyte={0} B
        unbyte={0}B
        uwkilobyte=one~{0} kilobyte|other~{0} kilobytes
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte=one~{0} megabyte|other~{0} megabytes
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte=one~{0} gigabyte|other~{0} gigabytes
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte=one~{0} terabyte|other~{0} terabytes
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte=one~{0} petabyte|other~{0} petabytes
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        las={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        lan={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        low={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        los={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        lon={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        luw={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        lus={0} y {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cEUR=€|€|euro|one~euro;other~euros
        cGBP=GBP|£|libra esterlina|one~libra esterlina;other~libras esterlinas
        cJPY=JPY|¥|yen japonés|one~yen japonés;other~yenes japoneses
        cBRL=BRL|R$|real brasileño|one~real brasileño;other~reales brasileños
        cCNY=CNY|¥|yuan renminbi|one~yuan renminbi;other~yuanes renminbi
        cINR=INR|₹|rupia india|one~rupia india;other~rupias indias
        cCAD=CAD|$|dólar canadiense|one~dólar canadiense;other~dólares canadienses
        cAUD=AUD|$|dólar australiano|one~dólar australiano;other~dólares australianos
        cMXN=MXN|$|peso mexicano|one~peso mexicano;other~pesos mexicanos
        cKRW=KRW|₩|won surcoreano|one~won surcoreano;other~wons surcoreanos
        cCHF=CHF||franco suizo|one~franco suizo;other~francos suizos
        cSEK=SEK|kr|corona sueca|one~corona sueca;other~coronas suecas
        cNOK=NOK|kr|corona noruega|one~corona noruega;other~coronas noruegas
        cDKK=DKK|kr|corona danesa|one~corona danesa;other~coronas danesas
        cPLN=PLN|zł|esloti polaco|one~esloti polaco;other~eslotis polacos
        cCZK=CZK|Kč|corona checa|one~corona checa;other~coronas checas
        cHUF=HUF|Ft|forinto húngaro|one~forinto húngaro;other~forintos húngaros
        cTRY=TRY|₺|lira turca|one~lira turca;other~liras turcas
        cRUB=RUB|₽|rublo ruso|one~rublo ruso;other~rublos rusos
        cUAH=UAH|₴|grivna ucraniana|one~grivna ucraniana;other~grivnas ucranianas
        cILS=ILS|₪|nuevo séquel israelí|one~nuevo séquel israelí;other~nuevos séqueles israelíes
        cZAR=ZAR|R|rand sudafricano|one~rand sudafricano;other~rands sudafricanos
        cARS=ARS|$|peso argentino|one~peso argentino;other~pesos argentinos
        cCLP=CLP|$|peso chileno|one~peso chileno;other~pesos chilenos
        cCOP=COP|$|peso colombiano|one~peso colombiano;other~pesos colombianos
        cPEN=PEN||sol peruano|one~sol peruano;other~soles peruanos
        cNZD=NZD|$|dólar neozelandés|one~dólar neozelandés;other~dólares neozelandeses
        cHKD=HKD|$|dólar hongkonés|one~dólar hongkonés;other~dólares hongkoneses
        cSGD=SGD|$|dólar singapurense|one~dólar singapurense;other~dólares singapurenses
        cTWD=TWD|NT$|nuevo dólar taiwanés|one~nuevo dólar taiwanés;other~nuevos dólares taiwaneses
        cTHB=฿|฿|bat tailandés|one~bat tailandés;other~bats tailandeses
        cIDR=IDR|Rp|rupia indonesia|one~rupia indonesia;other~rupias indonesias
        cMYR=MYR|RM|ringit malasio|one~ringit malasio;other~ringits malasios
        cPHP=PHP|₱|peso filipino|one~peso filipino;other~pesos filipinos
        cVND=₫|₫|dong vietnamita|one~dong vietnamita;other~dongs vietnamitas
        cSAR=SAR||rial saudí|one~rial saudí;other~riales saudíes
        cAED=AED||dírham de los Emiratos Árabes Unidos|one~dírham de los Emiratos Árabes Unidos;other~dírhams de los Emiratos Árabes Unidos
        cEGP=EGP|EGP|libra egipcia|one~libra egipcia;other~libras egipcias
        cNGN=NGN|₦|naira nigeriano|one~naira nigeriano;other~nairas nigerianos
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|hora de {0}|horario estándar de {0}|horario de verano de {0}
        zAmerica_Eastern=hora oriental|hora estándar oriental|hora de verano oriental|||
        zAmerica_Central=hora central|hora estándar central|hora de verano central|||
        zAmerica_Mountain=hora de las Montañas Rocosas|hora estándar de las Montañas Rocosas|hora de verano de las Montañas Rocosas|||
        zAmerica_Pacific=hora del Pacífico|hora estándar del Pacífico|hora de verano del Pacífico|||
        zAlaska=hora de Alaska|hora estándar de Alaska|hora de verano de Alaska|||
        zHawaii_Aleutian=hora de Hawái-Aleutianas|hora estándar de Hawái-Aleutianas|hora de verano de Hawái-Aleutianas|||
        zAtlantic=hora del Atlántico|hora estándar del Atlántico|hora de verano del Atlántico|||
        zBrasilia=hora de Brasilia|hora estándar de Brasilia|hora de verano de Brasilia|||
        zArgentina=hora de Argentina|hora estándar de Argentina|hora de verano de Argentina|||
        zChile=hora de Chile|hora estándar de Chile|hora de verano de Chile|||
        zColombia=hora de Colombia|hora estándar de Colombia|hora de verano de Colombia|||
        zGMT=|hora del meridiano de Greenwich|||GMT|
        zEurope_Western=hora de Europa occidental|hora estándar de Europa occidental|hora de verano de Europa occidental|WET|WET|WEST
        zEurope_Central=hora de Europa central|hora estándar de Europa central|hora de verano de Europa central|CET|CET|CEST
        zEurope_Eastern=hora de Europa oriental|hora estándar de Europa oriental|hora de verano de Europa oriental|EET|EET|EEST
        zMoscow=hora de Moscú|hora estándar de Moscú|hora de verano de Moscú|||
        zIsrael=hora de Israel|hora estándar de Israel|hora de verano de Israel|||
        zGulf=|hora estándar del Golfo||||
        zIndia=|hora estándar de la India||||
        zPakistan=hora de Pakistán|hora estándar de Pakistán|hora de verano de Pakistán|||
        zIndochina=|hora de Indochina||||
        zChina=hora de China|hora estándar de China|hora de verano de China|||
        zHong_Kong=hora de Hong Kong|hora estándar de Hong Kong|hora de verano de Hong Kong|||
        zSingapore=|hora de Singapur||||
        zJapan=hora de Japón|hora estándar de Japón|hora de verano de Japón|||
        zKorea=hora de Corea|hora estándar de Corea|hora de verano de Corea|||
        zAustralia_Western=hora de Australia occidental|hora estándar de Australia occidental|hora de verano de Australia occidental|||
        zAustralia_Central=hora de Australia central|hora estándar de Australia central|hora de verano de Australia central|||
        zAustralia_Eastern=hora de Australia oriental|hora estándar de Australia oriental|hora de verano de Australia oriental|||
        zLord_Howe=hora de Lord Howe|hora estándar de Lord Howe|hora de verano de Lord Howe|||
        zNew_Zealand=hora de Nueva Zelanda|hora estándar de Nueva Zelanda|hora de verano de Nueva Zelanda|||
        zAfrica_Southern=|hora de Sudáfrica||||
        zAfrica_Western=hora de África occidental|hora estándar de África occidental|hora de verano de África occidental|||
        zAfrica_Eastern=|hora de África oriental||||
        zOwn=tiempo universal coordinado|hora de verano británica|hora de verano de Irlanda|
        Nl=aa~afar|af~afrikáans|am~amárico|ar~árabe|as~asamés|az~azerbaiyano|be~bielorruso|bg~búlgaro|bn~bengalí|bo~tibetano|bs~bosnio|ca~catalán|cs~checo|cy~galés|da~danés|de~alemán|el~griego|en~inglés|eo~esperanto|es~español|et~estonio|eu~euskera|fa~persa|fi~finés|fil~filipino|fr~francés|ga~irlandés|gl~gallego|gu~guyaratí|he~hebreo|hi~hindi|hr~croata|hu~húngaro|hy~armenio|id~indonesio|is~islandés|it~italiano|ja~japonés|jv~javanés|ka~georgiano|kk~kazajo|km~jemer|kn~canarés|ko~coreano|ku~kurdo|ky~kirguís|la~latín|lb~luxemburgués|lo~lao|lt~lituano|lv~letón|mg~malgache|mi~maorí|mk~macedonio|ml~malayálam|mn~mongol|mr~maratí|ms~malayo|mt~maltés|my~birmano|nb~noruego bokmal|ne~nepalí|nl~neerlandés|nn~noruego nynorsk|no~noruego|or~oriya|pa~panyabí|pl~polaco|ps~pastún|pt~portugués|qu~quechua|ro~rumano|ru~ruso|rw~kinyarwanda|sa~sánscrito|sd~sindi|si~cingalés|sk~eslovaco|sl~esloveno|so~somalí|sq~albanés|sr~serbio|su~sundanés|sv~sueco|sw~suajili|ta~tamil|te~telugu|tg~tayiko|th~tailandés|tk~turcomano|tl~tagalo|tr~turco|tt~tártaro|ug~uigur|uk~ucraniano|ur~urdu|uz~uzbeko|vi~vietnamita|wo~wólof|xh~xhosa|yi~yidis|yo~yoruba|yue~cantonés|zh~chino|zh_Hans~chino simplificado|zh_Hant~chino tradicional|zu~zulú
        Nr=001~Mundo|150~Europa|419~Latinoamérica|AC~Isla de la Ascensión|AD~Andorra|AE~Emiratos Árabes Unidos|AF~Afganistán|AG~Antigua y Barbuda|AI~Anguila|AL~Albania|AM~Armenia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Austria|AU~Australia|AW~Aruba|AX~Islas Aland|AZ~Azerbaiyán|BA~Bosnia y Herzegovina|BB~Barbados|BD~Bangladés|BE~Bélgica|BF~Burkina Faso|BG~Bulgaria|BH~Baréin|BI~Burundi|BJ~Benín|BL~San Bartolomé|BM~Bermudas|BN~Brunéi|BO~Bolivia|BQ~Caribe neerlandés|BR~Brasil|BS~Bahamas|BT~Bután|BV~Isla Bouvet|BW~Botsuana|BY~Bielorrusia|BZ~Belice|CA~Canadá|CC~Islas Cocos|CD~República Democrática del Congo|CF~República Centroafricana|CG~Congo|CH~Suiza|CI~Côte d’Ivoire|CK~Islas Cook|CL~Chile|CM~Camerún|CN~China continental|CO~Colombia|CP~Isla Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curazao|CX~Isla de Navidad|CY~Chipre|CZ~Chequia|DE~Alemania|DG~Diego García|DJ~Yibuti|DK~Dinamarca|DM~Dominica|DO~República Dominicana|DZ~Argelia|EA~Ceuta y Melilla|EC~Ecuador|EE~Estonia|EG~Egipto|EH~Sáhara Occidental|ER~Eritrea|ES~España|ET~Etiopía|EU~Unión Europea|EZ~zona del euro|FI~Finlandia|FJ~Fiyi|FK~Islas Malvinas|FM~Micronesia|FO~Islas Feroe|FR~Francia|GA~Gabón|GB~Reino Unido|GD~Granada|GE~Georgia|GF~Guayana Francesa|GG~Guernesey|GH~Ghana|GI~Gibraltar|GL~Groenlandia|GM~Gambia|GN~Guinea|GP~Guadalupe|GQ~Guinea Ecuatorial|GR~Grecia|GS~Islas Georgia del Sur y Sandwich del Sur|GT~Guatemala|GU~Guam|GW~Guinea-Bisáu|GY~Guyana|HK~Hong Kong|HM~Islas Heard y McDonald|HN~Honduras|HR~Croacia|HT~Haití|HU~Hungría|IC~Canarias|ID~Indonesia|IE~Irlanda|IL~Israel|IM~Isla de Man|IN~India|IO~Archipiélago de Chagos|IQ~Irak|IR~Irán|IS~Islandia|IT~Italia|JE~Jersey|JM~Jamaica|JO~Jordania|JP~Japón|KE~Kenia|KG~Kirguistán|KH~Camboya|KI~Kiribati|KM~Comoras|KN~San Cristóbal y Nieves|KP~Corea del Norte|KR~Corea del Sur|KW~Kuwait|KY~Islas Caimán|KZ~Kazajistán|LA~Laos|LB~Líbano|LC~Santa Lucía|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesoto|LT~Lituania|LU~Luxemburgo|LV~Letonia|LY~Libia|MA~Marruecos|MC~Mónaco|MD~Moldavia|ME~Montenegro|MF~San Martín|MG~Madagascar|MH~Islas Marshall|MK~Macedonia del Norte|ML~Mali|MM~Myanmar (Birmania)|MN~Mongolia|MO~Macao|MP~Islas Marianas del Norte|MQ~Martinica|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauricio|MV~Maldivas|MW~Malaui|MX~México|MY~Malasia|MZ~Mozambique|NA~Namibia|NC~Nueva Caledonia|NE~Níger|NF~Isla Norfolk|NG~Nigeria|NI~Nicaragua|NL~Países Bajos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nueva Zelanda|OM~Omán|PA~Panamá|PE~Perú|PF~Polinesia Francesa|PG~Papúa Nueva Guinea|PH~Filipinas|PK~Pakistán|PL~Polonia|PM~San Pedro y Miquelón|PN~Islas Pitcairn|PR~Puerto Rico|PS~Territorios Palestinos|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Catar|QO~Territorios alejados de Oceanía|RE~Reunión|RO~Rumanía|RS~Serbia|RU~Rusia|RW~Ruanda|SA~Arabia Saudí|SB~Islas Salomón|SC~Seychelles|SD~Sudán|SE~Suecia|SG~Singapur|SH~Santa Elena|SI~Eslovenia|SJ~Svalbard y Jan Mayen|SK~Eslovaquia|SL~Sierra Leona|SM~San Marino|SN~Senegal|SO~Somalia|SR~Surinam|SS~Sudán del Sur|ST~Santo Tomé y Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Siria|SZ~Esuatini|TA~Tristán de Acuña|TC~Islas Turcas y Caicos|TD~Chad|TF~Territorios Australes Franceses|TG~Togo|TH~Tailandia|TJ~Tayikistán|TK~Tokelau|TL~Timor Oriental|TM~Turkmenistán|TN~Túnez|TO~Tonga|TR~Turquía|TT~Trinidad y Tobago|TV~Tuvalu|TW~Taiwán|TZ~Tanzania|UA~Ucrania|UG~Uganda|UM~Islas menores alejadas de EE. UU.|UN~Naciones Unidas|US~Estados Unidos|UY~Uruguay|UZ~Uzbekistán|VA~Ciudad del Vaticano|VC~San Vicente y las Granadinas|VE~Venezuela|VG~Islas Vírgenes Británicas|VI~Islas Vírgenes de EE. UU.|VN~Vietnam|VU~Vanuatu|WF~Wallis y Futuna|WS~Samoa|XA~Pseudoacentos|XB~Pseudobidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~Sudáfrica|ZM~Zambia|ZW~Zimbabue|ZZ~Región desconocida
        cXXX=¤|¤|moneda desconocida
        Nv=Ordenador
        Ns=Latn~latino|Cyrl~cirílico|Arab~árabe|Hans~han simplificado|Hant~han tradicional|Jpan~japonés|Kore~coreano|Grek~griego|Hebr~hebreo|Deva~devanagari|Thai~tailandés
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        Dt=|{1} 'a' 'las' {0}||
        """#
    private static let es_419 = #"""
        <es
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00
        ks=0 K|00 k|000 k|0 M|00 M|000 M|0k M|00k M|000k M|0 B|00 B|000 B
        En=D|L|M|M|J|V|S
        Qw=1.º trimestre|2.º trimestre|3.º trimestre|4.º trimestre
        Ga=a.C.|d.C.
        Gn=a.C.|d.C.
        aw=a.m.|p.m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        rsweek=-1~sem. pas.|0~esta sem.|1~próx. sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rnweek=-1~sem. pas.|0~esta sem.|1~próx. sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rsday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        rnday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        usyear=one~{0} a.|other~{0} aa.
        unyear=one~{0}a.|other~{0}aa.
        usmonth=one~{0} m.|other~{0} mm.
        unmonth=one~{0}m.|other~{0}mm.
        usweek=one~{0} sem.|other~{0} sems.
        unweek=one~{0}sem.|other~{0}sems.
        usday=one~{0} d.|other~{0} dd.
        unday=one~{0}d.|other~{0}dd.
        usbyte={0} byte
        cUSD=USD|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cEUR=EUR|€|euro|one~euro;other~euros
        cTHB=THB|฿|baht tailandes|one~baht tailandes;other~bahts tailandeses
        cVND=VND|₫|dong vietnamita|one~dong vietnamita;other~dongs vietnamitas
        cEGP=EGP|E£|libra egipcia|one~libra egipcia;other~libras egipcias
        z=GMT{0}|GMT|+HH:mm;-HH:mm|hora de {0}|hora estándar de {0}|hora de verano de {0}
        zAmerica_Mountain=hora de la montaña|hora estándar de la montaña|hora de verano de la montaña|||
        zGMT=|hora del meridiano de Greenwich||||
        zEurope_Western=hora de Europa del Oeste|hora estándar de Europa del Oeste|hora de verano de Europa del Oeste|||
        zEurope_Central=hora de Europa central|hora estándar de Europa central|hora de verano de Europa central|||
        zEurope_Eastern=hora de Europa del Este|hora estándar de Europa del Este|hora de verano de Europa del Este|||
        zIndia=|hora de India||||
        zOwn=hora universal coordinada|hora de verano británica|hora estándar de Irlanda|
        Nl=aa~afar|af~afrikáans|am~amárico|ar~árabe|as~asamés|az~azerbaiyano|be~bielorruso|bg~búlgaro|bn~bengalí|bo~tibetano|bs~bosnio|ca~catalán|cs~checo|cy~galés|da~danés|de~alemán|el~griego|en~inglés|eo~esperanto|es~español|et~estonio|eu~vasco|fa~persa|fi~finés|fil~filipino|fr~francés|ga~irlandés|gl~gallego|gu~gujarati|he~hebreo|hi~hindi|hr~croata|hu~húngaro|hy~armenio|id~indonesio|is~islandés|it~italiano|ja~japonés|jv~javanés|ka~georgiano|kk~kazajo|km~jemer|kn~canarés|ko~coreano|ku~kurdo|ky~kirguís|la~latín|lb~luxemburgués|lo~lao|lt~lituano|lv~letón|mg~malgache|mi~maorí|mk~macedonio|ml~malabar|mn~mongol|mr~maratí|ms~malayo|mt~maltés|my~birmano|nb~noruego bokmal|ne~nepalí|nl~neerlandés|nn~noruego nynorsk|no~noruego|or~oriya|pa~panyabí|pl~polaco|ps~pastún|pt~portugués|qu~quechua|ro~rumano|ru~ruso|rw~kinyarwanda|sa~sánscrito|sd~sindhi|si~cingalés|sk~eslovaco|sl~esloveno|so~somalí|sq~albanés|sr~serbio|su~sundanés|sv~sueco|sw~swahili|ta~tamil|te~telugu|tg~tayiko|th~tailandés|tk~turcomano|tl~tagalo|tr~turco|tt~tártaro|ug~uigur|uk~ucraniano|ur~urdu|uz~uzbeko|vi~vietnamita|wo~wólof|xh~xhosa|yi~yidis|yo~yoruba|yue~cantonés|zh~chino|zh_Hans~chino simplificado|zh_Hant~chino tradicional|zu~zulú
        Nr=001~mundo|150~Europa|419~Latinoamérica|AC~Isla Ascensión|AD~Andorra|AE~Emiratos Árabes Unidos|AF~Afganistán|AG~Antigua y Barbuda|AI~Anguila|AL~Albania|AM~Armenia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Austria|AU~Australia|AW~Aruba|AX~Islas Åland|AZ~Azerbaiyán|BA~Bosnia-Herzegovina|BB~Barbados|BD~Bangladés|BE~Bélgica|BF~Burkina Faso|BG~Bulgaria|BH~Baréin|BI~Burundi|BJ~Benín|BL~San Bartolomé|BM~Bermudas|BN~Brunéi|BO~Bolivia|BQ~Caribe neerlandés|BR~Brasil|BS~Bahamas|BT~Bután|BV~Isla Bouvet|BW~Botsuana|BY~Bielorrusia|BZ~Belice|CA~Canadá|CC~Islas Cocos|CD~República Democrática del Congo|CF~República Centroafricana|CG~República del Congo|CH~Suiza|CI~Côte d’Ivoire|CK~Islas Cook|CL~Chile|CM~Camerún|CN~China continental|CO~Colombia|CP~Isla Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curazao|CX~Isla de Navidad|CY~Chipre|CZ~Chequia|DE~Alemania|DG~Diego García|DJ~Yibuti|DK~Dinamarca|DM~Dominica|DO~República Dominicana|DZ~Argelia|EA~Ceuta y Melilla|EC~Ecuador|EE~Estonia|EG~Egipto|EH~Sáhara Occidental|ER~Eritrea|ES~España|ET~Etiopía|EU~Unión Europea|EZ~Eurozona|FI~Finlandia|FJ~Fiyi|FK~Islas Malvinas|FM~Micronesia|FO~Islas Feroe|FR~Francia|GA~Gabón|GB~Reino Unido|GD~Granada|GE~Georgia|GF~Guayana Francesa|GG~Guernesey|GH~Ghana|GI~Gibraltar|GL~Groenlandia|GM~Gambia|GN~Guinea|GP~Guadalupe|GQ~Guinea Ecuatorial|GR~Grecia|GS~Islas Georgia del Sur y Sándwich del Sur|GT~Guatemala|GU~Guam|GW~Guinea-Bisáu|GY~Guyana|HK~Hong-Kong|HM~Islas Heard y McDonald|HN~Honduras|HR~Croacia|HT~Haití|HU~Hungría|IC~Islas Canarias|ID~Indonesia|IE~Irlanda|IL~Israel|IM~Isla de Man|IN~India|IO~Archipiélago de Chagos|IQ~Irak|IR~Irán|IS~Islandia|IT~Italia|JE~Jersey|JM~Jamaica|JO~Jordania|JP~Japón|KE~Kenia|KG~Kirguistán|KH~Camboya|KI~Kiribati|KM~Comoras|KN~San Cristóbal y Nieves|KP~Corea del Norte|KR~Corea del Sur|KW~Kuwait|KY~Islas Caimán|KZ~Kazajistán|LA~Laos|LB~Líbano|LC~Santa Lucía|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesoto|LT~Lituania|LU~Luxemburgo|LV~Letonia|LY~Libia|MA~Marruecos|MC~Mónaco|MD~Moldavia|ME~Montenegro|MF~San Martín|MG~Madagascar|MH~Islas Marshall|MK~Macedonia del Norte|ML~Mali|MM~Myanmar (Birmania)|MN~Mongolia|MO~Macao|MP~Islas Marianas del Norte|MQ~Martinica|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauricio|MV~Maldivas|MW~Malaui|MX~México|MY~Malasia|MZ~Mozambique|NA~Namibia|NC~Nueva Caledonia|NE~Níger|NF~Isla Norfolk|NG~Nigeria|NI~Nicaragua|NL~Países Bajos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nueva Zelanda|OM~Omán|PA~Panamá|PE~Perú|PF~Polinesia Francesa|PG~Papúa Nueva Guinea|PH~Filipinas|PK~Pakistán|PL~Polonia|PM~San Pedro y Miquelón|PN~Islas Pitcairn|PR~Puerto Rico|PS~Territorios Palestinos|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Catar|QO~Islas Ultramarinas|RE~Reunión|RO~Rumania|RS~Serbia|RU~Rusia|RW~Ruanda|SA~Arabia Saudita|SB~Islas Salomón|SC~Seychelles|SD~Sudán|SE~Suecia|SG~Singapur|SH~Santa Elena|SI~Eslovenia|SJ~Svalbard y Jan Mayen|SK~Eslovaquia|SL~Sierra Leona|SM~San Marino|SN~Senegal|SO~Somalia|SR~Surinam|SS~Sudán del Sur|ST~Santo Tomé y Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Siria|SZ~Esuatini|TA~Tristán de Acuña|TC~Islas Turcas y Caicos|TD~Chad|TF~Territorios Australes Franceses|TG~Togo|TH~Tailandia|TJ~Tayikistán|TK~Tokelau|TL~Timor Oriental|TM~Turkmenistán|TN~Túnez|TO~Tonga|TR~Turquía|TT~Trinidad y Tobago|TV~Tuvalu|TW~Taiwán|TZ~Tanzania|UA~Ucrania|UG~Uganda|UM~Islas Ultramarinas de EE.UU.|UN~Naciones Unidas|US~Estados Unidos|UY~Uruguay|UZ~Uzbekistán|VA~Ciudad del Vaticano|VC~San Vicente y las Granadinas|VE~Venezuela|VG~Islas Vírgenes Británicas|VI~Islas Vírgenes de EE. UU.|VN~Vietnam|VU~Vanuatu|WF~Wallis y Futuna|WS~Samoa|XA~Pseudoacentos|XB~Pseudobidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~Sudáfrica|ZM~Zambia|ZW~Zimbabue|ZZ~Región desconocida
        Ns=Latn~latín|Cyrl~cirílico|Arab~árabe|Hans~han simplificado|Hant~han tradicional|Jpan~japonés|Kore~coreano|Grek~griego|Hebr~hebreo|Deva~devanagari|Thai~tailandés
        """#
    private static let es_MX = #"""
        <es_419
        ks=0 k|00 k|000 k|0 M|00 M|000 M|0k M|00 mil M|000k M|0 B|00 B|000 B
        Ma=ene|feb|mar|abr|may|jun|jul|ago|sep|oct|nov|dic
        En=d|l|m|m|j|v|s
        cn=D|L|M|M|J|V|S
        Es=do|lu|ma|mi|ju|vi|sá
        Qw=1er. trimestre|2º. trimestre|3er. trimestre|4o. trimestre
        qw=1er. trimestre|2º. trimestre|3er. trimestre|4º trimestre
        Qa=1er. trim.|2º. trim.|3er. trim.|4º trim.
        Qn=1T|2T|3T|4T
        Bn=afternoon1~de la tarde|morning1~de la madrugada|morning2~mañana|night1~de la noche|noon~del mediodía
        aw=am|pm
        an=am|pm
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E H:mm|EHms~E H:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmsvvvv~H:mm:ss (vvvv)|Hmv~H:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E d 'de' MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/MM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMM~MM/y|yMMM~MMM y|yMMMEd~EEE, d 'de' MMM 'de' y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ 'de' y
        rwyear=-1~el año pasado|0~este año|1~el año próximo|+one~dentro de {0} año|+other~dentro de {0} años|-one~hace {0} año|-other~hace {0} años
        rsyear=-1~el año pasado|0~este año|1~el año próximo|+one~en {0} a|+other~en {0} a|-one~hace {0} a|-other~hace {0} a
        rnyear=-1~el año pasado|0~este año|1~el año próximo|+one~en {0} a|+other~en {0} a|-one~hace {0} a|-other~hace {0} a
        rwmonth=-1~el mes pasado|0~este mes|1~el mes próximo|+one~en {0} mes|+other~en {0} meses|-one~hace {0} mes|-other~hace {0} meses
        rsmonth=-1~el mes pasado|0~este mes|1~el mes próximo|+one~en {0} m|+other~en {0} m|-one~hace {0} m|-other~hace {0} m
        rnmonth=-1~el mes pasado|0~este mes|1~el mes próximo|+one~en {0} m|+other~en {0} m|-one~hace {0} m|-other~hace {0} m
        rwweek=-1~la semana pasada|0~esta semana|1~la semana próxima|+one~dentro de {0} semana|+other~dentro de {0} semanas|-one~hace {0} semana|-other~hace {0} semanas
        rsweek=-1~sem. pas.|0~esta sem.|1~próx. sem.|+one~en {0} sem.|+other~en {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rnweek=-1~sem. pas.|0~esta sem.|1~próx. sem.|+one~en {0} sem.|+other~en {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rwday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        rsday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~en {0} día|+other~en {0} días|-one~hace {0} día|-other~hace {0} días
        rnday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~+{0} día|+other~+{0} días|-one~-{0} día|-other~-{0} días
        rshour=0~esta hora|+one~en {0} h|+other~en {0} n|-one~hace {0} h|-other~hace {0} h
        rnhour=0~esta hora|+one~en {0} h|+other~en {0} n|-one~hace {0} h|-other~hace {0} h
        rsminute=0~este minuto|+one~en {0} min|+other~en {0} min|-one~hace {0} min|-other~hace {0} min
        rnminute=0~este minuto|+one~en {0} min|+other~en {0} min|-one~hace {0} min|-other~hace {0} min
        rssecond=0~ahora|+one~en {0} s|+other~en {0} s|-one~hace {0} s|-other~hace {0} s
        rnsecond=0~ahora|+one~+{0} s|+other~+{0} s|-one~hace {0} s|-other~hace {0} s
        rwquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~en {0} trimestre|+other~dentro de {0} trimetres|-one~hace {0} trimestre|-other~hace {0} trimestres
        rsquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~en {0} trim.|+other~en {0} trim|-one~hace {0} trim.|-other~hace {0} trim.
        rnquarter=-1~el trimestre pasado|0~este trimestre|1~el próximo trimestre|+one~en {0} trim.|+other~en {0} trim.|-one~hace {0} trim.|-other~hace {0} trim.
        usyear={0} a
        unyear={0}a
        usmonth=one~{0} m.|other~{0} m
        unmonth={0}m
        usweek=one~{0} sem.|other~{0} sem
        unweek={0}sem
        usday=one~{0} día|other~{0} días
        unday={0}d
        usbyte=one~{0} B|other~{0} byte
        ungigabyte=one~{0} GB|other~{0}GB
        unterabyte=one~{0} TB|other~{0}TB
        cMXN=$|$|peso mexicano|one~peso mexicano;other~pesos mexicanos
        cTHB=THB|฿|baht tailandés|one~baht tailandés;other~bahts tailandeses
        zEurope_Western=hora de Europa occidental|hora estándar de Europa occidental|hora de verano de Europa occidental|||
        zEurope_Eastern=hora de Europa oriental|hora estándar de Europa oriental|hora de verano de Europa oriental|||
        Nl=aa~afar|af~afrikáans|am~amárico|ar~árabe|as~asamés|az~azerbaiyano|be~bielorruso|bg~búlgaro|bn~bengalí|bo~tibetano|bs~bosnio|ca~catalán|cs~checo|cy~galés|da~danés|de~alemán|el~griego|en~inglés|eo~esperanto|es~español|et~estonio|eu~euskera|fa~persa|fi~finés|fil~filipino|fr~francés|ga~irlandés|gl~gallego|gu~gujarati|he~hebreo|hi~hindi|hr~croata|hu~húngaro|hy~armenio|id~indonesio|is~islandés|it~italiano|ja~japonés|jv~javanés|ka~georgiano|kk~kazajo|km~jemer|kn~canarés|ko~coreano|ku~kurdo|ky~kirguís|la~latín|lb~luxemburgués|lo~lao|lt~lituano|lv~letón|mg~malgache|mi~maorí|mk~macedonio|ml~malabar|mn~mongol|mr~maratí|ms~malayo|mt~maltés|my~birmano|nb~noruego bokmal|ne~nepalí|nl~neerlandés|nn~noruego nynorsk|no~noruego|or~oriya|pa~punyabí|pl~polaco|ps~pastún|pt~portugués|qu~quechua|ro~rumano|ru~ruso|rw~kinyarwanda|sa~sánscrito|sd~sindhi|si~cingalés|sk~eslovaco|sl~esloveno|so~somalí|sq~albanés|sr~serbio|su~sundanés|sv~sueco|sw~suajili|ta~tamil|te~telugu|tg~tayiko|th~tailandés|tk~turcomano|tl~tagalo|tr~turco|tt~tártaro|ug~uigur|uk~ucraniano|ur~urdu|uz~uzbeko|vi~vietnamita|wo~wólof|xh~xhosa|yi~yidis|yo~yoruba|yue~cantonés|zh~chino|zh_Hans~chino simplificado|zh_Hant~chino tradicional|zu~zulú
        Nr=001~mundo|150~Europa|419~Latinoamérica|AC~Isla Ascensión|AD~Andorra|AE~Emiratos Árabes Unidos|AF~Afganistán|AG~Antigua y Barbuda|AI~Anguila|AL~Albania|AM~Armenia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Austria|AU~Australia|AW~Aruba|AX~Islas Åland|AZ~Azerbaiyán|BA~Bosnia y Herzegovina|BB~Barbados|BD~Bangladés|BE~Bélgica|BF~Burkina Faso|BG~Bulgaria|BH~Baréin|BI~Burundi|BJ~Benín|BL~San Bartolomé|BM~Bermudas|BN~Brunéi|BO~Bolivia|BQ~Caribe neerlandés|BR~Brasil|BS~Bahamas|BT~Bután|BV~Isla Bouvet|BW~Botsuana|BY~Bielorrusia|BZ~Belice|CA~Canadá|CC~Islas Cocos|CD~República Democrática del Congo|CF~República Centroafricana|CG~República del Congo|CH~Suiza|CI~Côte d’Ivoire|CK~Islas Cook|CL~Chile|CM~Camerún|CN~China continental|CO~Colombia|CP~Isla Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curazao|CX~Isla de Navidad|CY~Chipre|CZ~Chequia|DE~Alemania|DG~Diego García|DJ~Yibuti|DK~Dinamarca|DM~Dominica|DO~República Dominicana|DZ~Argelia|EA~Ceuta y Melilla|EC~Ecuador|EE~Estonia|EG~Egipto|EH~Sáhara Occidental|ER~Eritrea|ES~España|ET~Etiopía|EU~Unión Europea|EZ~Eurozona|FI~Finlandia|FJ~Fiyi|FK~Islas Malvinas|FM~Micronesia|FO~Islas Feroe|FR~Francia|GA~Gabón|GB~Reino Unido|GD~Granada|GE~Georgia|GF~Guayana Francesa|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Groenlandia|GM~Gambia|GN~Guinea|GP~Guadalupe|GQ~Guinea Ecuatorial|GR~Grecia|GS~Islas Georgia del Sur y Sándwich del Sur|GT~Guatemala|GU~Guam|GW~Guinea-Bisáu|GY~Guyana|HK~Hong-Kong|HM~Islas Heard y McDonald|HN~Honduras|HR~Croacia|HT~Haití|HU~Hungría|IC~Islas Canarias|ID~Indonesia|IE~Irlanda|IL~Israel|IM~Isla de Man|IN~India|IO~Archipiélago de Chagos|IQ~Irak|IR~Irán|IS~Islandia|IT~Italia|JE~Jersey|JM~Jamaica|JO~Jordania|JP~Japón|KE~Kenia|KG~Kirguistán|KH~Camboya|KI~Kiribati|KM~Comoras|KN~San Cristóbal y Nieves|KP~Corea del Norte|KR~Corea del Sur|KW~Kuwait|KY~Islas Caimán|KZ~Kazajistán|LA~Laos|LB~Líbano|LC~Santa Lucía|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesoto|LT~Lituania|LU~Luxemburgo|LV~Letonia|LY~Libia|MA~Marruecos|MC~Mónaco|MD~Moldavia|ME~Montenegro|MF~San Martín|MG~Madagascar|MH~Islas Marshall|MK~Macedonia del Norte|ML~Mali|MM~Myanmar (Birmania)|MN~Mongolia|MO~Macao|MP~Islas Marianas del Norte|MQ~Martinica|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauricio|MV~Maldivas|MW~Malaui|MX~México|MY~Malasia|MZ~Mozambique|NA~Namibia|NC~Nueva Caledonia|NE~Níger|NF~Isla Norfolk|NG~Nigeria|NI~Nicaragua|NL~Países Bajos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nueva Zelanda|OM~Omán|PA~Panamá|PE~Perú|PF~Polinesia Francesa|PG~Papúa Nueva Guinea|PH~Filipinas|PK~Pakistán|PL~Polonia|PM~San Pedro y Miquelón|PN~Islas Pitcairn|PR~Puerto Rico|PS~Territorios Palestinos|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Catar|QO~Islas Ultramarinas|RE~Reunión|RO~Rumania|RS~Serbia|RU~Rusia|RW~Ruanda|SA~Arabia Saudita|SB~Islas Salomón|SC~Seychelles|SD~Sudán|SE~Suecia|SG~Singapur|SH~Santa Elena|SI~Eslovenia|SJ~Svalbard y Jan Mayen|SK~Eslovaquia|SL~Sierra Leona|SM~San Marino|SN~Senegal|SO~Somalia|SR~Surinam|SS~Sudán del Sur|ST~Santo Tomé y Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Siria|SZ~Eswatini|TA~Tristán de Acuña|TC~Islas Turcas y Caicos|TD~Chad|TF~Territorios Australes Franceses|TG~Togo|TH~Tailandia|TJ~Tayikistán|TK~Tokelau|TL~Timor Oriental|TM~Turkmenistán|TN~Túnez|TO~Tonga|TR~Turquía|TT~Trinidad y Tobago|TV~Tuvalu|TW~Taiwán|TZ~Tanzania|UA~Ucrania|UG~Uganda|UM~Islas menores alejadas de EE. UU.|UN~Naciones Unidas|US~Estados Unidos|UY~Uruguay|UZ~Uzbekistán|VA~Ciudad del Vaticano|VC~San Vicente y las Granadinas|VE~Venezuela|VG~Islas Vírgenes Británicas|VI~Islas Vírgenes de EE. UU.|VN~Vietnam|VU~Vanuatu|WF~Wallis y Futuna|WS~Samoa|XA~Pseudoacentos|XB~Pseudobidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~Sudáfrica|ZM~Zambia|ZW~Zimbabue|ZZ~Región desconocida
        """#
    private static let es_US = #"""
        <es_419
        ks=0 K|00 K|000 K|0 M|00 M|000 M|0k M|00k M|000k M|0 B|00 B|000 B
        Qw=1er trimestre|2.º trimestre|3er trimestre|4.º trimestre
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, MMMM d, y|MMMM d, y|MMM d, y|M/d/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, MMM d, y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~MMM d, y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss (vvvv)|Hmv~HH:mm v|M~L|MEd~E, MM/dd|MMM~LLL|MMMEd~E, MMM d|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~MMM d|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~M/d|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E, M/d/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, MMM d, y|yMMMM~MMMM 'de' y|yMMMMEd~E, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~MMM d, y|yMd~M/d/y|yQQQ~QQQ y|yQQQQ~QQQQ 'de' y
        rsweek=-1~sem. pasada|0~esta sem.|1~próxima sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        rnweek=-1~sem. pasada|0~esta sem.|1~próxima sem.|+one~dentro de {0} sem.|+other~dentro de {0} sem.|-one~hace {0} sem.|-other~hace {0} sem.
        usyear={0} a
        unyear={0}a
        usmonth={0} m
        unmonth={0}m
        usweek={0} sem
        unweek={0}sem
        usday=one~{0} día|other~{0} días
        unday={0}d
        cUSD=$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cEUR=€|€|euro|one~euro;other~euros
        cGBP=£|£|libra esterlina|one~libra esterlina;other~libras esterlinas
        cJPY=¥|¥|yen japonés|one~yen japonés;other~yenes japoneses
        cCAD=CA$|$|dólar canadiense|one~dólar canadiense;other~dólares canadienses
        cTHB=THB|฿|bat|one~bat;other~bats
        zAmerica_Eastern=hora oriental|hora estándar oriental|hora de verano oriental|ET|EST|EDT
        zAmerica_Central=hora central|hora estándar central|hora de verano central|CT|CST|CDT
        zAmerica_Mountain=hora de las Montañas Rocosas|hora estándar de las Montañas Rocosas|hora de verano de las Montañas Rocosas|MT|MST|MDT
        zAmerica_Pacific=hora del Pacífico|hora estándar del Pacífico|hora de verano del Pacífico|PT|PST|PDT
        zAlaska=hora de Alaska|hora estándar de Alaska|hora de verano de Alaska|AKT|AKST|AKDT
        zHawaii_Aleutian=hora de Hawái-Aleutianas|hora estándar de Hawái-Aleutianas|hora de verano de Hawái-Aleutianas|HAT|HAST|HADT
        zAtlantic=hora del Atlántico|hora estándar del Atlántico|hora de verano del Atlántico|AT|AST|ADT
        zEurope_Western=hora de Europa occidental|hora estándar de Europa occidental|hora de verano de Europa occidental|||
        zEurope_Eastern=hora de Europa oriental|hora estándar de Europa oriental|hora de verano de Europa oriental|||
        Nl=aa~afar|af~afrikáans|am~amárico|ar~árabe|as~asamés|az~azerbaiyano|be~bielorruso|bg~búlgaro|bn~bengalí|bo~tibetano|bs~bosnio|ca~catalán|cs~checo|cy~galés|da~danés|de~alemán|el~griego|en~inglés|eo~esperanto|es~español|et~estonio|eu~euskera|fa~persa|fi~finés|fil~filipino|fr~francés|ga~irlandés|gl~gallego|gu~gurayatí|he~hebreo|hi~hindi|hr~croata|hu~húngaro|hy~armenio|id~indonesio|is~islandés|it~italiano|ja~japonés|jv~javanés|ka~georgiano|kk~kazajo|km~jemer|kn~canarés|ko~coreano|ku~kurdo|ky~kirguís|la~latín|lb~luxemburgués|lo~lao|lt~lituano|lv~letón|mg~malgache|mi~maorí|mk~macedonio|ml~malabar|mn~mongol|mr~maratí|ms~malayo|mt~maltés|my~birmano|nb~noruego bokmal|ne~nepalí|nl~neerlandés|nn~noruego nynorsk|no~noruego|or~oriya|pa~panyabí|pl~polaco|ps~pastún|pt~portugués|qu~quechua|ro~rumano|ru~ruso|rw~kinyarwanda|sa~sánscrito|sd~sindhi|si~cingalés|sk~eslovaco|sl~esloveno|so~somalí|sq~albanés|sr~serbio|su~sundanés|sv~sueco|sw~swahili|ta~tamil|te~telugu|tg~tayiko|th~tailandés|tk~turcomano|tl~tagalo|tr~turco|tt~tártaro|ug~uigur|uk~ucraniano|ur~urdu|uz~uzbeko|vi~vietnamita|wo~wólof|xh~xhosa|yi~yidis|yo~yoruba|yue~cantonés|zh~chino|zh_Hans~chino simplificado|zh_Hant~chino tradicional|zu~zulú
        Nr=001~mundo|150~Europa|419~Latinoamérica|AC~Isla de la Ascensión|AD~Andorra|AE~Emiratos Árabes Unidos|AF~Afganistán|AG~Antigua y Barbuda|AI~Anguila|AL~Albania|AM~Armenia|AO~Angola|AQ~Antártida|AR~Argentina|AS~Samoa Americana|AT~Austria|AU~Australia|AW~Aruba|AX~Islas Åland|AZ~Azerbaiyán|BA~Bosnia y Herzegovina|BB~Barbados|BD~Bangladés|BE~Bélgica|BF~Burkina Faso|BG~Bulgaria|BH~Baréin|BI~Burundi|BJ~Benín|BL~San Bartolomé|BM~Bermudas|BN~Brunéi|BO~Bolivia|BQ~Caribe neerlandés|BR~Brasil|BS~Bahamas|BT~Bután|BV~Isla Bouvet|BW~Botsuana|BY~Bielorrusia|BZ~Belice|CA~Canadá|CC~Islas Cocos|CD~República Democrática del Congo|CF~República Centroafricana|CG~República del Congo|CH~Suiza|CI~Côte d’Ivoire|CK~Islas Cook|CL~Chile|CM~Camerún|CN~China continental|CO~Colombia|CP~Isla Clipperton|CR~Costa Rica|CU~Cuba|CV~Cabo Verde|CW~Curazao|CX~Isla de Navidad|CY~Chipre|CZ~Chequia|DE~Alemania|DG~Diego García|DJ~Yibuti|DK~Dinamarca|DM~Dominica|DO~República Dominicana|DZ~Argelia|EA~Ceuta y Melilla|EC~Ecuador|EE~Estonia|EG~Egipto|EH~Sahara Occidental|ER~Eritrea|ES~España|ET~Etiopía|EU~Unión Europea|EZ~Eurozona|FI~Finlandia|FJ~Fiyi|FK~Islas Malvinas|FM~Micronesia|FO~Islas Feroe|FR~Francia|GA~Gabón|GB~Reino Unido|GD~Granada|GE~Georgia|GF~Guayana Francesa|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Groenlandia|GM~Gambia|GN~Guinea|GP~Guadalupe|GQ~Guinea Ecuatorial|GR~Grecia|GS~Islas Georgia del Sur y Sándwich del Sur|GT~Guatemala|GU~Guam|GW~Guinea-Bisáu|GY~Guyana|HK~Hong-Kong|HM~Islas Heard y McDonald|HN~Honduras|HR~Croacia|HT~Haití|HU~Hungría|IC~Islas Canarias|ID~Indonesia|IE~Irlanda|IL~Israel|IM~Isla de Man|IN~India|IO~Archipiélago de Chagos|IQ~Irak|IR~Irán|IS~Islandia|IT~Italia|JE~Jersey|JM~Jamaica|JO~Jordania|JP~Japón|KE~Kenia|KG~Kirguistán|KH~Camboya|KI~Kiribati|KM~Comoras|KN~San Cristóbal y Nieves|KP~Corea del Norte|KR~Corea del Sur|KW~Kuwait|KY~Islas Caimán|KZ~Kazajistán|LA~Laos|LB~Líbano|LC~Santa Lucía|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesoto|LT~Lituania|LU~Luxemburgo|LV~Letonia|LY~Libia|MA~Marruecos|MC~Mónaco|MD~Moldavia|ME~Montenegro|MF~San Martín|MG~Madagascar|MH~Islas Marshall|MK~Macedonia del Norte|ML~Mali|MM~Myanmar (Birmania)|MN~Mongolia|MO~Macao|MP~Islas Marianas del Norte|MQ~Martinica|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauricio|MV~Maldivas|MW~Malaui|MX~México|MY~Malasia|MZ~Mozambique|NA~Namibia|NC~Nueva Caledonia|NE~Níger|NF~Isla Norfolk|NG~Nigeria|NI~Nicaragua|NL~Países Bajos|NO~Noruega|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nueva Zelanda|OM~Omán|PA~Panamá|PE~Perú|PF~Polinesia Francesa|PG~Papúa Nueva Guinea|PH~Filipinas|PK~Pakistán|PL~Polonia|PM~San Pedro y Miquelón|PN~Islas Pitcairn|PR~Puerto Rico|PS~Territorios Palestinos|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Catar|QO~Territorios alejados de Oceanía|RE~Reunión|RO~Rumania|RS~Serbia|RU~Rusia|RW~Ruanda|SA~Arabia Saudita|SB~Islas Salomón|SC~Seychelles|SD~Sudán|SE~Suecia|SG~Singapur|SH~Santa Elena|SI~Eslovenia|SJ~Svalbard y Jan Mayen|SK~Eslovaquia|SL~Sierra Leona|SM~San Marino|SN~Senegal|SO~Somalia|SR~Surinam|SS~Sudán del Sur|ST~Santo Tomé y Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Siria|SZ~Esuatini|TA~Tristán de Acuña|TC~Islas Turcas y Caicos|TD~Chad|TF~Territorios Australes Franceses|TG~Togo|TH~Tailandia|TJ~Tayikistán|TK~Tokelau|TL~Timor Oriental|TM~Turkmenistán|TN~Túnez|TO~Tonga|TR~Turquía|TT~Trinidad y Tobago|TV~Tuvalu|TW~Taiwán|TZ~Tanzania|UA~Ucrania|UG~Uganda|UM~Islas menores alejadas de EE. UU.|UN~Naciones Unidas|US~Estados Unidos|UY~Uruguay|UZ~Uzbekistán|VA~Ciudad del Vaticano|VC~San Vicente y las Granadinas|VE~Venezuela|VG~Islas Vírgenes Británicas|VI~Islas Vírgenes de EE. UU.|VN~Vietnam|VU~Vanuatu|WF~Wallis y Futuna|WS~Samoa|XA~Pseudoacentos|XB~Pseudobidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~Sudáfrica|ZM~Zambia|ZW~Zimbabue|ZZ~Región desconocida
        """#
    private static let fr = #"""
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 k|00 k|000 k|0 M|00 M|000 M|0 Md|00 Md|000 Md|0 Bn|00 Bn|000 Bn
        kl=one~0 millier;other~0 mille|00 mille|000 mille|one~0 million;other~0 millions|one~00 million;other~00 millions|one~000 million;other~000 millions|one~0 milliard;other~0 milliards|one~00 milliard;other~00 milliards|one~000 milliard;other~000 milliards|one~0 billion;other~0 billions|one~00 billion;other~00 billions|one~000 billion;other~000 billions
        Mw=janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre
        Ma=janv.|févr.|mars|avr.|mai|juin|juil.|août|sept.|oct.|nov.|déc.
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=dimanche|lundi|mardi|mercredi|jeudi|vendredi|samedi
        Ea=dim.|lun.|mar.|mer.|jeu.|ven.|sam.
        En=D|L|M|M|J|V|S
        Es=di|lu|ma|me|je|ve|sa
        Qw=1er trimestre|2e trimestre|3e trimestre|4e trimestre
        Qa=T1|T2|T3|T4
        Qn=1|2|3|4
        Gw=avant Jésus-Christ|après Jésus-Christ
        Ga=av. J.-C.|ap. J.-C.
        Gn=av. J.-C.|ap. J.-C.
        Bw=afternoon1~de l’après-midi|evening1~du soir|morning1~du matin|night1~de nuit|noon~midi
        Ba=afternoon1~ap.m.|evening1~soir|morning1~mat.|night1~matin|noon~midi
        Bn=afternoon1~ap.m.|evening1~soir|morning1~mat.|night1~matin|noon~midi
        aw=AM|PM
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        Dt={1} 'à' {0}|{1} 'à' {0}|{1} 'à' {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~E|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~dd/MM/y GGGGG|H~HH 'h'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E dd/MM|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E dd/MM/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|ère|année|trimestre|mois|semaine|jour de la semaine|jour|heure|minute|seconde|fuseau horaire
        rwyear=-1~l’année dernière|0~cette année|1~l’année prochaine|+one~dans {0} an|+other~dans {0} ans|-one~il y a {0} an|-other~il y a {0} ans
        rsyear=-1~l’an dernier|0~cette année|1~l’an prochain|+one~dans {0} a|+other~dans {0} a|-one~il y a {0} a|-other~il y a {0} a
        rnyear=-1~l’an dernier|0~cette année|1~l’an prochain|+one~+{0} a|+other~+{0} a|-one~-{0} a|-other~-{0} a
        rwmonth=-1~le mois dernier|0~ce mois-ci|1~le mois prochain|+one~dans {0} mois|+other~dans {0} mois|-one~il y a {0} mois|-other~il y a {0} mois
        rsmonth=-1~le mois dernier|0~ce mois-ci|1~le mois prochain|+one~dans {0} m.|+other~dans {0} m.|-one~il y a {0} m.|-other~il y a {0} m.
        rnmonth=-1~le mois dernier|0~ce mois-ci|1~le mois prochain|+one~+{0} m.|+other~+{0} m.|-one~-{0} m.|-other~-{0} m.
        rwweek=-1~la semaine dernière|0~cette semaine|1~la semaine prochaine|+one~dans {0} semaine|+other~dans {0} semaines|-one~il y a {0} semaine|-other~il y a {0} semaines
        rsweek=-1~la semaine dernière|0~cette semaine|1~la semaine prochaine|+one~dans {0} sem.|+other~dans {0} sem.|-one~il y a {0} sem.|-other~il y a {0} sem.
        rnweek=-1~la semaine dernière|0~cette semaine|1~la semaine prochaine|+one~+{0} sem.|+other~+{0} sem.|-one~-{0} sem.|-other~-{0} sem.
        rwday=-1~hier|-2~avant-hier|0~aujourd’hui|1~demain|2~après-demain|+one~dans {0} jour|+other~dans {0} jours|-one~il y a {0} jour|-other~il y a {0} jours
        rsday=-1~hier|-2~avant-hier|0~aujourd’hui|1~demain|2~après-demain|+one~dans {0} j|+other~dans {0} j|-one~il y a {0} j|-other~il y a {0} j
        rnday=-1~hier|-2~avant-hier|0~aujourd’hui|1~demain|2~après-demain|+one~+{0} j|+other~+{0} j|-one~-{0} j|-other~-{0} j
        rwhour=0~cette heure-ci|+one~dans {0} heure|+other~dans {0} heures|-one~il y a {0} heure|-other~il y a {0} heures
        rshour=0~cette heure-ci|+one~dans {0} h|+other~dans {0} h|-one~il y a {0} h|-other~il y a {0} h
        rnhour=0~cette heure-ci|+one~+{0} h|+other~+{0} h|-one~-{0} h|-other~-{0} h
        rwminute=0~cette minute-ci|+one~dans {0} minute|+other~dans {0} minutes|-one~il y a {0} minute|-other~il y a {0} minutes
        rsminute=0~cette minute-ci|+one~dans {0} min|+other~dans {0} min|-one~il y a {0} min|-other~il y a {0} min
        rnminute=0~cette minute-ci|+one~+{0} min|+other~+{0} min|-one~-{0} min|-other~-{0} min
        rwsecond=0~maintenant|+one~dans {0} seconde|+other~dans {0} secondes|-one~il y a {0} seconde|-other~il y a {0} secondes
        rssecond=0~maintenant|+one~dans {0} s|+other~dans {0} s|-one~il y a {0} s|-other~il y a {0} s
        rnsecond=0~maintenant|+one~+{0} s|+other~+{0} s|-one~-{0} s|-other~-{0} s
        rwquarter=-1~le trimestre dernier|0~ce trimestre|1~le trimestre prochain|+one~dans {0} trimestre|+other~dans {0} trimestres|-one~il y a {0} trimestre|-other~il y a {0} trimestres
        rsquarter=-1~le trimestre dernier|0~ce trimestre|1~le trimestre prochain|+one~dans {0} trim.|+other~dans {0} trim.|-one~il y a {0} trim.|-other~il y a {0} trim.
        rnquarter=-1~le trimestre dernier|0~ce trimestre|1~le trimestre prochain|+one~+{0} trim.|+other~+{0} trim.|-one~-{0} trim.|-other~-{0} trim.
        uwyear=one~{0} an|other~{0} ans
        usyear=one~{0} an|other~{0} ans
        unyear={0}a
        uwmonth={0} mois
        usmonth={0} m
        unmonth={0}m
        uwweek=one~{0} semaine|other~{0} semaines
        usweek={0} sem.
        unweek={0}sem
        uwday=one~{0} jour|other~{0} jours
        usday={0} j
        unday={0}j
        uwhour=one~{0} heure|other~{0} heures
        ushour={0} h
        unhour={0}h
        uwminute=one~{0} minute|other~{0} minutes
        usminute={0} min
        unminute={0}min
        uwsecond=one~{0} seconde|other~{0} secondes
        ussecond={0} s
        unsecond={0}s
        uwmillisecond=one~{0} milliseconde|other~{0} millisecondes
        usmillisecond={0} ms
        unmillisecond={0}ms
        uwmicrosecond=one~{0} microseconde|other~{0} microsecondes
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanoseconde|other~{0} nanosecondes
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte=one~{0} octet|other~{0} octets
        usbyte={0} o
        unbyte={0}o
        uwkilobyte=one~{0} kilooctet|other~{0} kilooctets
        uskilobyte={0} ko
        unkilobyte={0}ko
        uwmegabyte=one~{0} mégaoctet|other~{0} mégaoctets
        usmegabyte={0} Mo
        unmegabyte={0}Mo
        uwgigabyte=one~{0} gigaoctet|other~{0} gigaoctets
        usgigabyte={0} Go
        ungigabyte={0}Go
        uwterabyte=one~{0} téraoctet|other~{0} téraoctets
        usterabyte={0} To
        unterabyte={0}To
        uwpetabyte=one~{0} pétaoctet|other~{0} pétaoctets
        uspetabyte={0} Po
        unpetabyte={0}Po
        law={0} et {1}|{0}, {1}|{0}, {1}|{0} et {1}
        las={0} et {1}|{0}, {1}|{0}, {1}|{0} et {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        los={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        lon={0} ou {1}|{0}, {1}|{0}, {1}|{0} ou {1}
        luw={0} et {1}|{0}, {1}|{0}, {1}|{0} et {1}
        lus={0} et {1}|{0}, {1}|{0}, {1}|{0} et {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$US|$|dollar des États-Unis|one~dollar des États-Unis;other~dollars des États-Unis
        cEUR=€|€|euro|one~euro;other~euros
        cGBP=£GB|£|livre sterling|one~livre sterling;other~livres sterling
        cJPY=JPY|¥|yen japonais|one~yen japonais;other~yens japonais
        cBRL=R$|R$|réal brésilien|one~réal brésilien;other~réals brésiliens
        cCNY=CNY|¥|yuan renminbi chinois|one~yuan renminbi chinois;other~yuans renminbi chinois
        cINR=₹|₹|roupie indienne|one~roupie indienne;other~roupies indiennes
        cCAD=$CA|$|dollar canadien|one~dollar canadien;other~dollars canadiens
        cAUD=$AU|$|dollar australien|one~dollar australien;other~dollars australiens
        cMXN=$MX|$|peso mexicain|one~peso mexicain;other~pesos mexicains
        cKRW=₩|₩|won sud-coréen|one~won sud-coréen;other~wons sud-coréens
        cCHF=CHF||franc suisse|one~franc suisse;other~francs suisses
        cSEK=SEK|kr|couronne suédoise|one~couronne suédoise;other~couronnes suédoises
        cNOK=NOK|kr|couronne norvégienne|one~couronne norvégienne;other~couronnes norvégiennes
        cDKK=DKK|kr|couronne danoise|one~couronne danoise;other~couronnes danoises
        cPLN=PLN|zł|zloty polonais|one~zloty polonais;other~zlotys polonais
        cCZK=CZK|Kč|couronne tchèque|one~couronne tchèque;other~couronnes tchèques
        cHUF=HUF|Ft|forint hongrois|one~forint hongrois;other~forints hongrois
        cTRY=TRY|₺|livre turque|one~livre turque;other~livres turques
        cRUB=RUB|₽|rouble russe|one~rouble russe;other~roubles russes
        cUAH=UAH|₴|hryvnia ukrainienne|one~hryvnia ukrainienne;other~hryvnias ukrainiennes
        cILS=₪|₪|nouveau shekel israélien|one~nouveau shekel israélien;other~nouveaux shekels israéliens
        cZAR=ZAR|R|rand sud-africain|one~rand sud-africain;other~rands sud-africains
        cARS=$AR|$|peso argentin|one~peso argentin;other~pesos argentins
        cCLP=$CL|$|peso chilien|one~peso chilien;other~pesos chiliens
        cCOP=$CO|$|peso colombien|one~peso colombien;other~pesos colombiens
        cPEN=PEN||sol péruvien|one~sol péruvien;other~sols péruviens
        cNZD=$NZ|$|dollar néo-zélandais|one~dollar néo-zélandais;other~dollars néo-zélandais
        cHKD=HKD|$|dollar de Hong Kong|one~dollar de Hong Kong;other~dollars de Hong Kong
        cSGD=$SG|$|dollar de Singapour|one~dollar de Singapour;other~dollars de Singapour
        cTWD=TWD|NT$|nouveau dollar taïwanais|one~nouveau dollar taïwanais;other~nouveaux dollars taïwanais
        cTHB=THB|฿|baht thaïlandais|one~baht thaïlandais;other~bahts thaïlandais
        cIDR=IDR|Rp|roupie indonésienne|one~roupie indonésienne;other~roupies indonésiennes
        cMYR=MYR|RM|ringgit malais|one~ringgit malais;other~ringgits malais
        cPHP=PHP|₱|peso philippin|one~peso philippin;other~pesos philippins
        cVND=₫|₫|dông vietnamien|one~dông vietnamien;other~dôngs vietnamiens
        cSAR=SAR||riyal saoudien|one~riyal saoudien;other~riyals saoudiens
        cAED=AED||dirham des Émirats arabes unis|one~dirham des Émirats arabes unis;other~dirhams des Émirats arabes unis
        cEGP=EGP|£E|livre égyptienne|one~livre égyptienne;other~livres égyptiennes
        cNGN=NGN|₦|naira nigérian|one~naira nigérian;other~nairas nigérians
        cp={0} {1}
        z=UTC{0}|UTC|+HH:mm;−HH:mm|heure : {0}|{0} (heure standard)|{0} (heure d’été)
        zAmerica_Eastern=heure de l’Est nord-américain|heure normale de l’Est nord-américain|heure d’été de l’Est nord-américain|||
        zAmerica_Central=heure du centre nord-américain|heure normale du centre nord-américain|heure d’été du centre nord-américain|||
        zAmerica_Mountain=heure des Rocheuses|heure normale des Rocheuses|heure d’été des Rocheuses|||
        zAmerica_Pacific=heure du Pacifique nord-américain|heure normale du Pacifique nord-américain|heure d’été du Pacifique nord-américain|||
        zAlaska=heure de l’Alaska|heure normale de l’Alaska|heure d’été de l’Alaska|||
        zHawaii_Aleutian=heure d’Hawaï - Aléoutiennes|heure normale d’Hawaï - Aléoutiennes|heure d’été d’Hawaï - Aléoutiennes|||
        zAtlantic=heure de l’Atlantique|heure normale de l’Atlantique|heure d’été de l’Atlantique|||
        zBrasilia=heure de Brasilia|heure normale de Brasilia|heure d’été de Brasilia|||
        zArgentina=heure de l’Argentine|heure normale d’Argentine|heure d’été de l’Argentine|||
        zChile=heure du Chili|heure normale du Chili|heure d’été du Chili|||
        zColombia=heure de Colombie|heure normale de Colombie|heure d’été de Colombie|||
        zGMT=|heure moyenne de Greenwich||||
        zEurope_Western=heure d’Europe de l’Ouest|heure normale d’Europe de l’Ouest|heure d’été d’Europe de l’Ouest|||
        zEurope_Central=heure d’Europe centrale|heure normale d’Europe centrale|heure d’été d’Europe centrale|||
        zEurope_Eastern=heure d’Europe de l’Est|heure normale d’Europe de l’Est|heure d’été d’Europe de l’Est|||
        zMoscow=heure de Moscou|heure normale de Moscou|heure d’été de Moscou|||
        zIsrael=heure d’Israël|heure normale d’Israël|heure d’été d’Israël|||
        zGulf=|heure du Golfe||||
        zIndia=|heure de l’Inde||||
        zPakistan=heure du Pakistan|heure normale du Pakistan|heure d’été du Pakistan|||
        zIndochina=|heure d’Indochine||||
        zChina=heure de la Chine|heure normale de la Chine|heure d’été de Chine|||
        zHong_Kong=heure de Hong Kong|heure normale de Hong Kong|heure d’été de Hong Kong|||
        zSingapore=|heure de Singapour||||
        zJapan=heure du Japon|heure normale du Japon|heure d’été du Japon|||
        zKorea=heure de la Corée|heure normale de la Corée|heure d’été de Corée|||
        zAustralia_Western=heure de l’Ouest de l’Australie|heure normale de l’Ouest de l’Australie|heure d’été de l’Ouest de l’Australie|||
        zAustralia_Central=heure du centre de l’Australie|heure normale du centre de l’Australie|heure d’été du centre de l’Australie|||
        zAustralia_Eastern=heure de l’Est de l’Australie|heure normale de l’Est de l’Australie|heure d’été de l’Est de l’Australie|||
        zLord_Howe=heure de Lord Howe|heure normale de Lord Howe|heure d’été de Lord Howe|||
        zNew_Zealand=heure de la Nouvelle-Zélande|heure normale de la Nouvelle-Zélande|heure d’été de la Nouvelle-Zélande|||
        zAfrica_Southern=|heure normale d’Afrique méridionale||||
        zAfrica_Western=heure d’Afrique de l’Ouest|heure normale d’Afrique de l’Ouest|heure d’été d’Afrique de l’Ouest|||
        zAfrica_Eastern=|heure normale d’Afrique de l’Est||||
        zOwn=temps universel coordonné|heure d’été britannique|heure d’été irlandaise|
        Nl=aa~afar|af~afrikaans|am~amharique|ar~arabe|as~assamais|az~azerbaïdjanais|be~biélorusse|bg~bulgare|bn~bengali|bo~tibétain|bs~bosniaque|ca~catalan|cs~tchèque|cy~gallois|da~danois|de~allemand|el~grec|en~anglais|eo~espéranto|es~espagnol|et~estonien|eu~basque|fa~persan|fi~finnois|fil~filipino|fr~français|ga~irlandais|gl~galicien|gu~goudjarati|he~hébreu|hi~hindi|hr~croate|hu~hongrois|hy~arménien|id~indonésien|is~islandais|it~italien|ja~japonais|jv~javanais|ka~géorgien|kk~kazakh|km~khmer|kn~kannada|ko~coréen|ku~kurde|ky~kirghize|la~latin|lb~luxembourgeois|lo~lao|lt~lituanien|lv~letton|mg~malgache|mi~maori|mk~macédonien|ml~malayalam|mn~mongol|mr~marathi|ms~malais|mt~maltais|my~birman|nb~norvégien bokmål|ne~népalais|nl~néerlandais|nn~norvégien nynorsk|no~norvégien|or~odia|pa~pendjabi|pl~polonais|ps~pachto|pt~portugais|qu~quechua|ro~roumain|ru~russe|rw~kinyarwanda|sa~sanskrit|sd~sindhi|si~cingalais|sk~slovaque|sl~slovène|so~somali|sq~albanais|sr~serbe|su~soundanais|sv~suédois|sw~swahili|ta~tamoul|te~télougou|tg~tadjik|th~thaï|tk~turkmène|tl~tagalog|tr~turc|tt~tatar|ug~ouïghour|uk~ukrainien|ur~ourdou|uz~ouzbek|vi~vietnamien|wo~wolof|xh~xhosa|yi~yiddish|yo~yoruba|yue~cantonais|zh~chinois|zh_Hans~chinois simplifié|zh_Hant~chinois traditionnel|zu~zoulou
        Nr=001~Monde|150~Europe|419~Amérique latine|AC~Île de l’Ascension|AD~Andorre|AE~Émirats arabes unis|AF~Afghanistan|AG~Antigua-et-Barbuda|AI~Anguilla|AL~Albanie|AM~Arménie|AO~Angola|AQ~Antarctique|AR~Argentine|AS~Samoa américaines|AT~Autriche|AU~Australie|AW~Aruba|AX~Îles Åland|AZ~Azerbaïdjan|BA~Bosnie-Herzégovine|BB~Barbade|BD~Bangladesh|BE~Belgique|BF~Burkina Faso|BG~Bulgarie|BH~Bahreïn|BI~Burundi|BJ~Bénin|BL~Saint-Barthélemy|BM~Bermudes|BN~Brunei|BO~Bolivie|BQ~Pays-Bas caribéens|BR~Brésil|BS~Bahamas|BT~Bhoutan|BV~Île Bouvet|BW~Botswana|BY~Biélorussie|BZ~Belize|CA~Canada|CC~Îles Cocos|CD~Congo-Kinshasa|CF~République centrafricaine|CG~Congo-Brazzaville|CH~Suisse|CI~Côte d’Ivoire|CK~Îles Cook|CL~Chili|CM~Cameroun|CN~Chine continentale|CO~Colombie|CP~Île Clipperton|CR~Costa Rica|CU~Cuba|CV~Cap-Vert|CW~Curaçao|CX~Île Christmas|CY~Chypre|CZ~Tchéquie|DE~Allemagne|DG~Diego Garcia|DJ~Djibouti|DK~Danemark|DM~Dominique|DO~République dominicaine|DZ~Algérie|EA~Ceuta et Melilla|EC~Équateur|EE~Estonie|EG~Égypte|EH~Sahara occidental|ER~Érythrée|ES~Espagne|ET~Éthiopie|EU~Union européenne|EZ~zone euro|FI~Finlande|FJ~Fidji|FK~Îles Malouines|FM~Micronésie|FO~Îles Féroé|FR~France|GA~Gabon|GB~Royaume-Uni|GD~Grenade|GE~Géorgie|GF~Guyane française|GG~Guernesey|GH~Ghana|GI~Gibraltar|GL~Groenland|GM~Gambie|GN~Guinée|GP~Guadeloupe|GQ~Guinée équatoriale|GR~Grèce|GS~Géorgie du Sud-et-les Îles Sandwich du Sud|GT~Guatemala|GU~Guam|GW~Guinée-Bissau|GY~Guyana|HK~Hong Kong|HM~Îles Heard-et-MacDonald|HN~Honduras|HR~Croatie|HT~Haïti|HU~Hongrie|IC~Îles Canaries|ID~Indonésie|IE~Irlande|IL~Israël|IM~Île de Man|IN~Inde|IO~Archipel des Chagos|IQ~Irak|IR~Iran|IS~Islande|IT~Italie|JE~Jersey|JM~Jamaïque|JO~Jordanie|JP~Japon|KE~Kenya|KG~Kirghizstan|KH~Cambodge|KI~Kiribati|KM~Comores|KN~Saint-Christophe-et-Niévès|KP~Corée du Nord|KR~Corée du Sud|KW~Koweït|KY~Îles Caïmans|KZ~Kazakhstan|LA~Laos|LB~Liban|LC~Sainte-Lucie|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lituanie|LU~Luxembourg|LV~Lettonie|LY~Libye|MA~Maroc|MC~Monaco|MD~Moldavie|ME~Monténégro|MF~Saint-Martin|MG~Madagascar|MH~Îles Marshall|MK~Macédoine du Nord|ML~Mali|MM~Myanmar (Birmanie)|MN~Mongolie|MO~Macao|MP~Îles Mariannes du Nord|MQ~Martinique|MR~Mauritanie|MS~Montserrat|MT~Malte|MU~Maurice|MV~Maldives|MW~Malawi|MX~Mexique|MY~Malaisie|MZ~Mozambique|NA~Namibie|NC~Nouvelle-Calédonie|NE~Niger|NF~Île Norfolk|NG~Nigeria|NI~Nicaragua|NL~Pays-Bas|NO~Norvège|NP~Népal|NR~Nauru|NU~Niue|NZ~Nouvelle-Zélande|OM~Oman|PA~Panama|PE~Pérou|PF~Polynésie française|PG~Papouasie-Nouvelle-Guinée|PH~Philippines|PK~Pakistan|PL~Pologne|PM~Saint-Pierre-et-Miquelon|PN~Îles Pitcairn|PR~Porto Rico|PS~Territoires palestiniens|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Qatar|QO~régions éloignées de l’Océanie|RE~La Réunion|RO~Roumanie|RS~Serbie|RU~Russie|RW~Rwanda|SA~Arabie saoudite|SB~Îles Salomon|SC~Seychelles|SD~Soudan|SE~Suède|SG~Singapour|SH~Sainte-Hélène|SI~Slovénie|SJ~Svalbard et Jan Mayen|SK~Slovaquie|SL~Sierra Leone|SM~Saint-Marin|SN~Sénégal|SO~Somalie|SR~Suriname|SS~Soudan du Sud|ST~Sao Tomé-et-Principe|SV~Salvador|SX~Saint-Martin (partie néerlandaise)|SY~Syrie|SZ~Eswatini|TA~Tristan da Cunha|TC~Îles Turques-et-Caïques|TD~Tchad|TF~Terres australes françaises|TG~Togo|TH~Thaïlande|TJ~Tadjikistan|TK~Tokelau|TL~Timor oriental|TM~Turkménistan|TN~Tunisie|TO~Tonga|TR~Turquie|TT~Trinité-et-Tobago|TV~Tuvalu|TW~Taïwan|TZ~Tanzanie|UA~Ukraine|UG~Ouganda|UM~Îles mineures éloignées des É.-U.|UN~Nations Unies|US~États-Unis|UY~Uruguay|UZ~Ouzbékistan|VA~État de la Cité du Vatican|VC~Saint-Vincent-et-les Grenadines|VE~Venezuela|VG~Îles Vierges britanniques|VI~Îles Vierges des États-Unis|VN~Viêt Nam|VU~Vanuatu|WF~Wallis-et-Futuna|WS~Samoa|XA~pseudo-accents|XB~pseudo-bidi|XK~Kosovo|YE~Yémen|YT~Mayotte|ZA~Afrique du Sud|ZM~Zambie|ZW~Zimbabwe|ZZ~région indéterminée
        cXXX=¤|¤|devise inconnue ou non valide
        Nv=informatique
        Ns=Latn~latin|Cyrl~cyrillique|Arab~arabe|Hans~sinogrammes simplifiés|Hant~sinogrammes traditionnels|Jpan~japonais|Kore~coréen|Grek~grec|Hebr~hébreu|Deva~dévanagari|Thai~thaï
        Np={0} ({1})|{0}, {1}|{0} : {1}
        q=«|»|«|»
        """#
    private static let fr_CA = #"""
        <fr
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 k|00 k|000 k|0 M|00 M|000 M|0 G|00 G|000 G|0 T|00 T|000 T
        kl=0 mille|00 mille|000 mille|one~0 million;other~0 millions|one~00 million;other~00 millions|one~000 million;other~000 millions|one~0 milliard;other~0 milliards|one~00 milliard;other~00 milliards|one~000 milliard;other~000 milliards|one~0 billion;other~0 billions|one~00 billion;other~00 billions|one~000 billion;other~000 billions
        Ma=janv.|févr.|mars|avr.|mai|juin|juill.|août|sept.|oct.|nov.|déc.
        Ba=afternoon1~ap.m.|evening1~du soir|morning1~du mat.|night1~de nuit|noon~midi
        Bn=afternoon1~après-midi|evening1~soir|morning1~mat.|night1~matin|noon~midi
        aw=a.m.|p.m.
        an=a|p
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|y-MM-dd|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        S=Bh~h 'h' B|Bhm~h:mm B|Bhms~h:mm:ss B|E~E|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~y-MM-dd GGGGG|H~HH 'h'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E MM-dd|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|MMd~MM-dd|MMdd~MM-dd|Md~MM-dd|d~d|h~h 'h' a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y-MM|yMEd~E y-MM-dd|yMM~y-MM|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~y-MM-dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        rnsecond=0~maintenant|+one~+ {0} s|+other~+{0} s|-one~-{0} s|-other~-{0} s
        rwquarter=-1~le trimestre dernier|0~ce trimestre-ci|1~le trimestre prochain|+one~dans {0} trimestre|+other~dans {0} trimestres|-one~il y a {0} trimestre|-other~il y a {0} trimestres
        rsquarter=-1~trim. dernier|0~ce trim.|1~trim. prochain|+one~dans {0} trim.|+other~dans {0} trim.|-one~il y a {0} trim.|-other~il y a {0} trim.
        rnquarter=-1~trim. dernier|0~ce trim.|1~trim.prochain|+one~+{0} trim.|+other~+{0} trim.|-one~-{0} trim.|-other~-{0} trim.
        uwyear=one~{0} an|other~{0} ans
        usweek={0} sem.
        usday={0} j
        ushour={0} h
        uwminute=one~{0} minute|other~{0} minutes
        unminute={0}m
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        usnanosecond={0} ns
        usbyte={0} octet
        uskilobyte={0} ko
        usmegabyte={0} Mo
        usgigabyte={0} Go
        usterabyte={0} To
        cUSD=$ US|$|dollar des États-Unis|one~dollar des États-Unis;other~dollars des États-Unis
        cGBP=£|£|livre sterling|one~livre sterling;other~livres sterling
        cJPY=¥|¥|yen japonais|one~yen japonais;other~yens japonais
        cCNY=CN¥|¥|yuan renminbi chinois|one~yuan renminbi chinois;other~yuans renminbi chinois
        cINR=INR|₹|roupie indienne|one~roupie indienne;other~roupies indiennes
        cCAD=$|$|dollar canadien|one~dollar canadien;other~dollars canadiens
        cAUD=$ AU|$|dollar australien|one~dollar australien;other~dollars australiens
        cMXN=MXN|$|peso mexicain|one~peso mexicain;other~pesos mexicains
        cKRW=KRW|₩|won sud-coréen|one~won sud-coréen;other~wons sud-coréens
        cILS=ILS|₪|nouveau shekel israélien|one~nouveau shekel israélien;other~nouveaux shekels israéliens
        cARS=ARS|$|peso argentin|one~peso argentin;other~pesos argentins
        cCLP=CLP|$|peso chilien|one~peso chilien;other~pesos chiliens
        cCOP=COP|$|peso colombien|one~peso colombien;other~pesos colombiens
        cPEN=PEN||nouveau sol péruvien|one~nouveau sol péruvien;other~nouveaux sols péruviens
        cNZD=$ NZ|$|dollar néo-zélandais|one~dollar néo-zélandais;other~dollars néo-zélandais
        cHKD=$ HK|$|dollar de Hong Kong|one~dollar de Hong Kong;other~dollars de Hong Kong
        cSGD=$ SG|$|dollar de Singapour|one~dollar de Singapour;other~dollars de Singapour
        cVND=VND|₫|dông vietnamien|one~dông vietnamien;other~dôngs vietnamiens
        cSAR=SAR||rial saoudien|one~rial saoudien;other~rials saoudiens
        cp={0} {1}
        z=UTC{0}|UTC|+HH:mm;−HH:mm|heure : {0}|{0} (heure normale)|{0} (heure avancée)
        zAmerica_Eastern=heure de l’Est|heure normale de l’Est|heure avancée de l’Est|HE|HNE|HAE
        zAmerica_Central=heure du Centre|heure normale du Centre|heure avancée du Centre|HC|HNC|HAC
        zAmerica_Mountain=heure des Rocheuses|heure normale des Rocheuses|heure avancée des Rocheuses|HR|HNR|HAR
        zAmerica_Pacific=heure du Pacifique|heure normale du Pacifique|heure avancée du Pacifique|HP|HNP|HAP
        zAlaska=heure de l’Alaska|heure normale de l’Alaska|heure avancée de l’Alaska|||
        zHawaii_Aleutian=heure d’Hawaï-Aléoutiennes|heure normale d’Hawaï-Aléoutiennes|heure avancée d’Hawaï-Aléoutiennes|||
        zAtlantic=heure de l’Atlantique|heure normale de l’Atlantique|heure avancée de l’Atlantique|||
        zBrasilia=heure de Brasilia|heure normale de Brasilia|heure avancée de Brasilia|||
        zArgentina=heure de l’Argentine|heure normale d’Argentine|heure avancée de l’Argentine|||
        zChile=heure du Chili|heure normale du Chili|heure avancée du Chili|||
        zColombia=heure de Colombie|heure normale de Colombie|heure avancée de Colombie|||
        zEurope_Western=heure de l’Europe de l’Ouest|heure normale de l’Europe de l’Ouest|heure avancée de l’Europe de l’Ouest|||
        zEurope_Central=heure de l’Europe centrale|heure normale de l’Europe centrale|heure avancée de l’Europe centrale|||
        zEurope_Eastern=heure de l’Europe de l’Est|heure normale de l’Europe de l’Est|heure avancée de l’Europe de l’Est|||
        zMoscow=heure de Moscou|heure normale de Moscou|heure avancée de Moscou|||
        zIsrael=heure d’Israël|heure normale d’Israël|heure avancée d’Israël|||
        zPakistan=heure du Pakistan|heure normale du Pakistan|heure avancée du Pakistan|||
        zChina=heure de Chine|heure normale de Chine|heure avancée de Chine|||
        zHong_Kong=heure de Hong Kong|heure normale de Hong Kong|heure avancée de Hong Kong|||
        zJapan=heure du Japon|heure normale du Japon|heure avancée du Japon|||
        zKorea=heure de la Corée|heure normale de la Corée|heure avancée de Corée|||
        zAustralia_Western=heure de l’Ouest de l’Australie|heure normale de l’Ouest de l’Australie|heure avancée de l’Ouest de l’Australie|||
        zAustralia_Central=heure du centre de l’Australie|heure normale du centre de l’Australie|heure avancée du centre de l’Australie|||
        zAustralia_Eastern=heure de l’Est de l’Australie|heure normale de l’Est de l’Australie|heure avancée de l’Est de l’Australie|||
        zLord_Howe=heure de Lord Howe|heure normale de Lord Howe|heure avancée de Lord Howe|||
        zNew_Zealand=heure de la Nouvelle-Zélande|heure normale de la Nouvelle-Zélande|heure avancée de la Nouvelle-Zélande|||
        zAfrica_Southern=|heure normale d’Afrique du Sud||||
        zAfrica_Western=heure d’Afrique de l’Ouest|heure normale d’Afrique de l’Ouest|heure avancée d’Afrique de l’Ouest|||
        zAfrica_Eastern=|heure d’Afrique orientale||||
        zOwn=temps universel coordonné|heure avancée britannique|heure avancée irlandaise|
        Nl=aa~afar|af~afrikaans|am~amharique|ar~arabe|as~assamais|az~azerbaïdjanais|be~biélorusse|bg~bulgare|bn~bengali|bo~tibétain|bs~bosniaque|ca~catalan|cs~tchèque|cy~gallois|da~danois|de~allemand|el~grec|en~anglais|eo~espéranto|es~espagnol|et~estonien|eu~basque|fa~persan|fi~finnois|fil~filipino|fr~français|ga~irlandais|gl~galicien|gu~gujarati|he~hébreu|hi~hindi|hr~croate|hu~hongrois|hy~arménien|id~indonésien|is~islandais|it~italien|ja~japonais|jv~javanais|ka~géorgien|kk~kazakh|km~khmer|kn~kannada|ko~coréen|ku~kurde|ky~kirghize|la~latin|lb~luxembourgeois|lo~lao|lt~lituanien|lv~letton|mg~malgache|mi~maori|mk~macédonien|ml~malayalam|mn~mongol|mr~marathi|ms~malais|mt~maltais|my~birman|nb~norvégien bokmål|ne~népalais|nl~néerlandais|nn~norvégien nynorsk|no~norvégien|or~odia|pa~pendjabi|pl~polonais|ps~pachto|pt~portugais|qu~quechua|ro~roumain|ru~russe|rw~kinyarwanda|sa~sanskrit|sd~sindhi|si~cingalais|sk~slovaque|sl~slovène|so~somali|sq~albanais|sr~serbe|su~soundanais|sv~suédois|sw~swahili|ta~tamoul|te~télougou|tg~tadjik|th~thaï|tk~turkmène|tl~tagalog|tr~turc|tt~tatar|ug~ouïghour|uk~ukrainien|ur~ourdou|uz~ouzbek|vi~vietnamien|wo~wolof|xh~xhosa|yi~yiddish|yo~yoruba|yue~cantonais|zh~chinois|zh_Hans~chinois simplifié|zh_Hant~chinois traditionnel|zu~zoulou
        Nr=001~Monde|150~Europe|419~Amérique latine|AC~île de l’Ascension|AD~Andorre|AE~Émirats arabes unis|AF~Afghanistan|AG~Antigua-et-Barbuda|AI~Anguilla|AL~Albanie|AM~Arménie|AO~Angola|AQ~Antarctique|AR~Argentine|AS~Samoa américaines|AT~Autriche|AU~Australie|AW~Aruba|AX~îles d’Åland|AZ~Azerbaïdjan|BA~Bosnie-Herzégovine|BB~Barbade|BD~Bangladesh|BE~Belgique|BF~Burkina Faso|BG~Bulgarie|BH~Bahreïn|BI~Burundi|BJ~Bénin|BL~Saint-Barthélemy|BM~Bermudes|BN~Brunéi|BO~Bolivie|BQ~Pays-Bas caribéens|BR~Brésil|BS~Bahamas|BT~Bhoutan|BV~île Bouvet|BW~Botswana|BY~Bélarus|BZ~Bélize|CA~Canada|CC~îles Cocos (Keeling)|CD~Congo-Kinshasa|CF~République centrafricaine|CG~Congo-Brazzaville|CH~Suisse|CI~Côte d’Ivoire|CK~îles Cook|CL~Chili|CM~Cameroun|CN~Chine continentale|CO~Colombie|CP~île Clipperton|CR~Costa Rica|CU~Cuba|CV~Cap-Vert|CW~Curaçao|CX~île Christmas|CY~Chypre|CZ~Tchéquie|DE~Allemagne|DG~Diego Garcia|DJ~Djibouti|DK~Danemark|DM~Dominique|DO~République dominicaine|DZ~Algérie|EA~Ceuta et Melilla|EC~Équateur|EE~Estonie|EG~Égypte|EH~Sahara occidental|ER~Érythrée|ES~Espagne|ET~Éthiopie|EU~Union européenne|EZ~zone euro|FI~Finlande|FJ~Fidji|FK~îles Malouines|FM~Micronésie|FO~îles Féroé|FR~France|GA~Gabon|GB~Royaume-Uni|GD~Grenade|GE~Géorgie|GF~Guyane française|GG~Guernesey|GH~Ghana|GI~Gibraltar|GL~Groenland|GM~Gambie|GN~Guinée|GP~Guadeloupe|GQ~Guinée équatoriale|GR~Grèce|GS~Géorgie du Sud-et-les Îles Sandwich du Sud|GT~Guatemala|GU~Guam|GW~Guinée-Bissau|GY~Guyana|HK~Hong Kong|HM~îles Heard et McDonald|HN~Honduras|HR~Croatie|HT~Haïti|HU~Hongrie|IC~îles Canaries|ID~Indonésie|IE~Irlande|IL~Israël|IM~île de Man|IN~Inde|IO~Archipel des Chagos|IQ~Irak|IR~Iran|IS~Islande|IT~Italie|JE~Jersey|JM~Jamaïque|JO~Jordanie|JP~Japon|KE~Kenya|KG~Kirghizistan|KH~Cambodge|KI~Kiribati|KM~Comores|KN~Saint‑Kitts‑et‑Nevis|KP~Corée du Nord|KR~Corée du Sud|KW~Koweït|KY~Îles Caïmans|KZ~Kazakhstan|LA~Laos|LB~Liban|LC~Sainte-Lucie|LI~Liechtenstein|LK~Sri Lanka|LR~Libéria|LS~Lesotho|LT~Lituanie|LU~Luxembourg|LV~Lettonie|LY~Libye|MA~Maroc|MC~Monaco|MD~Moldavie|ME~Monténégro|MF~Saint-Martin (France)|MG~Madagascar|MH~Îles Marshall|MK~Macédoine du Nord|ML~Mali|MM~Myanmar|MN~Mongolie|MO~Macao|MP~Mariannes du Nord|MQ~Martinique|MR~Mauritanie|MS~Montserrat|MT~Malte|MU~Maurice|MV~Maldives|MW~Malawi|MX~Mexique|MY~Malaisie|MZ~Mozambique|NA~Namibie|NC~Nouvelle-Calédonie|NE~Niger|NF~île Norfolk|NG~Nigéria|NI~Nicaragua|NL~Pays-Bas|NO~Norvège|NP~Népal|NR~Nauru|NU~Niue|NZ~Nouvelle-Zélande|OM~Oman|PA~Panama|PE~Pérou|PF~Polynésie française|PG~Papouasie-Nouvelle-Guinée|PH~Philippines|PK~Pakistan|PL~Pologne|PM~Saint-Pierre-et-Miquelon|PN~îles Pitcairn|PR~Porto Rico|PS~Territoires palestiniens|PT~Portugal|PW~Palaos|PY~Paraguay|QA~Qatar|QO~Océanie lointaine|RE~la Réunion|RO~Roumanie|RS~Serbie|RU~Russie|RW~Rwanda|SA~Arabie saoudite|SB~Îles Salomon|SC~Seychelles|SD~Soudan|SE~Suède|SG~Singapour|SH~Sainte-Hélène|SI~Slovénie|SJ~Svalbard et Jan Mayen|SK~Slovaquie|SL~Sierra Leone|SM~Saint-Marin|SN~Sénégal|SO~Somalie|SR~Suriname|SS~Soudan du Sud|ST~Sao Tomé-et-Principe|SV~Salvador|SX~Saint-Martin (Pays-Bas)|SY~Syrie|SZ~Eswatini|TA~Tristan da Cunha|TC~Îles Turques-et-Caïques|TD~Tchad|TF~Terres australes françaises|TG~Togo|TH~Thaïlande|TJ~Tadjikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkménistan|TN~Tunisie|TO~Tonga|TR~Türkiye|TT~Trinité-et-Tobago|TV~Tuvalu|TW~Taïwan|TZ~Tanzanie|UA~Ukraine|UG~Ouganda|UM~îles mineures éloignées des États-Unis|UN~Nations Unies|US~États-Unis|UY~Uruguay|UZ~Ouzbékistan|VA~Cité du Vatican|VC~Saint-Vincent-et-les Grenadines|VE~Vénézuéla|VG~îles Vierges britanniques|VI~îles Vierges américaines|VN~Vietnam|VU~Vanuatu|WF~Wallis-et-Futuna|WS~Samoa|XA~pseudo-accents|XB~pseudo-bidi|XK~Kosovo|YE~Yémen|YT~Mayotte|ZA~Afrique du Sud|ZM~Zambie|ZW~Zimbabwe|ZZ~région indéterminée
        cXXX=¤|¤|Devise inconnue
        Ns=Latn~latin|Cyrl~cyrillique|Arab~arabe|Hans~sinogrammes simplifiés|Hant~sinogrammes traditionnels|Jpan~japonais|Kore~coréen|Grek~grec|Hebr~hébreu|Deva~devanagari|Thai~thaï
        Np={0} ({1})|{0}, {1}|{0} : {1}
        q=«|»|”|“
        """#
    private static let de = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0|0|0|0 Mio'.'|00 Mio'.'|000 Mio'.'|0 Mrd'.'|00 Mrd'.'|000 Mrd'.'|0 Bio'.'|00 Bio'.'|000 Bio'.'
        kl=0 Tausend|00 Tausend|000 Tausend|one~0 Million;other~0 Millionen|00 Millionen|000 Millionen|one~0 Milliarde;other~0 Milliarden|00 Milliarden|000 Milliarden|one~0 Billion;other~0 Billionen|00 Billionen|000 Billionen
        Mw=Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember
        Ma=Jan.|Feb.|März|Apr.|Mai|Juni|Juli|Aug.|Sept.|Okt.|Nov.|Dez.
        La=Jan|Feb|Mär|Apr|Mai|Jun|Jul|Aug|Sep|Okt|Nov|Dez
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=Sonntag|Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag
        Ea=So.|Mo.|Di.|Mi.|Do.|Fr.|Sa.
        ca=So|Mo|Di|Mi|Do|Fr|Sa
        En=S|M|D|M|D|F|S
        Es=So.|Mo.|Di.|Mi.|Do.|Fr.|Sa.
        Qw=1. Quartal|2. Quartal|3. Quartal|4. Quartal
        Qa=Q1|Q2|Q3|Q4
        Qn=1|2|3|4
        Gw=v. Chr.|n. Chr.
        Ga=v. Chr.|n. Chr.
        Gn=v. Chr.|n. Chr.
        Bw=afternoon1~mittags|afternoon2~nachmittags|evening1~abends|morning1~morgens|morning2~vormittags|night1~nachts
        Ba=afternoon1~mittags|afternoon2~nachm.|evening1~abends|morning1~morgens|morning2~vorm.|night1~nachts
        cap=1
        aw=AM|PM
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d. MMMM y|d. MMMM y|dd.MM.y|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'um' {0}|{1} 'um' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EEEEHm~EEEE, HH:mm|EEEEHms~EEEE, HH:mm:ss|EEEEhm~EEEE, h:mm a|EEEEhms~EEEE, h:mm:ss a|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d. MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~dd.MM.y G|H~HH 'Uhr'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEEEEd~EEEE, d.M.|MEd~E d.M.|MMM~LLL|MMMEEEEd~EEEE, d. MMM|MMMEd~E d. MMM|MMMMEEEEd~EEEE, d. MMMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMd~d.MM.|MMdd~dd.MM.|Md~d.M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEEEEd~EEEE, d.M.y|yMEd~E d.M.y|yMM~MM.y|yMMM~MMM y|yMMMEEEEd~EEEE, d. MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMMdd~dd.MM.y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|Epoche|Jahr|Quartal|Monat|Woche|Wochentag|Tag|Stunde|Minute|Sekunde|Zeitzone
        rwyear=-1~letztes Jahr|0~dieses Jahr|1~nächstes Jahr|+one~in {0} Jahr|+other~in {0} Jahren|-one~vor {0} Jahr|-other~vor {0} Jahren
        rsyear=-1~letztes Jahr|0~dieses Jahr|1~nächstes Jahr|+one~in {0} Jahr|+other~in {0} Jahren|-one~vor {0} Jahr|-other~vor {0} Jahren
        rnyear=-1~letztes Jahr|0~dieses Jahr|1~nächstes Jahr|+one~in {0} Jahr|+other~in {0} Jahren|-one~vor {0} Jahr|-other~vor {0} Jahren
        rwmonth=-1~letzten Monat|0~diesen Monat|1~nächsten Monat|+one~in {0} Monat|+other~in {0} Monaten|-one~vor {0} Monat|-other~vor {0} Monaten
        rsmonth=-1~letzten Monat|0~diesen Monat|1~nächsten Monat|+one~in {0} Monat|+other~in {0} Monaten|-one~vor {0} Monat|-other~vor {0} Monaten
        rnmonth=-1~letzten Monat|0~diesen Monat|1~nächsten Monat|+one~in {0} Monat|+other~in {0} Monaten|-one~vor {0} Monat|-other~vor {0} Monaten
        rwweek=-1~letzte Woche|0~diese Woche|1~nächste Woche|+one~in {0} Woche|+other~in {0} Wochen|-one~vor {0} Woche|-other~vor {0} Wochen
        rsweek=-1~letzte Woche|0~diese Woche|1~nächste Woche|+one~in {0} Woche|+other~in {0} Wochen|-one~vor {0} Woche|-other~vor {0} Wochen
        rnweek=-1~letzte Woche|0~diese Woche|1~nächste Woche|+one~in {0} Wo.|+other~in {0} Wo.|-one~vor {0} Wo.|-other~vor {0} Wo.
        rwday=-1~gestern|-2~vorgestern|0~heute|1~morgen|2~übermorgen|+one~in {0} Tag|+other~in {0} Tagen|-one~vor {0} Tag|-other~vor {0} Tagen
        rsday=-1~gestern|-2~vorgestern|0~heute|1~morgen|2~übermorgen|+one~in {0} Tag|+other~in {0} Tagen|-one~vor {0} Tag|-other~vor {0} Tagen
        rnday=-1~gestern|-2~vorgestern|0~heute|1~morgen|2~übermorgen|+one~in {0} Tag|+other~in {0} Tagen|-one~vor {0} Tag|-other~vor {0} Tagen
        rwhour=0~in dieser Stunde|+one~in {0} Stunde|+other~in {0} Stunden|-one~vor {0} Stunde|-other~vor {0} Stunden
        rshour=0~in dieser Stunde|+one~in {0} Std.|+other~in {0} Std.|-one~vor {0} Std.|-other~vor {0} Std.
        rnhour=0~in dieser Stunde|+one~in {0} Std.|+other~in {0} Std.|-one~vor {0} Std.|-other~vor {0} Std.
        rwminute=0~in dieser Minute|+one~in {0} Minute|+other~in {0} Minuten|-one~vor {0} Minute|-other~vor {0} Minuten
        rsminute=0~in dieser Minute|+one~in {0} Min.|+other~in {0} Min.|-one~vor {0} Min.|-other~vor {0} Min.
        rnminute=0~in dieser Minute|+one~in {0} m|+other~in {0} m|-one~vor {0} m|-other~vor {0} m
        rwsecond=0~jetzt|+one~in {0} Sekunde|+other~in {0} Sekunden|-one~vor {0} Sekunde|-other~vor {0} Sekunden
        rssecond=0~jetzt|+one~in {0} Sek.|+other~in {0} Sek.|-one~vor {0} Sek.|-other~vor {0} Sek.
        rnsecond=0~jetzt|+one~in {0} s|+other~in {0} s|-one~vor {0} s|-other~vor {0} s
        rwquarter=-1~letztes Quartal|0~dieses Quartal|1~nächstes Quartal|+one~in {0} Quartal|+other~in {0} Quartalen|-one~vor {0} Quartal|-other~vor {0} Quartalen
        rsquarter=-1~letztes Quartal|0~dieses Quartal|1~nächstes Quartal|+one~in {0} Quart.|+other~in {0} Quart.|-one~vor {0} Quart.|-other~vor {0} Quart.
        rnquarter=-1~letztes Quartal|0~dieses Quartal|1~nächstes Quartal|+one~in {0} Q|+other~in {0} Q|-one~vor {0} Q|-other~vor {0} Q
        uwyear=one~{0} Jahr|other~{0} Jahre
        usyear={0} J
        unyear={0}J
        uwmonth=one~{0} Monat|other~{0} Monate
        usmonth={0} Mon.
        unmonth={0}M
        uwweek=one~{0} Woche|other~{0} Wochen
        usweek={0} Wo.
        unweek={0}W
        uwday=one~{0} Tag|other~{0} Tage
        usday={0} Tg.
        unday={0}d
        uwhour=one~{0} Stunde|other~{0} Stunden
        ushour={0} Std.
        unhour={0}h
        uwminute=one~{0} Minute|other~{0} Minuten
        usminute={0} Min.
        unminute={0}min
        uwsecond=one~{0} Sekunde|other~{0} Sekunden
        ussecond={0} Sek.
        unsecond={0}s
        uwmillisecond=one~{0} Millisekunde|other~{0} Millisekunden
        usmillisecond={0} ms
        unmillisecond={0}ms
        uwmicrosecond=one~{0} Mikrosekunde|other~{0} Mikrosekunden
        usmicrosecond={0} μs
        unmicrosecond={0}μs
        uwnanosecond=one~{0} Nanosekunde|other~{0} Nanosekunden
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte=one~{0} Byte|other~{0} Byte
        usbyte=one~{0} Byte|other~{0} Byte
        unbyte={0} B
        uwkilobyte=one~{0} Kilobyte|other~{0} Kilobyte
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=one~{0} Megabyte|other~{0} Megabyte
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=one~{0} Gigabyte|other~{0} Gigabyte
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=one~{0} Terabyte|other~{0} Terabyte
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} Petabyte
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} und {1}|{0}, {1}|{0}, {1}|{0} und {1}
        las={0} und {1}|{0}, {1}|{0}, {1}|{0} und {1}
        lan={0} und {1}|{0}, {1}|{0}, {1}|{0} und {1}
        low={0} oder {1}|{0}, {1}|{0}, {1}|{0} oder {1}
        los={0} oder {1}|{0}, {1}|{0}, {1}|{0} oder {1}
        lon={0} oder {1}|{0}, {1}|{0}, {1}|{0} oder {1}
        luw={0} und {1}|{0}, {1}|{0}, {1}|{0} und {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0} und {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|US-Dollar|
        cEUR=€|€|Euro|
        cGBP=£|£|Britisches Pfund|one~Britisches Pfund;other~Britische Pfund
        cJPY=¥|¥|Japanischer Yen|one~Japanischer Yen;other~Japanische Yen
        cBRL=R$|R$|Brasilianischer Real|one~Brasilianischer Real;other~Brasilianische Real
        cCNY=CN¥|¥|Renminbi Yuan|one~Chinesischer Yuan;other~Renminbi Yuan
        cINR=₹|₹|Indische Rupie|one~Indische Rupie;other~Indische Rupien
        cCAD=CA$|$|Kanadischer Dollar|one~Kanadischer Dollar;other~Kanadische Dollar
        cAUD=AU$|$|Australischer Dollar|one~Australischer Dollar;other~Australische Dollar
        cMXN=MX$|$|Mexikanischer Peso|one~Mexikanischer Peso;other~Mexikanische Pesos
        cKRW=₩|₩|Südkoreanischer Won|one~Südkoreanischer Won;other~Südkoreanische Won
        cCHF=CHF||Schweizer Franken|
        cSEK=SEK|kr|Schwedische Krone|one~Schwedische Krone;other~Schwedische Kronen
        cNOK=NOK|kr|Norwegische Krone|one~Norwegische Krone;other~Norwegische Kronen
        cDKK=DKK|kr|Dänische Krone|one~Dänische Krone;other~Dänische Kronen
        cPLN=PLN|zł|Polnischer Złoty|one~Polnischer Złoty;other~Polnische Złoty
        cCZK=CZK|Kč|Tschechische Krone|one~Tschechische Krone;other~Tschechische Kronen
        cHUF=HUF|Ft|Ungarischer Forint|one~Ungarischer Forint;other~Ungarische Forint
        cTRY=TRY|₺|Türkische Lira|
        cRUB=RUB|₽|Russischer Rubel|one~Russischer Rubel;other~Russische Rubel
        cUAH=UAH|₴|Ukrainische Hrywnja|one~Ukrainische Hrywnja;other~Ukrainische Hrywen
        cILS=₪|₪|Israelischer Neuer Schekel|one~Israelischer Neuer Schekel;other~Israelische Neue Schekel
        cZAR=ZAR|R|Südafrikanischer Rand|one~Südafrikanischer Rand;other~Südafrikanische Rand
        cARS=ARS|$|Argentinischer Peso|one~Argentinischer Peso;other~Argentinische Pesos
        cCLP=CLP|$|Chilenischer Peso|one~Chilenischer Peso;other~Chilenische Pesos
        cCOP=COP|$|Kolumbianischer Peso|one~Kolumbianischer Peso;other~Kolumbianische Pesos
        cPEN=PEN||Peruanischer Sol|one~Peruanischer Sol;other~Peruanische Sol
        cNZD=NZ$|$|Neuseeland-Dollar|
        cHKD=HK$|$|Hongkong-Dollar|
        cSGD=SGD|$|Singapur-Dollar|
        cTWD=NT$|NT$|Neuer Taiwan-Dollar|one~Neuer Taiwan-Dollar;other~Neue Taiwan-Dollar
        cTHB=฿|฿|Thailändischer Baht|one~Thailändischer Baht;other~Thailändische Baht
        cIDR=IDR|Rp|Indonesische Rupiah|
        cMYR=MYR|RM|Malaysischer Ringgit|one~Malaysischer Ringgit;other~Malaysische Ringgit
        cPHP=PHP|₱|Philippinischer Peso|one~Philippinischer Peso;other~Philippinische Pesos
        cVND=₫|₫|Vietnamesischer Dong|one~Vietnamesischer Dong;other~Vietnamesische Dong
        cSAR=SAR||Saudi-Rial|
        cAED=AED||VAE-Dirham|
        cEGP=EGP|E£|Ägyptisches Pfund|one~Ägyptisches Pfund;other~Ägyptische Pfund
        cNGN=NGN|₦|Nigerianischer Naira|one~Nigerianischer Naira;other~Nigerianische Naira
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} (Ortszeit)|{0} (Normalzeit)|{0} (Sommerzeit)
        zAmerica_Eastern=Nordamerikanische Ostküstenzeit|Nordamerikanische Ostküsten-Normalzeit|Nordamerikanische Ostküsten-Sommerzeit|||
        zAmerica_Central=Nordamerikanische Zentralzeit|Nordamerikanische Zentral-Normalzeit|Nordamerikanische Zentral-Sommerzeit|||
        zAmerica_Mountain=Rocky-Mountains-Zeit|Rocky-Mountains-Normalzeit|Rocky-Mountains-Sommerzeit|||
        zAmerica_Pacific=Nordamerikanische Westküstenzeit|Nordamerikanische Westküsten-Normalzeit|Nordamerikanische Westküsten-Sommerzeit|||
        zAlaska=Alaska-Zeit|Alaska-Normalzeit|Alaska-Sommerzeit|||
        zHawaii_Aleutian=Hawaii-Aleuten-Zeit|Hawaii-Aleuten-Normalzeit|Hawaii-Aleuten-Sommerzeit|||
        zAtlantic=Atlantik-Zeit|Atlantik-Normalzeit|Atlantik-Sommerzeit|||
        zBrasilia=Brasília-Zeit|Brasília-Normalzeit|Brasília-Sommerzeit|||
        zArgentina=Argentinische Zeit|Argentinische Normalzeit|Argentinische Sommerzeit|||
        zChile=Chilenische Zeit|Chilenische Normalzeit|Chilenische Sommerzeit|||
        zColombia=Kolumbianische Zeit|Kolumbianische Normalzeit|Kolumbianische Sommerzeit|||
        zGMT=|Mittlere Greenwich-Zeit||||
        zEurope_Western=Westeuropäische Zeit|Westeuropäische Normalzeit|Westeuropäische Sommerzeit|WEZ|WEZ|WESZ
        zEurope_Central=Mitteleuropäische Zeit|Mitteleuropäische Normalzeit|Mitteleuropäische Sommerzeit|MEZ|MEZ|MESZ
        zEurope_Eastern=Osteuropäische Zeit|Osteuropäische Normalzeit|Osteuropäische Sommerzeit|OEZ|OEZ|OESZ
        zMoscow=Moskauer Zeit|Moskauer Normalzeit|Moskauer Sommerzeit|||
        zIsrael=Israelische Zeit|Israelische Normalzeit|Israelische Sommerzeit|||
        zGulf=|Golf-Zeit||||
        zIndia=|Indische Normalzeit||||
        zPakistan=Pakistanische Zeit|Pakistanische Normalzeit|Pakistanische Sommerzeit|||
        zIndochina=|Indochina-Zeit||||
        zChina=Chinesische Zeit|Chinesische Normalzeit|Chinesische Sommerzeit|||
        zHong_Kong=Hongkong-Zeit|Hongkong-Normalzeit|Hongkong-Sommerzeit|||
        zSingapore=|Singapurische Normalzeit||||
        zJapan=Japanische Zeit|Japanische Normalzeit|Japanische Sommerzeit|||
        zKorea=Koreanische Zeit|Koreanische Normalzeit|Koreanische Sommerzeit|||
        zAustralia_Western=Westaustralische Zeit|Westaustralische Normalzeit|Westaustralische Sommerzeit|||
        zAustralia_Central=Zentralaustralische Zeit|Zentralaustralische Normalzeit|Zentralaustralische Sommerzeit|||
        zAustralia_Eastern=Ostaustralische Zeit|Ostaustralische Normalzeit|Ostaustralische Sommerzeit|||
        zLord_Howe=Lord-Howe-Zeit|Lord-Howe-Normalzeit|Lord-Howe-Sommerzeit|||
        zNew_Zealand=Neuseeland-Zeit|Neuseeland-Normalzeit|Neuseeland-Sommerzeit|||
        zAfrica_Southern=|Südafrikanische Zeit||||
        zAfrica_Western=Westafrikanische Zeit|Westafrikanische Normalzeit|Westafrikanische Sommerzeit|||
        zAfrica_Eastern=|Ostafrikanische Zeit||||
        zOwn=Koordinierte Weltzeit|Britische Sommerzeit|Irische Sommerzeit|
        Nl=aa~Afar|af~Afrikaans|am~Amharisch|ar~Arabisch|as~Assamesisch|az~Aserbaidschanisch|be~Belarussisch|bg~Bulgarisch|bn~Bengalisch|bo~Tibetisch|bs~Bosnisch|ca~Katalanisch|cs~Tschechisch|cy~Walisisch|da~Dänisch|de~Deutsch|el~Griechisch|en~Englisch|eo~Esperanto|es~Spanisch|et~Estnisch|eu~Baskisch|fa~Persisch|fi~Finnisch|fil~Filipino|fr~Französisch|ga~Irisch|gl~Galicisch|gu~Gujarati|he~Hebräisch|hi~Hindi|hr~Kroatisch|hu~Ungarisch|hy~Armenisch|id~Indonesisch|is~Isländisch|it~Italienisch|ja~Japanisch|jv~Javanisch|ka~Georgisch|kk~Kasachisch|km~Khmer|kn~Kannada|ko~Koreanisch|ku~Kurdisch|ky~Kirgisisch|la~Latein|lb~Luxemburgisch|lo~Laotisch|lt~Litauisch|lv~Lettisch|mg~Malagasy|mi~Māori|mk~Mazedonisch|ml~Malayalam|mn~Mongolisch|mr~Marathi|ms~Malaiisch|mt~Maltesisch|my~Birmanisch|nb~Norwegisch (Bokmål)|ne~Nepalesisch|nl~Niederländisch|nn~Norwegisch (Nynorsk)|no~Norwegisch|or~Oriya|pa~Punjabi|pl~Polnisch|ps~Paschtu|pt~Portugiesisch|qu~Quechua|ro~Rumänisch|ru~Russisch|rw~Kinyarwanda|sa~Sanskrit|sd~Sindhi|si~Singhalesisch|sk~Slowakisch|sl~Slowenisch|so~Somali|sq~Albanisch|sr~Serbisch|su~Sundanesisch|sv~Schwedisch|sw~Suaheli|ta~Tamil|te~Telugu|tg~Tadschikisch|th~Thailändisch|tk~Turkmenisch|tl~Tagalog|tr~Türkisch|tt~Tatarisch|ug~Uigurisch|uk~Ukrainisch|ur~Urdu|uz~Usbekisch|vi~Vietnamesisch|wo~Wolof|xh~Xhosa|yi~Jiddisch|yo~Yoruba|yue~Kantonesisch|zh~Chinesisch|zh_Hans~Chinesisch (vereinfacht)|zh_Hant~Chinesisch (traditionell)|zu~Zulu
        Nr=001~Welt|150~Europa|419~Lateinamerika|AC~Ascension|AD~Andorra|AE~Vereinigte Arabische Emirate|AF~Afghanistan|AG~Antigua und Barbuda|AI~Anguilla|AL~Albanien|AM~Armenien|AO~Angola|AQ~Antarktis|AR~Argentinien|AS~Amerikanisch-Samoa|AT~Österreich|AU~Australien|AW~Aruba|AX~Ålandinseln|AZ~Aserbaidschan|BA~Bosnien und Herzegowina|BB~Barbados|BD~Bangladesch|BE~Belgien|BF~Burkina Faso|BG~Bulgarien|BH~Bahrain|BI~Burundi|BJ~Benin|BL~St. Barthélemy|BM~Bermuda|BN~Brunei Darussalam|BO~Bolivien|BQ~Karibische Niederlande|BR~Brasilien|BS~Bahamas|BT~Bhutan|BV~Bouvetinsel|BW~Botsuana|BY~Belarus|BZ~Belize|CA~Kanada|CC~Kokosinseln|CD~Kongo-Kinshasa|CF~Zentralafrikanische Republik|CG~Kongo-Brazzaville|CH~Schweiz|CI~Côte d’Ivoire|CK~Cookinseln|CL~Chile|CM~Kamerun|CN~China, Festland|CO~Kolumbien|CP~Clipperton-Insel|CR~Costa Rica|CU~Kuba|CV~Cabo Verde|CW~Curaçao|CX~Weihnachtsinsel|CY~Zypern|CZ~Tschechien|DE~Deutschland|DG~Diego Garcia|DJ~Dschibuti|DK~Dänemark|DM~Dominica|DO~Dominikanische Republik|DZ~Algerien|EA~Ceuta und Melilla|EC~Ecuador|EE~Estland|EG~Ägypten|EH~Westsahara|ER~Eritrea|ES~Spanien|ET~Äthiopien|EU~Europäische Union|EZ~Eurozone|FI~Finnland|FJ~Fidschi|FK~Falklandinseln|FM~Mikronesien|FO~Färöer|FR~Frankreich|GA~Gabun|GB~Vereinigtes Königreich|GD~Grenada|GE~Georgien|GF~Französisch-Guayana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Grönland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Äquatorialguinea|GR~Griechenland|GS~Südgeorgien und die Südlichen Sandwichinseln|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hongkong|HM~Heard und McDonaldinseln|HN~Honduras|HR~Kroatien|HT~Haiti|HU~Ungarn|IC~Kanarische Inseln|ID~Indonesien|IE~Irland|IL~Israel|IM~Isle of Man|IN~Indien|IO~Chagos-Archipel|IQ~Irak|IR~Iran|IS~Island|IT~Italien|JE~Jersey|JM~Jamaika|JO~Jordanien|JP~Japan|KE~Kenia|KG~Kirgisistan|KH~Kambodscha|KI~Kiribati|KM~Komoren|KN~St. Kitts und Nevis|KP~Nordkorea|KR~Südkorea|KW~Kuwait|KY~Kaimaninseln|KZ~Kasachstan|LA~Laos|LB~Libanon|LC~St. Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Litauen|LU~Luxemburg|LV~Lettland|LY~Libyen|MA~Marokko|MC~Monaco|MD~Republik Moldau|ME~Montenegro|MF~St. Martin|MG~Madagaskar|MH~Marshallinseln|MK~Nordmazedonien|ML~Mali|MM~Myanmar|MN~Mongolei|MO~Macao|MP~Nördliche Marianen|MQ~Martinique|MR~Mauretanien|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Malediven|MW~Malawi|MX~Mexiko|MY~Malaysia|MZ~Mosambik|NA~Namibia|NC~Neukaledonien|NE~Niger|NF~Norfolkinsel|NG~Nigeria|NI~Nicaragua|NL~Niederlande|NO~Norwegen|NP~Nepal|NR~Nauru|NU~Niue|NZ~Neuseeland|OM~Oman|PA~Panama|PE~Peru|PF~Französisch-Polynesien|PG~Papua-Neuguinea|PH~Philippinen|PK~Pakistan|PL~Polen|PM~St. Pierre und Miquelon|PN~Pitcairninseln|PR~Puerto Rico|PS~Palästinensische Autonomiegebiete|PT~Portugal|PW~Palau|PY~Paraguay|QA~Katar|QO~Äußeres Ozeanien|RE~Réunion|RO~Rumänien|RS~Serbien|RU~Russland|RW~Ruanda|SA~Saudi-Arabien|SB~Salomonen|SC~Seychellen|SD~Sudan|SE~Schweden|SG~Singapur|SH~St. Helena|SI~Slowenien|SJ~Spitzbergen und Jan Mayen|SK~Slowakei|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~Südsudan|ST~São Tomé und Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syrien|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks- und Caicosinseln|TD~Tschad|TF~Französische Süd- und Antarktisgebiete|TG~Togo|TH~Thailand|TJ~Tadschikistan|TK~Tokelau|TL~Timor-Leste|TM~Turkmenistan|TN~Tunesien|TO~Tonga|TR~Türkei|TT~Trinidad und Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tansania|UA~Ukraine|UG~Uganda|UM~Amerikanische Überseeinseln|UN~Vereinte Nationen|US~Vereinigte Staaten|UY~Uruguay|UZ~Usbekistan|VA~Vatikanstadt|VC~St. Vincent und die Grenadinen|VE~Venezuela|VG~Britische Jungferninseln|VI~Amerikanische Jungferninseln|VN~Vietnam|VU~Vanuatu|WF~Wallis und Futuna|WS~Samoa|XA~Pseudo-Akzente|XB~Pseudo-Bidi|XK~Kosovo|YE~Jemen|YT~Mayotte|ZA~Südafrika|ZM~Sambia|ZW~Simbabwe|ZZ~Unbekannte Region
        cXXX=¤|¤|Unbekannte Währung
        Nv=Posix
        Ns=Latn~Lateinisch|Cyrl~Kyrillisch|Arab~Arabisch|Hans~Vereinfachtes Chinesisch|Hant~Traditionelles Chinesisch|Jpan~Japanisch|Kore~Koreanisch|Grek~Griechisch|Hebr~Hebräisch|Deva~Devanagari
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=„|“|‚|‘
        """#
    private static let de_CH = #"""
        <de
        n=.|'|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤-#,##0.00|¤ #,##0.00;¤-#,##0.00
        Es=So|Mo|Di|Mi|Do|Fr|Sa
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EEEEHm~EEEE, HH:mm|EEEEHms~EEEE, HH:mm:ss|EEEEhm~EEEE, h:mm a|EEEEhms~EEEE, h:mm:ss a|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d. MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~dd.MM.y GGGGG|H~HH 'Uhr'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEEEEd~EEEE, d.M.|MEd~E d.M.|MMM~LLL|MMMEEEEd~EEEE, d. MMM|MMMEd~E d. MMM|MMMMEEEEd~EEEE, d. MMMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMd~d.MM.|MMdd~dd.MM.|Md~d.M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEEEEd~EEEE, d.M.y|yMEd~E d.M.y|yMM~MM.y|yMMM~MMM y|yMMMEEEEd~EEEE, d. MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMMdd~dd.MM.y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cEUR=EUR|EUR|Euro|
        Nr=001~Welt|150~Europa|419~Lateinamerika|AC~Ascension|AD~Andorra|AE~Vereinigte Arabische Emirate|AF~Afghanistan|AG~Antigua und Barbuda|AI~Anguilla|AL~Albanien|AM~Armenien|AO~Angola|AQ~Antarktis|AR~Argentinien|AS~Amerikanisch-Samoa|AT~Österreich|AU~Australien|AW~Aruba|AX~Ålandinseln|AZ~Aserbaidschan|BA~Bosnien und Herzegowina|BB~Barbados|BD~Bangladesch|BE~Belgien|BF~Burkina Faso|BG~Bulgarien|BH~Bahrain|BI~Burundi|BJ~Benin|BL~St. Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivien|BQ~Karibische Niederlande|BR~Brasilien|BS~Bahamas|BT~Bhutan|BV~Bouvetinsel|BW~Botswana|BY~Belarus|BZ~Belize|CA~Kanada|CC~Kokosinseln|CD~Kongo-Kinshasa|CF~Zentralafrikanische Republik|CG~Kongo-Brazzaville|CH~Schweiz|CI~Côte d’Ivoire|CK~Cookinseln|CL~Chile|CM~Kamerun|CN~China, Festland|CO~Kolumbien|CP~Clipperton-Insel|CR~Costa Rica|CU~Kuba|CV~Kapverden|CW~Curaçao|CX~Weihnachtsinsel|CY~Zypern|CZ~Tschechien|DE~Deutschland|DG~Diego Garcia|DJ~Dschibuti|DK~Dänemark|DM~Dominica|DO~Dominikanische Republik|DZ~Algerien|EA~Ceuta und Melilla|EC~Ecuador|EE~Estland|EG~Ägypten|EH~Westsahara|ER~Eritrea|ES~Spanien|ET~Äthiopien|EU~Europäische Union|EZ~Eurozone|FI~Finnland|FJ~Fidschi|FK~Falklandinseln|FM~Mikronesien|FO~Färöer|FR~Frankreich|GA~Gabun|GB~Vereinigtes Königreich|GD~Grenada|GE~Georgien|GF~Französisch-Guayana|GG~Guernsey|GH~Ghana|GI~Gibraltar|GL~Grönland|GM~Gambia|GN~Guinea|GP~Guadeloupe|GQ~Äquatorialguinea|GR~Griechenland|GS~Südgeorgien und die Südlichen Sandwichinseln|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hongkong|HM~Heard und McDonaldinseln|HN~Honduras|HR~Kroatien|HT~Haiti|HU~Ungarn|IC~Kanarische Inseln|ID~Indonesien|IE~Irland|IL~Israel|IM~Isle of Man|IN~Indien|IO~Chagos-Archipel|IQ~Irak|IR~Iran|IS~Island|IT~Italien|JE~Jersey|JM~Jamaika|JO~Jordanien|JP~Japan|KE~Kenia|KG~Kirgisistan|KH~Kambodscha|KI~Kiribati|KM~Komoren|KN~St. Kitts und Nevis|KP~Nordkorea|KR~Südkorea|KW~Kuwait|KY~Kaimaninseln|KZ~Kasachstan|LA~Laos|LB~Libanon|LC~St. Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Litauen|LU~Luxemburg|LV~Lettland|LY~Libyen|MA~Marokko|MC~Monaco|MD~Republik Moldau|ME~Montenegro|MF~St. Martin|MG~Madagaskar|MH~Marshallinseln|MK~Nordmazedonien|ML~Mali|MM~Myanmar|MN~Mongolei|MO~Macao|MP~Nördliche Marianen|MQ~Martinique|MR~Mauretanien|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Malediven|MW~Malawi|MX~Mexiko|MY~Malaysia|MZ~Mosambik|NA~Namibia|NC~Neukaledonien|NE~Niger|NF~Norfolkinsel|NG~Nigeria|NI~Nicaragua|NL~Niederlande|NO~Norwegen|NP~Nepal|NR~Nauru|NU~Niue|NZ~Neuseeland|OM~Oman|PA~Panama|PE~Peru|PF~Französisch-Polynesien|PG~Papua-Neuguinea|PH~Philippinen|PK~Pakistan|PL~Polen|PM~St. Pierre und Miquelon|PN~Pitcairninseln|PR~Puerto Rico|PS~Palästinensische Autonomiegebiete|PT~Portugal|PW~Palau|PY~Paraguay|QA~Katar|QO~Äusseres Ozeanien|RE~Réunion|RO~Rumänien|RS~Serbien|RU~Russland|RW~Ruanda|SA~Saudi-Arabien|SB~Salomon-Inseln|SC~Seychellen|SD~Sudan|SE~Schweden|SG~Singapur|SH~St. Helena|SI~Slowenien|SJ~Spitzbergen und Jan Mayen|SK~Slowakei|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~Südsudan|ST~São Tomé und Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Syrien|SZ~Eswatini|TA~Tristan da Cunha|TC~Turks- und Caicosinseln|TD~Tschad|TF~Französische Süd- und Antarktisgebiete|TG~Togo|TH~Thailand|TJ~Tadschikistan|TK~Tokelau|TL~Osttimor|TM~Turkmenistan|TN~Tunesien|TO~Tonga|TR~Türkei|TT~Trinidad und Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tansania|UA~Ukraine|UG~Uganda|UM~Amerikanische Überseeinseln|UN~Vereinte Nationen|US~Vereinigte Staaten|UY~Uruguay|UZ~Usbekistan|VA~Vatikanstadt|VC~St. Vincent und die Grenadinen|VE~Venezuela|VG~Britische Jungferninseln|VI~Amerikanische Jungferninseln|VN~Vietnam|VU~Vanuatu|WF~Wallis und Futuna|WS~Samoa|XA~Pseudo-Akzente|XB~Pseudo-Bidi|XK~Kosovo|YE~Jemen|YT~Mayotte|ZA~Südafrika|ZM~Sambia|ZW~Zimbabwe|ZZ~Unbekannte Region
        """#
    private static let it = #"""
        n=,|.|%|+|-|E|∞|NaN|2|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        ks=0K|00K|000K|0 Mln|00 Mln|000 Mln|0 Mld|00 Mld|000 Mld|0 Bln|00 Bln|000 Bln
        kl=one~mille;other~0 mila|00 mila|000 mila|one~0 milione;other~0 milioni|00 milioni|000 milioni|one~0 miliardo;other~0 miliardi|00 miliardi|000 miliardi|one~0 mille miliardi;other~0 mila miliardi|00 mila miliardi|000 mila miliardi
        Mw=gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre
        Ma=gen|feb|mar|apr|mag|giu|lug|ago|set|ott|nov|dic
        Mn=G|F|M|A|M|G|L|A|S|O|N|D
        Ew=domenica|lunedì|martedì|mercoledì|giovedì|venerdì|sabato
        Ea=dom|lun|mar|mer|gio|ven|sab
        En=D|L|M|M|G|V|S
        Es=dom|lun|mar|mer|gio|ven|sab
        Qw=1º trimestre|2º trimestre|3º trimestre|4º trimestre
        Qa=T1|T2|T3|T4
        Qn=1|2|3|4
        Gw=avanti Cristo|dopo Cristo
        Ga=a.C.|d.C.
        Gn=aC|dC
        Bw=afternoon1~del pomeriggio|evening1~di sera|morning1~di mattina|night1~di notte|noon~mezzogiorno
        Ba=afternoon1~di pomeriggio|evening1~di sera|morning1~di mattina|night1~di notte|noon~mezzogiorno
        aw=AM|PM
        an=m.|p.
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'alle' 'ore' {0}|{1} 'alle' 'ore' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~dd/MM/y GGGGG|H~H|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E dd/MM|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E dd/MM/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|anno|trimestre|mese|settimana|giorno della settimana|giorno|ora|minuto|secondo|fuso orario
        rwyear=-1~anno scorso|0~quest'anno|1~anno prossimo|+one~tra {0} anno|+other~tra {0} anni|-one~{0} anno fa|-other~{0} anni fa
        rsyear=-1~anno scorso|0~quest'anno|1~anno prossimo|+one~tra {0} anno|+other~tra {0} anni|-one~{0} anno fa|-other~{0} anni fa
        rnyear=-1~anno scorso|0~quest'anno|1~anno prossimo|+one~tra {0} anno|+other~tra {0} anni|-one~{0} anno fa|-other~{0} anni fa
        rwmonth=-1~mese scorso|0~questo mese|1~mese prossimo|+one~tra {0} mese|+other~tra {0} mesi|-one~{0} mese fa|-other~{0} mesi fa
        rsmonth=-1~mese scorso|0~questo mese|1~mese prossimo|+one~tra {0} mese|+other~tra {0} mesi|-one~{0} mese fa|-other~{0} mesi fa
        rnmonth=-1~mese scorso|0~questo mese|1~mese prossimo|+one~tra {0} mese|+other~tra {0} mesi|-one~{0} mese fa|-other~{0} mesi fa
        rwweek=-1~settimana scorsa|0~questa settimana|1~settimana prossima|+one~tra {0} settimana|+other~tra {0} settimane|-one~{0} settimana fa|-other~{0} settimane fa
        rsweek=-1~sett. scorsa|0~questa sett.|1~sett. prossima|+one~tra {0} sett.|+other~tra {0} sett.|-one~{0} sett. fa|-other~{0} sett. fa
        rnweek=-1~sett. scorsa|0~questa sett.|1~sett. prossima|+one~tra {0} sett.|+other~tra {0} sett.|-one~{0} sett. fa|-other~{0} sett. fa
        rwday=-1~ieri|-2~l'altro ieri|0~oggi|1~domani|2~dopodomani|+one~tra {0} giorno|+other~tra {0} giorni|-one~{0} giorno fa|-other~{0} giorni fa
        rsday=-1~ieri|-2~l'altro ieri|0~oggi|1~domani|2~dopodomani|+one~tra {0} g|+other~tra {0} gg|-one~{0} g fa|-other~{0} gg fa
        rnday=-1~ieri|-2~l'altro ieri|0~oggi|1~domani|2~dopodomani|+one~tra {0} g|+other~tra {0} gg|-one~{0} g fa|-other~{0} gg fa
        rwhour=0~quest'ora|+one~tra {0} ora|+other~tra {0} ore|-one~{0} ora fa|-other~{0} ore fa
        rshour=0~quest'ora|+one~tra {0} h|+other~tra {0} h|-one~{0} h fa|-other~{0} h fa
        rnhour=0~quest'ora|+one~tra {0} h|+other~tra {0} h|-one~{0} h fa|-other~{0} h fa
        rwminute=0~questo minuto|+one~tra {0} minuto|+other~tra {0} minuti|-one~{0} minuto fa|-other~{0} minuti fa
        rsminute=0~questo minuto|+one~tra {0} min|+other~tra {0} min|-one~{0} min fa|-other~{0} min fa
        rnminute=0~questo minuto|+one~tra {0} min|+other~tra {0} min|-one~{0} min fa|-other~{0} min fa
        rwsecond=0~ora|+one~tra {0} secondo|+other~tra {0} secondi|-one~{0} secondo fa|-other~{0} secondi fa
        rssecond=0~ora|+one~tra {0} sec.|+other~tra {0} sec.|-one~{0} sec. fa|-other~{0} sec. fa
        rnsecond=0~ora|+one~tra {0} s|+other~tra {0} s|-one~{0} s fa|-other~{0} s fa
        rwquarter=-1~trimestre scorso|0~questo trimestre|1~trimestre prossimo|+one~tra {0} trimestre|+other~tra {0} trimestri|-one~{0} trimestre fa|-other~{0} trimestri fa
        rsquarter=-1~trim. scorso|0~questo trim.|1~trim. prossimo|+one~tra {0} trim.|+other~tra {0} trim.|-one~{0} trim. fa|-other~{0} trim. fa
        rnquarter=-1~trim. scorso|0~questo trim.|1~trim. prossimo|+one~tra {0} trim.|+other~tra {0} trim.|-one~{0} trim. fa|-other~{0} trim. fa
        uwyear=one~{0} anno|other~{0} anni
        usyear=one~{0} anno|other~{0} anni
        unyear=one~{0} anno|other~{0} anni
        uwmonth=one~{0} mese|other~{0} mesi
        usmonth=one~{0} mese|other~{0} mesi
        unmonth=one~{0} mese|other~{0} mesi
        uwweek=one~{0} settimana|other~{0} settimane
        usweek={0} sett.
        unweek={0} sett.
        uwday=one~{0} giorno|other~{0} giorni
        usday=one~{0} giorno|other~{0} giorni
        unday={0} g
        uwhour=one~{0} ora|other~{0} ore
        ushour={0} h
        unhour={0} h
        uwminute=one~{0} minuto|other~{0} minuti
        usminute={0} min
        unminute={0} min
        uwsecond=one~{0} secondo|other~{0} secondi
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=one~{0} millisecondo|other~{0} millisecondi
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} microsecondo|other~{0} microsecondi
        usmicrosecond={0} μs
        unmicrosecond={0}μs
        uwnanosecond=one~{0} nanosecondo|other~{0} nanosecondi
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte={0} byte
        usbyte={0} byte
        unbyte={0}B
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte={0} petabyte
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        las={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lan={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        low={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        los={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        lon={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        luw={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lus={0} e {1}|{0}, {1}|{0}, {1}|{0} e {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|dollaro statunitense|one~dollaro statunitense;other~dollari statunitensi
        cEUR=€|€|euro|
        cGBP=£|£|sterlina britannica|one~sterlina britannica;other~sterline britanniche
        cJPY=JPY|¥|yen giapponese|one~yen giapponese;other~yen giapponesi
        cBRL=BRL|R$|real brasiliano|one~real brasiliano;other~real brasiliani
        cCNY=CN¥|¥|yuan cinese|one~yuan cinese;other~yuan cinesi
        cINR=INR|₹|rupia indiana|one~rupia indiana;other~rupie indiane
        cCAD=CA$|$|dollaro canadese|one~dollaro canadese;other~dollari canadesi
        cAUD=A$|$|dollaro australiano|one~dollaro australiano;other~dollari australiani
        cMXN=MXN|$|peso messicano|one~peso messicano;other~pesos messicani
        cKRW=KRW|₩|won sudcoreano|one~won sudcoreano;other~won sudcoreani
        cCHF=CHF||franco svizzero|one~franco svizzero;other~franchi svizzeri
        cSEK=SEK|kr|corona svedese|one~corona svedese;other~corone svedesi
        cNOK=NOK|NKr|corona norvegese|one~corona norvegese;other~corone norvegesi
        cDKK=DKK|kr|corona danese|one~corona danese;other~corone danesi
        cPLN=PLN|zł|zloty polacco|one~zloty polacco;other~zloty polacchi
        cCZK=CZK|Kč|corona ceca|one~corona ceca;other~corone ceche
        cHUF=HUF|Ft|fiorino ungherese|one~fiorino ungherese;other~fiorini ungheresi
        cTRY=TRY|₺|lira turca|one~lira turca;other~lire turche
        cRUB=RUB|₽|rublo russo|one~rublo russo;other~rubli russi
        cUAH=UAH|₴|grivnia ucraina|one~grivnia ucraina;other~grivnie ucraine
        cILS=₪|₪|nuovo siclo israeliano|one~nuovo siclo israeliano;other~nuovi sicli israeliani
        cZAR=ZAR|R|rand sudafricano|one~rand sudafricano;other~rand sudafricani
        cARS=ARS|$|peso argentino|one~peso argentino;other~pesos argentini
        cCLP=CLP|$|peso cileno|one~peso cileno;other~pesos cileni
        cCOP=COP|$|peso colombiano|one~peso colombiano;other~pesos colombiani
        cPEN=PEN||sol peruviano|one~sol peruviano;other~sol peruviani
        cNZD=NZ$|$|dollaro neozelandese|one~dollaro neozelandese;other~dollari neozelandesi
        cHKD=HKD|$|dollaro di Hong Kong|one~dollaro di Hong Kong;other~dollari di Hong Kong
        cSGD=SGD|$|dollaro di Singapore|one~dollaro di Singapore;other~dollari di Singapore
        cTWD=TWD|NT$|nuovo dollaro taiwanese|one~nuovo dollaro taiwanese;other~nuovi dollari taiwanesi
        cTHB=฿|฿|baht thailandese|one~baht thailandese;other~baht thailandesi
        cIDR=IDR|Rp|rupia indonesiana|one~rupia indonesiana;other~rupie indonesiane
        cMYR=MYR|RM|ringgit malese|one~ringgit malese;other~ringgit malesi
        cPHP=₱|₱|peso filippino|one~peso filippino;other~pesos filippini
        cVND=VND|₫|dong vietnamita|one~dong vietnamita;other~dong vietnamiti
        cSAR=SAR||riyal saudita|one~riyal saudita;other~riyal sauditi
        cAED=AED||dirham degli Emirati Arabi Uniti|dirham degli EAU
        cEGP=EGP|£E|sterlina egiziana|one~sterlina egiziana;other~sterline egiziane
        cNGN=NGN|₦|naira nigeriana|one~naira nigeriana;other~naire nigeriane
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Ora {0}|Ora standard: {0}|Ora legale: {0}
        zAmerica_Eastern=Ora orientale USA|Ora standard orientale USA|Ora legale orientale USA|||
        zAmerica_Central=Ora centrale USA|Ora standard centrale USA|Ora legale centrale USA|||
        zAmerica_Mountain=Ora Montagne Rocciose USA|Ora standard Montagne Rocciose USA|Ora legale Montagne Rocciose USA|||
        zAmerica_Pacific=Ora del Pacifico USA|Ora standard del Pacifico USA|Ora legale del Pacifico USA|||
        zAlaska=Ora dell’Alaska|Ora standard dell’Alaska|Ora legale dell’Alaska|||
        zHawaii_Aleutian=Ora delle isole Hawaii-Aleutine|Ora standard delle Isole Hawaii-Aleutine|Ora legale delle Isole Hawaii-Aleutine|||
        zAtlantic=Ora dell’Atlantico|Ora standard dell’Atlantico|Ora legale dell’Atlantico|||
        zBrasilia=Ora di Brasilia|Ora standard di Brasilia|Ora legale di Brasilia|||
        zArgentina=Ora dell’Argentina|Ora standard dell’Argentina|Ora legale dell’Argentina|||
        zChile=Ora del Cile|Ora standard del Cile|Ora legale del Cile|||
        zColombia=Ora della Colombia|Ora standard della Colombia|Ora legale della Colombia|||
        zGMT=|Ora del meridiano di Greenwich||||
        zEurope_Western=Ora dell’Europa occidentale|Ora standard dell’Europa occidentale|Ora legale dell’Europa occidentale|WET|WET|WEST
        zEurope_Central=Ora dell’Europa centrale|Ora standard dell’Europa centrale|Ora legale dell’Europa centrale|CET|CET|CEST
        zEurope_Eastern=Ora dell’Europa orientale|Ora standard dell’Europa orientale|Ora legale dell’Europa orientale|EET|EET|EEST
        zMoscow=Ora di Mosca|Ora standard di Mosca|Ora legale di Mosca|||
        zIsrael=Ora di Israele|Ora standard di Israele|Ora legale di Israele|||
        zGulf=|Ora del Golfo||||
        zIndia=|Ora standard dell’India||||
        zPakistan=Ora del Pakistan|Ora standard del Pakistan|Ora legale del Pakistan|||
        zIndochina=|Ora dell’Indocina||||
        zChina=Ora della Cina|Ora standard della Cina|Ora legale della Cina|||
        zHong_Kong=Ora di Hong Kong|Ora standard di Hong Kong|Ora legale di Hong Kong|||
        zSingapore=|Ora di Singapore||||
        zJapan=Ora del Giappone|Ora standard del Giappone|Ora legale del Giappone|||
        zKorea=Ora coreana|Ora standard coreana|Ora legale coreana|||
        zAustralia_Western=Ora dell’Australia occidentale|Ora standard dell’Australia occidentale|Ora legale dell’Australia occidentale|||
        zAustralia_Central=Ora dell’Australia centrale|Ora standard dell’Australia centrale|Ora legale dell’Australia centrale|||
        zAustralia_Eastern=Ora dell’Australia orientale|Ora standard dell’Australia orientale|Ora legale dell’Australia orientale|||
        zLord_Howe=Ora di Lord Howe|Ora standard di Lord Howe|Ora legale di Lord Howe|||
        zNew_Zealand=Ora della Nuova Zelanda|Ora standard della Nuova Zelanda|Ora legale della Nuova Zelanda|||
        zAfrica_Southern=|Ora dell’Africa meridionale||||
        zAfrica_Western=Ora dell’Africa occidentale|Ora standard dell’Africa occidentale|Ora legale dell’Africa occidentale|||
        zAfrica_Eastern=|Ora dell’Africa orientale||||
        zOwn=Tempo coordinato universale|Ora legale del Regno Unito|Ora legale dell’Irlanda|
        Nl=aa~afar|af~afrikaans|am~amarico|ar~arabo|as~assamese|az~azerbaigiano|be~bielorusso|bg~bulgaro|bn~bengalese|bo~tibetano|bs~bosniaco|ca~catalano|cs~ceco|cy~gallese|da~danese|de~tedesco|el~greco|en~inglese|eo~esperanto|es~spagnolo|et~estone|eu~basco|fa~persiano|fi~finlandese|fil~filippino|fr~francese|ga~irlandese|gl~galiziano|gu~gujarati|he~ebraico|hi~hindi|hr~croato|hu~ungherese|hy~armeno|id~indonesiano|is~islandese|it~italiano|ja~giapponese|jv~giavanese|ka~georgiano|kk~kazako|km~khmer|kn~kannada|ko~coreano|ku~curdo|ky~kirghiso|la~latino|lb~lussemburghese|lo~lao|lt~lituano|lv~lettone|mg~malgascio|mi~maori|mk~macedone|ml~malayalam|mn~mongolo|mr~marathi|ms~malese|mt~maltese|my~birmano|nb~norvegese bokmål|ne~nepalese|nl~olandese|nn~norvegese nynorsk|no~norvegese|or~odia|pa~punjabi|pl~polacco|ps~pashto|pt~portoghese|qu~quechua|ro~rumeno|ru~russo|rw~kinyarwanda|sa~sanscrito|sd~sindhi|si~singalese|sk~slovacco|sl~sloveno|so~somalo|sq~albanese|sr~serbo|su~sundanese|sv~svedese|sw~swahili|ta~tamil|te~telugu|tg~tagico|th~thailandese|tk~turcomanno|tl~tagalog|tr~turco|tt~tataro|ug~uiguro|uk~ucraino|ur~urdu|uz~uzbeco|vi~vietnamita|wo~wolof|xh~xhosa|yi~yiddish|yo~yoruba|yue~cantonese|zh~cinese|zh_Hans~cinese semplificato|zh_Hant~cinese tradizionale|zu~zulu
        Nr=001~Mondo|150~Europa|419~America Latina|AC~Isola Ascensione|AD~Andorra|AE~Emirati Arabi Uniti|AF~Afghanistan|AG~Antigua e Barbuda|AI~Anguilla|AL~Albania|AM~Armenia|AO~Angola|AQ~Antartide|AR~Argentina|AS~Samoa Americane|AT~Austria|AU~Australia|AW~Aruba|AX~Isole Åland|AZ~Azerbaigian|BA~Bosnia ed Erzegovina|BB~Barbados|BD~Bangladesh|BE~Belgio|BF~Burkina Faso|BG~Bulgaria|BH~Bahrein|BI~Burundi|BJ~Benin|BL~Saint-Barthélemy|BM~Bermuda|BN~Brunei|BO~Bolivia|BQ~Caraibi Olandesi|BR~Brasile|BS~Bahamas|BT~Bhutan|BV~Isola Bouvet|BW~Botswana|BY~Bielorussia|BZ~Belize|CA~Canada|CC~Isole Cocos (Keeling)|CD~Congo-Kinshasa|CF~Repubblica Centrafricana|CG~Congo-Brazzaville|CH~Svizzera|CI~Côte d'Ivoire|CK~Isole Cook|CL~Cile|CM~Camerun|CN~Cina continentale|CO~Colombia|CP~Isola di Clipperton|CR~Costa Rica|CU~Cuba|CV~Capo Verde|CW~Curaçao|CX~Isola Christmas|CY~Cipro|CZ~Cechia|DE~Germania|DG~Diego Garcia|DJ~Gibuti|DK~Danimarca|DM~Dominica|DO~Repubblica Dominicana|DZ~Algeria|EA~Ceuta e Melilla|EC~Ecuador|EE~Estonia|EG~Egitto|EH~Sahara Occidentale|ER~Eritrea|ES~Spagna|ET~Etiopia|EU~Unione europea|EZ~Eurozona|FI~Finlandia|FJ~Figi|FK~Isole Falkland|FM~Micronesia|FO~Isole Fær Øer|FR~Francia|GA~Gabon|GB~Regno Unito|GD~Grenada|GE~Georgia|GF~Guyana Francese|GG~Guernsey|GH~Ghana|GI~Gibilterra|GL~Groenlandia|GM~Gambia|GN~Guinea|GP~Guadalupa|GQ~Guinea Equatoriale|GR~Grecia|GS~Georgia del Sud e Sandwich Australi|GT~Guatemala|GU~Guam|GW~Guinea-Bissau|GY~Guyana|HK~Hong Kong|HM~Isole Heard e McDonald|HN~Honduras|HR~Croazia|HT~Haiti|HU~Ungheria|IC~Isole Canarie|ID~Indonesia|IE~Irlanda|IL~Israele|IM~Isola di Man|IN~India|IO~Isole Chagos|IQ~Iraq|IR~Iran|IS~Islanda|IT~Italia|JE~Jersey|JM~Giamaica|JO~Giordania|JP~Giappone|KE~Kenya|KG~Kirghizistan|KH~Cambogia|KI~Kiribati|KM~Comore|KN~Saint Kitts e Nevis|KP~Corea del Nord|KR~Corea del Sud|KW~Kuwait|KY~Isole Cayman|KZ~Kazakistan|LA~Laos|LB~Libano|LC~Saint Lucia|LI~Liechtenstein|LK~Sri Lanka|LR~Liberia|LS~Lesotho|LT~Lituania|LU~Lussemburgo|LV~Lettonia|LY~Libia|MA~Marocco|MC~Monaco|MD~Moldavia|ME~Montenegro|MF~Saint Martin|MG~Madagascar|MH~Isole Marshall|MK~Macedonia del Nord|ML~Mali|MM~Myanmar (Birmania)|MN~Mongolia|MO~Macao|MP~Isole Marianne Settentrionali|MQ~Martinica|MR~Mauritania|MS~Montserrat|MT~Malta|MU~Mauritius|MV~Maldive|MW~Malawi|MX~Messico|MY~Malaysia|MZ~Mozambico|NA~Namibia|NC~Nuova Caledonia|NE~Niger|NF~Isola Norfolk|NG~Nigeria|NI~Nicaragua|NL~Paesi Bassi|NO~Norvegia|NP~Nepal|NR~Nauru|NU~Niue|NZ~Nuova Zelanda|OM~Oman|PA~Panama|PE~Perù|PF~Polinesia Francese|PG~Papua Nuova Guinea|PH~Filippine|PK~Pakistan|PL~Polonia|PM~Saint-Pierre e Miquelon|PN~Isole Pitcairn|PR~Portorico|PS~Territori Palestinesi|PT~Portogallo|PW~Palau|PY~Paraguay|QA~Qatar|QO~Oceania lontana|RE~Riunione|RO~Romania|RS~Serbia|RU~Russia|RW~Ruanda|SA~Arabia Saudita|SB~Isole Salomone|SC~Seychelles|SD~Sudan|SE~Svezia|SG~Singapore|SH~Sant'Elena|SI~Slovenia|SJ~Svalbard e Jan Mayen|SK~Slovacchia|SL~Sierra Leone|SM~San Marino|SN~Senegal|SO~Somalia|SR~Suriname|SS~Sud Sudan|ST~São Tomé e Príncipe|SV~El Salvador|SX~Sint Maarten|SY~Siria|SZ~Eswatini|TA~Tristan da Cunha|TC~Isole Turks e Caicos|TD~Ciad|TF~Terre Australi Francesi|TG~Togo|TH~Thailandia|TJ~Tagikistan|TK~Tokelau|TL~Timor Est|TM~Turkmenistan|TN~Tunisia|TO~Tonga|TR~Turchia|TT~Trinidad e Tobago|TV~Tuvalu|TW~Taiwan|TZ~Tanzania|UA~Ucraina|UG~Uganda|UM~Isole Minori Esterne degli Stati Uniti|UN~Nazioni Unite|US~Stati Uniti|UY~Uruguay|UZ~Uzbekistan|VA~Città del Vaticano|VC~Saint Vincent e Grenadine|VE~Venezuela|VG~Isole Vergini Britanniche|VI~Isole Vergini Americane|VN~Vietnam|VU~Vanuatu|WF~Wallis e Futuna|WS~Samoa|XA~Pseudo-accenti|XB~Pseudo-bidi|XK~Kosovo|YE~Yemen|YT~Mayotte|ZA~Sudafrica|ZM~Zambia|ZW~Zimbabwe|ZZ~Regione sconosciuta
        cXXX=¤|¤|valuta sconosciuta
        Nv=computer
        Ns=Latn~latino|Cyrl~cirillico|Arab~arabo|Hans~han semplificato|Hant~han tradizionale|Jpan~giapponese|Kore~coreano|Grek~greco|Hebr~ebraico|Deva~devanagari|Thai~thailandese
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|“|”
        """#
    private static let nl = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;(¤ #,##0.00)
        ks=0K|00K|000K|0 mln'.'|00 mln'.'|000 mln'.'|0 mld'.'|00 mld'.'|000 mld'.'|0 bln'.'|00 bln'.'|000 bln'.'
        kl=0 duizend|00 duizend|000 duizend|0 miljoen|00 miljoen|000 miljoen|0 miljard|00 miljard|000 miljard|0 biljoen|00 biljoen|000 biljoen
        Mw=januari|februari|maart|april|mei|juni|juli|augustus|september|oktober|november|december
        Ma=jan|feb|mrt|apr|mei|jun|jul|aug|sep|okt|nov|dec
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=zondag|maandag|dinsdag|woensdag|donderdag|vrijdag|zaterdag
        Ea=zo|ma|di|wo|do|vr|za
        En=Z|M|D|W|D|V|Z
        Es=zo|ma|di|wo|do|vr|za
        Qw=1e kwartaal|2e kwartaal|3e kwartaal|4e kwartaal
        Qa=K1|K2|K3|K4
        Qn=1|2|3|4
        Gw=voor Christus|na Christus
        Ga=v.Chr.|n.Chr.
        Gn=v.C.|n.C.
        Ba=afternoon1~’s middags|evening1~’s avonds|morning1~’s ochtends|night1~’s nachts
        cap=1
        aw=AM|PM
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd-MM-y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'om' {0}|{1} 'om' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d-M|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|Md~d-M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M-y|yMEd~E d-M-y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d-M-y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|tijdperk|jaar|kwartaal|maand|week|dag van de week|dag|uur|minuut|seconde|tijdzone
        rwyear=-1~vorig jaar|0~dit jaar|1~volgend jaar|+one~over {0} jaar|+other~over {0} jaar|-one~{0} jaar geleden|-other~{0} jaar geleden
        rsyear=-1~vorig jaar|0~dit jaar|1~volgend jaar|+one~over {0} jaar|+other~over {0} jaar|-one~{0} jaar geleden|-other~{0} jaar geleden
        rnyear=-1~vorig jaar|0~dit jaar|1~volgend jaar|+one~over {0} jaar|+other~over {0} jaar|-one~{0} jaar geleden|-other~{0} jaar geleden
        rwmonth=-1~vorige maand|0~deze maand|1~volgende maand|+one~over {0} maand|+other~over {0} maanden|-one~{0} maand geleden|-other~{0} maanden geleden
        rsmonth=-1~vorige maand|0~deze maand|1~volgende maand|+one~over {0} maand|+other~over {0} maanden|-one~{0} maand geleden|-other~{0} maanden geleden
        rnmonth=-1~vorige maand|0~deze maand|1~volgende maand|+one~over {0} maand|+other~over {0} maanden|-one~{0} maand geleden|-other~{0} maanden geleden
        rwweek=-1~vorige week|0~deze week|1~volgende week|+one~over {0} week|+other~over {0} weken|-one~{0} week geleden|-other~{0} weken geleden
        rsweek=-1~vorige week|0~deze week|1~volgende week|+one~over {0} week|+other~over {0} weken|-one~{0} week geleden|-other~{0} weken geleden
        rnweek=-1~vorige week|0~deze week|1~volgende week|+one~over {0} week|+other~over {0} weken|-one~{0} week geleden|-other~{0} weken geleden
        rwday=-1~gisteren|-2~eergisteren|0~vandaag|1~morgen|2~overmorgen|+one~over {0} dag|+other~over {0} dagen|-one~{0} dag geleden|-other~{0} dagen geleden
        rsday=-1~gisteren|-2~eergisteren|0~vandaag|1~morgen|2~overmorgen|+one~over {0} dag|+other~over {0} dgn|-one~{0} dag geleden|-other~{0} dgn geleden
        rnday=-1~gisteren|-2~eergisteren|0~vandaag|1~morgen|2~overmorgen|+one~over {0} dag|+other~over {0} dgn|-one~{0} dag geleden|-other~{0} dgn geleden
        rwhour=0~binnen een uur|+one~over {0} uur|+other~over {0} uur|-one~{0} uur geleden|-other~{0} uur geleden
        rshour=0~binnen een uur|+one~over {0} uur|+other~over {0} uur|-one~{0} uur geleden|-other~{0} uur geleden
        rnhour=0~binnen een uur|+one~over {0} uur|+other~over {0} uur|-one~{0} uur geleden|-other~{0} uur geleden
        rwminute=0~binnen een minuut|+one~over {0} minuut|+other~over {0} minuten|-one~{0} minuut geleden|-other~{0} minuten geleden
        rsminute=0~binnen een minuut|+one~over {0} min.|+other~over {0} min.|-one~{0} min. geleden|-other~{0} min. geleden
        rnminute=0~binnen een minuut|+one~over {0} min.|+other~over {0} min.|-one~{0} min. geleden|-other~{0} min. geleden
        rwsecond=0~nu|+one~over {0} seconde|+other~over {0} seconden|-one~{0} seconde geleden|-other~{0} seconden geleden
        rssecond=0~nu|+one~over {0} sec.|+other~over {0} sec.|-one~{0} sec. geleden|-other~{0} sec. geleden
        rnsecond=0~nu|+one~over {0} sec.|+other~over {0} sec.|-one~{0} sec. geleden|-other~{0} sec. geleden
        rwquarter=-1~vorig kwartaal|0~dit kwartaal|1~volgend kwartaal|+one~over {0} kwartaal|+other~over {0} kwartalen|-one~{0} kwartaal geleden|-other~{0} kwartalen geleden
        rsquarter=-1~vorig kwartaal|0~dit kwartaal|1~volgend kwartaal|+one~over {0} kwart.|+other~over {0} kwart.|-one~{0} kwart. geleden|-other~{0} kwart. geleden
        rnquarter=-1~vorig kwartaal|0~dit kwartaal|1~volgend kwartaal|+one~over {0} kw.|+other~over {0} kw.|-one~{0} kw. geleden|-other~{0} kw. geleden
        uwyear={0} jaar
        usyear={0} jr
        unyear={0} jr
        uwmonth=one~{0} maand|other~{0} maanden
        usmonth={0} mnd
        unmonth={0} m
        uwweek=one~{0} week|other~{0} weken
        usweek=one~{0} wk|other~{0} wkn
        unweek={0} w
        uwday=one~{0} dag|other~{0} dagen
        usday=one~{0} dag|other~{0} dagen
        unday={0} d
        uwhour={0} uur
        ushour={0} uur
        unhour={0} u
        uwminute=one~{0} minuut|other~{0} minuten
        usminute={0} min
        unminute={0} m
        uwsecond=one~{0} seconde|other~{0} seconden
        ussecond={0} sec
        unsecond={0} s
        uwmillisecond=one~{0} milliseconde|other~{0} milliseconden
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} microseconde|other~{0} microseconden
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanoseconde|other~{0} nanoseconden
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} byte
        usbyte={0} byte
        unbyte={0} byte
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} petabyte
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} en {1}|{0}, {1}|{0}, {1}|{0} en {1}
        las={0} & {1}|{0}, {1}|{0}, {1}|{0} & {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} of {1}|{0}, {1}|{0}, {1}|{0} of {1}
        los={0} of {1}|{0}, {1}|{0}, {1}|{0} of {1}
        lon={0} of {1}|{0}, {1}|{0}, {1}|{0} of {1}
        luw={0} en {1}|{0}, {1}|{0}, {1}|{0} en {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        cUSD=US$|$|Amerikaanse dollar|
        cEUR=€|€|Euro|euro
        cGBP=£|£|Britse pond|
        cJPY=JP¥|¥|Japanse yen|
        cBRL=R$|R$|Braziliaanse real|
        cCNY=CN¥|¥|Chinese yuan|
        cINR=₹|₹|Indiase roepie|
        cCAD=C$|$|Canadese dollar|
        cAUD=AU$|$|Australische dollar|
        cMXN=MX$|$|Mexicaanse peso|
        cKRW=₩|₩|Zuid-Koreaanse won|
        cCHF=CHF||Zwitserse frank|
        cSEK=SEK|kr|Zweedse kroon|one~Zweedse kroon;other~Zweedse kronen
        cNOK=NOK|kr|Noorse kroon|one~Noorse kroon;other~Noorse kronen
        cDKK=DKK|kr|Deense kroon|one~Deense kroon;other~Deense kronen
        cPLN=PLN|zł|Poolse zloty|
        cCZK=CZK|Kč|Tsjechische kroon|one~Tsjechische kroon;other~Tsjechische kronen
        cHUF=HUF|Ft|Hongaarse forint|
        cTRY=TRY|₺|Turkse lira|
        cRUB=RUB|₽|Russische roebel|
        cUAH=UAH|₴|Oekraïense hryvnia|
        cILS=₪|₪|Israëlische nieuwe shekel|
        cZAR=ZAR|R|Zuid-Afrikaanse rand|
        cARS=ARS|$|Argentijnse peso|
        cCLP=CLP|$|Chileense peso|
        cCOP=COP|$|Colombiaanse peso|
        cPEN=PEN||Peruaanse sol|
        cNZD=NZ$|$|Nieuw-Zeelandse dollar|
        cHKD=HK$|$|Hongkongse dollar|
        cSGD=SGD|$|Singaporese dollar|
        cTWD=NT$|NT$|Nieuwe Taiwanese dollar|
        cTHB=฿|฿|Thaise baht|
        cIDR=IDR|Rp|Indonesische roepia|
        cMYR=MYR|RM|Maleisische ringgit|
        cPHP=PHP|₱|Filipijnse peso|
        cVND=₫|₫|Vietnamese dong|
        cSAR=SAR||Saoedi-Arabische riyal|
        cAED=AED||Verenigde Arabische Emiraten-dirham|VAE-dirham
        cEGP=EGP|E£|Egyptisch pond|
        cNGN=NGN|₦|Nigeriaanse naira|
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|tijd in {0}|standaardtijd in {0}|zomertijd in {0}
        zAmerica_Eastern=Eastern-tijd|Eastern-standaardtijd|Eastern-zomertijd|ET|EST|EDT
        zAmerica_Central=Central-tijd|Central-standaardtijd|Central-zomertijd|CT|CST|CDT
        zAmerica_Mountain=Mountain-tijd|Mountain-standaardtijd|Mountain-zomertijd|MT|MST|MDT
        zAmerica_Pacific=Pacific-tijd|Pacific-standaardtijd|Pacific-zomertijd|PT|PST|PDT
        zAlaska=Alaska-tijd|Alaska-standaardtijd|Alaska-zomertijd|AKT|AKST|AKDT
        zHawaii_Aleutian=Hawaii-Aleoetische tijd|Hawaii-Aleoetische standaardtijd|Hawaii-Aleoetische zomertijd|HAT|HAST|HADT
        zAtlantic=Atlantic-tijd|Atlantic-standaardtijd|Atlantic-zomertijd|AT|AST|ADT
        zBrasilia=Braziliaanse tijd|Braziliaanse standaardtijd|Braziliaanse zomertijd|||
        zArgentina=Argentijnse tijd|Argentijnse standaardtijd|Argentijnse zomertijd|||
        zChile=Chileense tijd|Chileense standaardtijd|Chileense zomertijd|||
        zColombia=Colombiaanse tijd|Colombiaanse standaardtijd|Colombiaanse zomertijd|||
        zGMT=|Greenwich Mean Time|||GMT|
        zEurope_Western=West-Europese tijd|West-Europese standaardtijd|West-Europese zomertijd|WET|WET|WEST
        zEurope_Central=Midden-Europese tijd|Midden-Europese standaardtijd|Midden-Europese zomertijd|CET|CET|CEST
        zEurope_Eastern=Oost-Europese tijd|Oost-Europese standaardtijd|Oost-Europese zomertijd|EET|EET|EEST
        zMoscow=Moskou-tijd|Moskou-standaardtijd|Moskou-zomertijd|||
        zIsrael=Israëlische tijd|Israëlische standaardtijd|Israëlische zomertijd|||
        zGulf=|Golf-standaardtijd||||
        zIndia=|Indiase tijd||||
        zPakistan=Pakistaanse tijd|Pakistaanse standaardtijd|Pakistaanse zomertijd|||
        zIndochina=|Indochinese tijd||||
        zChina=Chinese tijd|Chinese standaardtijd|Chinese zomertijd|||
        zHong_Kong=Hongkongse tijd|Hongkongse standaardtijd|Hongkongse zomertijd|||
        zSingapore=|Singaporese standaardtijd||||
        zJapan=Japanse tijd|Japanse standaardtijd|Japanse zomertijd|||
        zKorea=Koreaanse tijd|Koreaanse standaardtijd|Koreaanse zomertijd|||
        zAustralia_Western=West-Australische tijd|West-Australische standaardtijd|West-Australische zomertijd|||
        zAustralia_Central=Midden-Australische tijd|Midden-Australische standaardtijd|Midden-Australische zomertijd|||
        zAustralia_Eastern=Oost-Australische tijd|Oost-Australische standaardtijd|Oost-Australische zomertijd|||
        zLord_Howe=Lord Howe-eilandse tijd|Lord Howe-eilandse standaardtijd|Lord Howe-eilandse zomertijd|||
        zNew_Zealand=Nieuw-Zeelandse tijd|Nieuw-Zeelandse standaardtijd|Nieuw-Zeelandse zomertijd|||
        zAfrica_Southern=|Zuid-Afrikaanse tijd||||
        zAfrica_Western=West-Afrikaanse tijd|West-Afrikaanse standaardtijd|West-Afrikaanse zomertijd|||
        zAfrica_Eastern=|Oost-Afrikaanse tijd||||
        zOwn=gecoördineerde wereldtijd|Britse zomertijd|Ierse standaardtijd|
        Nl=aa~Afar|af~Afrikaans|am~Amhaars|ar~Arabisch|as~Assamees|az~Azerbeidzjaans|be~Belarussisch|bg~Bulgaars|bn~Bengaals|bo~Tibetaans|bs~Bosnisch|ca~Catalaans|cs~Tsjechisch|cy~Welsh|da~Deens|de~Duits|el~Grieks|en~Engels|eo~Esperanto|es~Spaans|et~Estisch|eu~Baskisch|fa~Perzisch|fi~Fins|fil~Filipijns|fr~Frans|ga~Iers|gl~Galicisch|gu~Gujarati|he~Hebreeuws|hi~Hindi|hr~Kroatisch|hu~Hongaars|hy~Armeens|id~Indonesisch|is~IJslands|it~Italiaans|ja~Japans|jv~Javaans|ka~Georgisch|kk~Kazachs|km~Khmer|kn~Kannada|ko~Koreaans|ku~Koerdisch|ky~Kirgizisch|la~Latijn|lb~Luxemburgs|lo~Laotiaans|lt~Litouws|lv~Lets|mg~Malagassisch|mi~Maori|mk~Macedonisch|ml~Malayalam|mn~Mongools|mr~Marathi|ms~Maleis|mt~Maltees|my~Birmaans|nb~Noors - Bokmål|ne~Nepalees|nl~Nederlands|nn~Noors - Nynorsk|no~Noors|or~Odia|pa~Punjabi|pl~Pools|ps~Pasjtoe|pt~Portugees|qu~Quechua|ro~Roemeens|ru~Russisch|rw~Kinyarwanda|sa~Sanskriet|sd~Sindhi|si~Singalees|sk~Slowaaks|sl~Sloveens|so~Somalisch|sq~Albanees|sr~Servisch|su~Soendanees|sv~Zweeds|sw~Swahili|ta~Tamil|te~Telugu|tg~Tadzjieks|th~Thai|tk~Turkmeens|tl~Tagalog|tr~Turks|tt~Tataars|ug~Oeigoers|uk~Oekraïens|ur~Urdu|uz~Oezbeeks|vi~Vietnamees|wo~Wolof|xh~Xhosa|yi~Jiddisch|yo~Yoruba|yue~Kantonees|zh~Chinees|zu~Zoeloe
        cXXX=¤|¤|onbekende munteenheid
        Nv=Computer
        Ns=Latn~Latijns|Cyrl~Cyrillisch|Arab~Arabisch|Hans~vereenvoudigd Chinees|Hant~traditioneel Chinees|Jpan~Japans|Kore~Koreaans|Grek~Grieks|Hebr~Hebreeuws|Deva~Devanagari
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=‘|’|‘|’
        """#
    private static let sv = #"""
        n=,| |%|+|−|×10^|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 tn|00 tn|000 tn|0 mn|00 mn|000 mn|0 md|00 md|000 md|0 bn|00 bn|000 bn
        kl=0 tusen|00 tusen|000 tusen|one~0 miljon;other~0 miljoner|one~00 miljon;other~00 miljoner|000 miljoner|one~0 miljard;other~0 miljarder|00 miljarder|000 miljarder|one~0 biljon;other~0 biljoner|00 biljoner|000 biljoner
        Mw=januari|februari|mars|april|maj|juni|juli|augusti|september|oktober|november|december
        Ma=jan.|feb.|mars|apr.|maj|juni|juli|aug.|sep.|okt.|nov.|dec.
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=söndag|måndag|tisdag|onsdag|torsdag|fredag|lördag
        Ea=sön|mån|tis|ons|tors|fre|lör
        En=S|M|T|O|T|F|L
        Es=sö|må|ti|on|to|fr|lö
        Qw=1:a kvartalet|2:a kvartalet|3:e kvartalet|4:e kvartalet
        Qa=K1|K2|K3|K4
        Qn=1|2|3|4
        Gw=före Kristus|efter Kristus
        Ga=f.Kr.|e.Kr.
        Gn=f.Kr.|e.Kr.
        Bw=afternoon1~på eftermiddagen|evening1~på kvällen|morning1~på morgonen|morning2~på förmiddagen|night1~på natten
        Ba=afternoon1~på efterm.|evening1~på kvällen|morning1~på morg.|morning2~på förm.|night1~på natten
        Bn=afternoon1~på efterm.|evening1~på kvällen|morning1~på morg.|morning2~på förm.|night1~på natten
        aw=fm|em
        an=fm|em
        D='kl'. HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|y-MM-dd|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~y-MM-dd GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~MMM|MMMEd~E d MMM|MMMMEd~E d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMd~d/M|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y-MM|yMEd~E, y-MM-dd|yMM~y-MM|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~y-MM-dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|år|kvartal|månad|vecka|veckodag|dag|timme|minut|sekund|tidszon
        rwyear=-1~förra året|0~i år|1~nästa år|+one~om {0} år|+other~om {0} år|-one~för {0} år sedan|-other~för {0} år sedan
        rsyear=-1~förra året|0~i år|1~nästa år|+one~om {0} år|+other~om {0} år|-one~för {0} år sen|-other~för {0} år sen
        rnyear=-1~förra året|0~i år|1~nästa år|+one~+{0} år|+other~+{0} år|-one~−{0} år|-other~−{0} år
        rwmonth=-1~förra månaden|0~den här månaden|1~nästa månad|+one~om {0} månad|+other~om {0} månader|-one~för {0} månad sedan|-other~för {0} månader sedan
        rsmonth=-1~förra mån.|0~denna mån.|1~nästa mån.|+one~om {0} mån.|+other~om {0} mån.|-one~för {0} mån. sen|-other~för {0} mån. sen
        rnmonth=-1~förra mån.|0~denna mån.|1~nästa mån.|+one~+{0} mån.|+other~+{0} mån.|-one~−{0} mån|-other~−{0} mån
        rwweek=-1~förra veckan|0~denna vecka|1~nästa vecka|+one~om {0} vecka|+other~om {0} veckor|-one~för {0} vecka sedan|-other~för {0} veckor sedan
        rsweek=-1~förra v.|0~denna v.|1~nästa v.|+one~om {0} v.|+other~om {0} v.|-one~för {0} v. sedan|-other~för {0} v. sedan
        rnweek=-1~förra v.|0~denna v.|1~nästa v.|+one~+{0} v.|+other~+{0} v.|-one~−{0} v|-other~−{0} v
        rwday=-1~igår|-2~i förrgår|0~idag|1~imorgon|2~i övermorgon|+one~om {0} dag|+other~om {0} dagar|-one~för {0} dag sedan|-other~för {0} dagar sedan
        rsday=-1~igår|-2~i förrgår|0~idag|1~imorgon|2~i övermorgon|+one~om {0} d|+other~om {0} d|-one~för {0} d sedan|-other~för {0} d sedan
        rnday=-1~igår|-2~i förrgår|0~idag|1~imorgon|2~i övermorgon|+one~+{0} d|+other~+{0} d|-one~−{0} d|-other~−{0} d
        rwhour=0~denna timme|+one~om {0} timme|+other~om {0} timmar|-one~för {0} timme sedan|-other~för {0} timmar sedan
        rshour=0~denna timme|+one~om {0} tim|+other~om {0} tim|-one~för {0} tim sedan|-other~för {0} tim sedan
        rnhour=0~denna timme|+one~+{0} h|+other~+{0} h|-one~−{0} h|-other~−{0} h
        rwminute=0~denna minut|+one~om {0} minut|+other~om {0} minuter|-one~för {0} minut sedan|-other~för {0} minuter sedan
        rsminute=0~denna minut|+one~om {0} min|+other~om {0} min|-one~för {0} min sen|-other~för {0} min sen
        rnminute=0~denna minut|+one~+{0} min|+other~+{0} min|-one~−{0} min|-other~−{0} min
        rwsecond=0~nu|+one~om {0} sekund|+other~om {0} sekunder|-one~för {0} sekund sedan|-other~för {0} sekunder sedan
        rssecond=0~nu|+one~om {0} sek|+other~om {0} sek|-one~för {0} s sen|-other~för {0} s sen
        rnsecond=0~nu|+one~+{0} s|+other~+{0} s|-one~−{0} s|-other~−{0} s
        rwquarter=-1~förra kvartalet|0~detta kvartal|1~nästa kvartal|+one~om {0} kvartal|+other~om {0} kvartal|-one~för {0} kvartal sedan|-other~för {0} kvartal sedan
        rsquarter=-1~förra kv.|0~detta kv.|1~nästa kv.|+one~om {0} kv.|+other~om {0} kv.|-one~för {0} kv. sen|-other~för {0} kv. sen
        rnquarter=-1~förra kv.|0~detta kv.|1~nästa kv.|+one~+{0} kv.|+other~+{0} kv.|-one~−{0} kv|-other~−{0} kv
        uwyear={0} år
        usyear={0} år
        unyear={0} å
        uwmonth=one~{0} månad|other~{0} månader
        usmonth={0} mån
        unmonth={0} m
        uwweek=one~{0} vecka|other~{0} veckor
        usweek={0} v
        unweek={0} v
        uwday={0} dygn
        usday={0} d
        unday={0} d
        uwhour=one~{0} timme|other~{0} timmar
        ushour={0} tim
        unhour={0} h
        uwminute=one~{0} minut|other~{0} minuter
        usminute={0} min
        unminute={0} m
        uwsecond=one~{0} sekund|other~{0} sekunder
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=one~{0} millisekund|other~{0} millisekunder
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} mikrosekund|other~{0} mikrosekunder
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanosekund|other~{0} nanosekunder
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} byte
        usbyte={0} B
        unbyte={0}B
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte={0} petabyte
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0} och {1}|{0}, {1}|{0}, {1}|{0} och {1}
        las={0} och {1}|{0}, {1}|{0}, {1}|{0} och {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        los={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        lon={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        luw={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|US-dollar|US-dollar
        cEUR=€|€|euro|
        cGBP=GBP|£|brittiskt pund|one~brittiskt pund;other~brittiska pund
        cJPY=JPY|¥|japansk yen|one~japansk yen;other~japanska yen
        cBRL=BR$|R$|brasiliansk real|one~brasiliansk real;other~brasilianska real
        cCNY=CNY|¥|kinesisk yuan|one~kinesisk yuan;other~kinesiska yuan
        cINR=INR|₹|indisk rupie|one~indisk rupie;other~indiska rupier
        cCAD=CA$|$|kanadensisk dollar|one~kanadensisk dollar;other~kanadensiska dollar
        cAUD=AUD|$|australisk dollar|one~australisk dollar;other~australiska dollar
        cMXN=MX$|$|mexikansk peso|one~mexikansk peso;other~mexikanska pesos
        cKRW=KRW|₩|sydkoreansk won|one~sydkoreansk won;other~sydkoreanska won
        cCHF=CHF||schweizisk franc|one~schweizisk franc;other~schweiziska franc
        cSEK=kr|kr|svensk krona|one~svensk krona;other~svenska kronor
        cNOK=Nkr|kr|norsk krona|one~norsk krona;other~norska kronor
        cDKK=Dkr|kr|dansk krona|one~dansk krona;other~danska kronor
        cPLN=PLN|zł|polsk zloty|one~polsk zloty;other~polska zloty
        cCZK=CZK|Kč|tjeckisk koruna|one~tjeckisk koruna;other~tjeckiska koruna
        cHUF=HUF|Ft|ungersk forint|one~ungersk forint;other~ungerska forinter
        cTRY=TRY|₺|turkisk lira|one~turkisk lira;other~turkiska lira
        cRUB=RUB|₽|rysk rubel|one~rysk rubel;other~ryska rubel
        cUAH=UAH|₴|ukrainsk hryvnia|one~ukrainsk hryvnia;other~ukrainska hryvnia
        cILS=₪|₪|israelisk ny shekel|one~israelisk ny shekel;other~israeliska nya shekel
        cZAR=ZAR|R|sydafrikansk rand|one~sydafrikansk rand;other~sydafrikanska rand
        cARS=ARS|$|argentinsk peso|one~argentinsk peso;other~argentinska pesos
        cCLP=CLP|$|chilensk peso|one~chilensk peso;other~chilenska pesos
        cCOP=COP|$|colombiansk peso|one~colombiansk peso;other~colombianska pesos
        cPEN=PEN||peruansk sol|one~peruansk sol;other~peruanska sol
        cNZD=NZD|$|nyzeeländsk dollar|one~nyzeeländsk dollar;other~nyzeeländska dollar
        cHKD=HKD|$|Hongkongdollar|
        cSGD=SGD|$|singaporiansk dollar|one~singaporiansk dollar;other~singaporianska dollar
        cTWD=TWD|NT$|Taiwandollar|Taiwandollar
        cTHB=THB|฿|thailändsk baht|one~thailändsk baht;other~thailändska baht
        cIDR=IDR|Rp|indonesisk rupie|one~indonesisk rupie;other~indonesiska rupier
        cMYR=MYR|RM|malaysisk ringgit|one~malaysisk ringgit;other~malaysiska ringgiter
        cPHP=PHP|₱|filippinsk peso|one~filippinsk peso;other~filippinska pesos
        cVND=VND|₫|vietnamesisk dong|one~vietnamesisk dong;other~vietnamesiska dong
        cSAR=SAR||saudisk riyal|one~saudisk riyal;other~saudiska riyal
        cAED=AED||emiratisk dirham|
        cEGP=EG£|E£|egyptiskt pund|one~egyptiskt pund;other~egyptiska pund
        cNGN=NGN|₦|nigeriansk naira|one~nigeriansk naira;other~nigerianska naira
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;−HH:mm|{0}tid|{0} (normaltid)|{0} (sommartid)
        zAmerica_Eastern=östnordamerikansk tid|östnordamerikansk normaltid|östnordamerikansk sommartid|||
        zAmerica_Central=centralnordamerikansk tid|centralnordamerikansk normaltid|centralnordamerikansk sommartid|||
        zAmerica_Mountain=Klippiga bergentid|Klippiga bergen, normaltid|Klippiga bergen, sommartid|||
        zAmerica_Pacific=västnordamerikansk tid|västnordamerikansk normaltid|västnordamerikansk sommartid|||
        zAlaska=Alaskatid|Alaska, normaltid|Alaska, sommartid|||
        zHawaii_Aleutian=Honolulutid|Honolulu, normaltid|Honolulu, sommartid|||
        zAtlantic=nordamerikansk atlanttid|nordamerikansk atlantnormaltid|nordamerikansk atlantsommartid|||
        zBrasilia=Brasiliatid|Brasilia, normaltid|Brasilia, sommartid|||
        zArgentina=östargentinsk tid|östargentinsk normaltid|östargentinsk sommartid|||
        zChile=chilensk tid|chilensk normaltid|chilensk sommartid|||
        zColombia=colombiansk tid|colombiansk normaltid|colombiansk sommartid|||
        zGMT=|Greenwichtid|||GMT|
        zEurope_Western=västeuropeisk tid|västeuropeisk normaltid|västeuropeisk sommartid|WET|WET|WEST
        zEurope_Central=centraleuropeisk tid|centraleuropeisk normaltid|centraleuropeisk sommartid|CET|CET|CEST
        zEurope_Eastern=östeuropeisk tid|östeuropeisk normaltid|östeuropeisk sommartid|EET|EET|EEST
        zMoscow=Moskvatid|Moskva, normaltid|Moskva, sommartid|||
        zIsrael=israelisk tid|israelisk normaltid|israelisk sommartid|||
        zGulf=|Persiska vikentid||||
        zIndia=|indisk tid||||
        zPakistan=pakistansk tid|pakistansk normaltid|pakistansk sommartid|||
        zIndochina=|indokinesisk tid||||
        zChina=kinesisk tid|kinesisk normaltid|kinesisk sommartid|||
        zHong_Kong=Hongkongtid|Hongkong, normaltid|Hongkong, sommartid|||
        zSingapore=|Singaporetid||||
        zJapan=japansk tid|japansk normaltid|japansk sommartid|||
        zKorea=koreansk tid|koreansk normaltid|koreansk sommartid|||
        zAustralia_Western=västaustralisk tid|västaustralisk normaltid|västaustralisk sommartid|||
        zAustralia_Central=centralaustralisk tid|centralaustralisk normaltid|centralaustralisk sommartid|||
        zAustralia_Eastern=östaustralisk tid|östaustralisk normaltid|östaustralisk sommartid|||
        zLord_Howe=Lord Howetid|Lord Howe, normaltid|Lord Howe, sommartid|||
        zNew_Zealand=nyzeeländsk tid|nyzeeländsk normaltid|nyzeeländsk sommartid|||
        zAfrica_Southern=|sydafrikansk tid||||
        zAfrica_Western=västafrikansk tid|västafrikansk normaltid|västafrikansk sommartid|||
        zAfrica_Eastern=|östafrikansk tid||||
        zOwn=koordinerad universell tid|brittisk sommartid|irländsk sommartid|
        Nl=aa~afar|af~afrikaans|am~amhariska|ar~arabiska|as~assamesiska|az~azerbajdzjanska|be~belarusiska|bg~bulgariska|bn~bengali|bo~tibetanska|bs~bosniska|ca~katalanska|cs~tjeckiska|cy~walesiska|da~danska|de~tyska|el~grekiska|en~engelska|eo~esperanto|es~spanska|et~estniska|eu~baskiska|fa~persiska|fi~finska|fil~filippinska|fr~franska|ga~iriska|gl~galiciska|gu~gujarati|he~hebreiska|hi~hindi|hr~kroatiska|hu~ungerska|hy~armeniska|id~indonesiska|is~isländska|it~italienska|ja~japanska|jv~javanesiska|ka~georgiska|kk~kazakiska|km~kambodjanska|kn~kannada|ko~koreanska|ku~kurdiska|ky~kirgiziska|la~latin|lb~luxemburgiska|lo~laotiska|lt~litauiska|lv~lettiska|mg~malagassiska|mi~maori|mk~makedonska|ml~malayalam|mn~mongoliska|mr~marathi|ms~malajiska|mt~maltesiska|my~burmesiska|nb~norskt bokmål|ne~nepalesiska|nl~nederländska|nn~nynorska|no~norska|or~oriya|pa~punjabi|pl~polska|ps~afghanska|pt~portugisiska|qu~quechua|ro~rumänska|ru~ryska|rw~kinjarwanda|sa~sanskrit|sd~sindhi|si~singalesiska|sk~slovakiska|sl~slovenska|so~somaliska|sq~albanska|sr~serbiska|su~sundanesiska|sv~svenska|sw~swahili|ta~tamil|te~telugu|tg~tadzjikiska|th~thailändska|tk~turkmeniska|tl~tagalog|tr~turkiska|tt~tatariska|ug~uiguriska|uk~ukrainska|ur~urdu|uz~uzbekiska|vi~vietnamesiska|wo~wolof|xh~xhosa|yi~jiddisch|yo~yoruba|yue~kantonesiska|zh~kinesiska|zh_Hans~förenklad kinesiska|zh_Hant~traditionell kinesiska|zu~zulu
        cXXX=¤|¤|okänd valuta
        Nv=Posix
        Ns=Latn~latinska|Cyrl~kyrilliska|Arab~arabiska|Hans~förenklade han-tecken|Hant~traditionella han-tecken|Jpan~japanska|Kore~koreanska|Grek~grekiska|Hebr~hebreiska|Deva~devanagari|Thai~thailändska
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=”|”|’|’
        """#
    private static let da = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 t|00 t|000 t|0 mio'.'|00 mio'.'|000 mio'.'|0 mia'.'|00 mia'.'|000 mia'.'|0 bio'.'|00 bio'.'|000 bio'.'
        kl=0 tusind|00 tusind|000 tusind|one~0 million;other~0 millioner|00 millioner|000 millioner|one~0 milliard;other~0 milliarder|00 milliarder|000 milliarder|one~0 billion;other~0 billioner|00 billioner|000 billioner
        Mw=januar|februar|marts|april|maj|juni|juli|august|september|oktober|november|december
        Ma=jan.|feb.|mar.|apr.|maj|jun.|jul.|aug.|sep.|okt.|nov.|dec.
        La=jan|feb|mar|apr|maj|jun|jul|aug|sep|okt|nov|dec
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=søndag|mandag|tirsdag|onsdag|torsdag|fredag|lørdag
        Ea=søn.|man.|tirs.|ons.|tors.|fre.|lør.
        En=S|M|T|O|T|F|L
        Es=sø.|ma.|ti.|on.|to.|fr.|lø.
        Qw=1. kvartal|2. kvartal|3. kvartal|4. kvartal
        Qa=1. kvt.|2. kvt.|3. kvt.|4. kvt.
        Qn=1|2|3|4
        Gw=før Kristus|efter Kristus
        Ga=f.Kr.|e.Kr.
        Gn=fKr|eKr
        Ba=afternoon1~om eftermiddagen|evening1~om aftenen|morning1~om morgenen|morning2~om formiddagen|night1~om natten
        aw=AM|PM
        an=a|p
        D=HH.mm.ss zzzz|HH.mm.ss z|HH.mm.ss|HH.mm|EEEE 'den' d. MMMM y|d. MMMM y|d. MMM y|dd.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        Dt={1} 'kl'. {0}|{1} 'kl'. {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~E|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E HH.mm|EHms~E HH.mm.ss|Ed~E d.|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~d.M.y GGGGG|H~HH|Hm~HH.mm|Hms~HH.mm.ss|Hmsv~HH.mm.ss v|Hmv~HH.mm v|M~M|MEd~E d.M|MMM~MMM|MMMEd~E d. MMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~dd.MM|Md~d.M|d~d.|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~M.y|yMEd~E d.M.y|yMM~MM.y|yMMM~MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|æra|år|kvartal|måned|uge|ugedag|dag|time|minut|sekund|tidszone
        rwyear=-1~sidste år|0~i år|1~næste år|+one~om {0} år|+other~om {0} år|-one~for {0} år siden|-other~for {0} år siden
        rsyear=-1~sidste år|0~i år|1~næste år|+one~om {0} år|+other~om {0} år|-one~{0} år siden|-other~{0} år siden
        rnyear=-1~sidste år|0~i år|1~næste år|+one~om {0} år|+other~om {0} år|-one~{0} år siden|-other~{0} år siden
        rwmonth=-1~sidste måned|0~denne måned|1~næste måned|+one~om {0} måned|+other~om {0} måneder|-one~for {0} måned siden|-other~for {0} måneder siden
        rsmonth=-1~sidste md.|0~denne md.|1~næste md.|+one~om {0} md.|+other~om {0} mdr.|-one~{0} md. siden|-other~{0} mdr. siden
        rnmonth=-1~sidste md.|0~denne md.|1~næste md.|+one~om {0} md.|+other~om {0} mdr.|-one~{0} md. siden|-other~{0} mdr. siden
        rwweek=-1~sidste uge|0~denne uge|1~næste uge|+one~om {0} uge|+other~om {0} uger|-one~for {0} uge siden|-other~for {0} uger siden
        rsweek=-1~sidste uge|0~denne uge|1~næste uge|+one~om {0} uge|+other~om {0} uger|-one~{0} uge siden|-other~{0} uger siden
        rnweek=-1~sidste uge|0~denne uge|1~næste uge|+one~om {0} uge|+other~om {0} uger|-one~{0} uge siden|-other~{0} uger siden
        rwday=-1~i går|-2~i forgårs|0~i dag|1~i morgen|2~i overmorgen|+one~om {0} dag|+other~om {0} dage|-one~for {0} dag siden|-other~for {0} dage siden
        rsday=-1~i går|-2~i forgårs|0~i dag|1~i morgen|2~i overmorgen|+one~om {0} dag|+other~om {0} dage|-one~{0} dag siden|-other~{0} dage siden
        rnday=-1~i går|-2~i forgårs|0~i dag|1~i morgen|2~i overmorgen|+one~om {0} dag|+other~om {0} dage|-one~{0} dag siden|-other~{0} dage siden
        rwhour=0~denne time|+one~om {0} time|+other~om {0} timer|-one~for {0} time siden|-other~for {0} timer siden
        rshour=0~denne time|+one~om {0} time|+other~om {0} timer|-one~{0} time siden|-other~{0} timer siden
        rnhour=0~denne time|+one~om {0} time|+other~om {0} timer|-one~{0} time siden|-other~{0} timer siden
        rwminute=0~dette minut|+one~om {0} minut|+other~om {0} minutter|-one~for {0} minut siden|-other~for {0} minutter siden
        rsminute=0~dette minut|+one~om {0} min.|+other~om {0} min.|-one~{0} min. siden|-other~{0} min. siden
        rnminute=0~dette minut|+one~om {0} min.|+other~om {0} min.|-one~{0} min. siden|-other~{0} min. siden
        rwsecond=0~nu|+one~om {0} sekund|+other~om {0} sekunder|-one~for {0} sekund siden|-other~for {0} sekunder siden
        rssecond=0~nu|+one~om {0} sek.|+other~om {0} sek.|-one~{0} sek. siden|-other~{0} sek. siden
        rnsecond=0~nu|+one~om {0} sek.|+other~om {0} sek.|-one~{0} sek. siden|-other~{0} sek. siden
        rwquarter=-1~sidste kvartal|0~dette kvartal|1~næste kvartal|+one~om {0} kvartal|+other~om {0} kvartaler|-one~for {0} kvartal siden|-other~for {0} kvartaler siden
        rsquarter=-1~sidste kvt.|0~dette kvt.|1~næste kvt.|+one~om {0} kvt.|+other~om {0} kvt.|-one~{0} kvt. siden|-other~{0} kvt. siden
        rnquarter=-1~sidste kvt.|0~dette kvt.|1~næste kvt.|+one~om {0} kvt.|+other~om {0} kvt.|-one~{0} kvt. siden|-other~{0} kvt. siden
        uwyear={0} år
        usyear={0} år
        unyear={0} år
        uwmonth=one~{0} måned|other~{0} måneder
        usmonth=one~{0} md.|other~{0} mdr.
        unmonth={0} m
        uwweek=one~{0} uge|other~{0} uger
        usweek=one~{0} uge|other~{0} uger
        unweek={0} u
        uwday=one~{0} dag|other~{0} dage
        usday=one~{0} dag|other~{0} dage
        unday={0} d
        uwhour=one~{0} time|other~{0} timer
        ushour={0} t.
        unhour={0} t.
        uwminute=one~{0} minut|other~{0} minutter
        usminute={0} min.
        unminute={0} m.
        uwsecond=one~{0} sekund|other~{0} sekunder
        ussecond={0} sek.
        unsecond={0} s
        uwmillisecond=one~{0} millisekund|other~{0} millisekunder
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} mikrosekund|other~{0} mikrosekunder
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanosekund|other~{0} nanosekunder
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=one~{0} byte|other~{0} bytes
        usbyte={0} B
        unbyte={0} B
        uwkilobyte=one~{0} kilobyte|other~{0} kilobytes
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=one~{0} megabyte|other~{0} megabytes
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=one~{0} gigabyte|other~{0} gigabytes
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=one~{0} terabyte|other~{0} terabytes
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=one~{0} petabyte|other~{0} petabytes
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        las={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        lan={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        low={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        los={0} el. {1}|{0}, {1}|{0}, {1}|{0} el. {1}
        lon={0} el. {1}|{0}, {1}|{0}, {1}|{0} el. {1}
        luw={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        lus={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|amerikansk dollar|one~amerikansk dollar;other~amerikanske dollar
        cEUR=€|€|euro|
        cGBP=£|£|britisk pund|one~britisk pund;other~britiske pund
        cJPY=JP¥|¥|japansk yen|one~japansk yen;other~japanske yen
        cBRL=R$|R$|brasiliansk real|one~brasiliansk real;other~brasilianske realer
        cCNY=CN¥|¥|kinesisk yuan|one~kinesisk yuan;other~kinesiske yuan
        cINR=₹|₹|indisk rupee|one~indisk rupee;other~indiske rupees
        cCAD=CA$|$|canadisk dollar|one~canadisk dollar;other~canadiske dollar
        cAUD=AU$|$|australsk dollar|one~australsk dollar;other~australske dollar
        cMXN=MX$|$|mexicansk peso|one~mexicansk peso;other~mexicanske pesos
        cKRW=₩|₩|sydkoreansk won|one~sydkoreansk won;other~sydkoreanske won
        cCHF=CHF||schweizerfranc|
        cSEK=SEK|kr.|svensk krone|one~svensk krone;other~svenske kroner
        cNOK=NOK|kr.|norsk krone|one~norsk krone;other~norske kroner
        cDKK=kr.|kr.|dansk krone|one~dansk krone;other~danske kroner
        cPLN=PLN|zł|polsk zloty|one~polsk zloty;other~polske zloty
        cCZK=CZK|Kč|tjekkisk koruna|one~tjekkisk koruna;other~tjekkiske korunaer
        cHUF=HUF|Ft|ungarsk forint|one~ungarsk forint;other~ungarske forinter
        cTRY=TRY|₺|tyrkisk lira|one~tyrkisk lira;other~tyrkiske lira
        cRUB=RUB|₽|russisk rubel|one~russisk rubel;other~russiske rubler
        cUAH=UAH|₴|ukrainsk grynia|one~ukrainsk grynia;other~ukrainske grynia
        cILS=₪|₪|ny israelsk shekel|one~ny israelsk shekel;other~nye israelske shekel
        cZAR=ZAR|R|sydafrikansk rand|one~sydafrikansk rand;other~sydafrikanske rand
        cARS=ARS|$|argentinsk peso|one~argentinsk peso;other~argentinske pesos
        cCLP=CLP|$|chilensk peso|one~chilensk peso;other~chilenske pesos
        cCOP=COP|$|colombiansk peso|one~colombiansk peso;other~colombianske pesos
        cPEN=PEN||peruansk sol|one~peruansk sol;other~peruanske soles
        cNZD=NZ$|$|newzealandsk dollar|one~newzealandsk dollar;other~newzealandske dollar
        cHKD=HK$|$|hongkongsk dollar|one~hongkongsk dollar;other~hongkongske dollar
        cSGD=SGD|$|singaporeansk dollar|one~singaporeansk dollar;other~singaporeanske dollar
        cTWD=NT$|NT$|ny taiwansk dollar|one~ny taiwansk dollar;other~nye taiwanske dollar
        cTHB=฿|฿|thailandsk baht|one~thailandsk baht;other~thailandske baht
        cIDR=IDR|Rp|indonesisk rupiah|one~indonesisk rupiah;other~indonesiske rupiah
        cMYR=MYR|RM|malaysisk ringgit|one~malaysisk ringgit;other~malaysiske ringgit
        cPHP=PHP|₱|filippinsk peso|one~filippinsk peso;other~filippinske pesos
        cVND=₫|₫|vietnamesisk dong|one~vietnamesisk dong;other~vietnamesiske dong
        cSAR=SAR||saudiarabisk riyal|one~saudiarabisk riyal;other~saudiarabiske riyal
        cAED=AED||dirham fra de Forenede Arabiske Emirater|FAE-dirham
        cEGP=EGP|E£|egyptisk pund|one~egyptisk pund;other~egyptiske pund
        cNGN=NGN|₦|nigeriansk naira|one~nigeriansk naira;other~nigerianske naira
        cp={0} {1}
        z=GMT{0}|GMT|+HH.mm;-HH.mm|{0}-tid|{0}-normaltid|{0}-sommertid
        zAmerica_Eastern=Eastern-tid|Eastern-normaltid|Eastern-sommertid|||
        zAmerica_Central=Central-tid|Central-normaltid|Central-sommertid|||
        zAmerica_Mountain=Mountain-tid|Mountain-normaltid|Mountain-sommertid|||
        zAmerica_Pacific=Pacific-tid|Pacific-normaltid|Pacific-sommertid|||
        zAlaska=Alaska-tid|Alaska-normaltid|Alaska-sommertid|||
        zHawaii_Aleutian=Hawaii-Aleutian-tid|Hawaii-Aleutian-normaltid|Hawaii-Aleutian-sommertid|||
        zAtlantic=Atlantic-tid|Atlantic-normaltid|Atlantic-sommertid|||
        zBrasilia=Brasiliansk tid|Brasiliansk normaltid|Brasiliansk sommertid|||
        zArgentina=Argentisk tid|Argentinsk normaltid|Argentinsk sommertid|||
        zChile=Chilensk tid|Chilensk normaltid|Chilensk sommertid|||
        zColombia=Colombiansk tid|Colombiansk normaltid|Colombiansk sommertid|||
        zGMT=|GMT||||
        zEurope_Western=Vesteuropæisk tid|Vesteuropæisk normaltid|Vesteuropæisk sommertid|WET|WET|WEST
        zEurope_Central=Centraleuropæisk tid|Centraleuropæisk normaltid|Centraleuropæisk sommertid|CET|CET|CEST
        zEurope_Eastern=Østeuropæisk tid|Østeuropæisk normaltid|Østeuropæisk sommertid|EET|EET|EEST
        zMoscow=Moskva-tid|Moskva-normaltid|Moskva-sommertid|||
        zIsrael=Israelsk tid|Israelsk normaltid|Israelsk sommertid|||
        zGulf=|Golflandene-normaltid||||
        zIndia=|Indisk normaltid||||
        zPakistan=Pakistansk tid|Pakistansk normaltid|Pakistansk sommertid|||
        zIndochina=|Indokina-tid||||
        zChina=Kinesisk tid|Kinesisk normaltid|Kinesisk sommertid|||
        zHong_Kong=Hongkong-tid|Hongkong-normaltid|Hongkong-sommertid|||
        zSingapore=|Singapore-tid||||
        zJapan=Japansk tid|Japansk normaltid|Japansk sommertid|||
        zKorea=Koreansk tid|Koreansk normaltid|Koreansk sommertid|||
        zAustralia_Western=Vestaustralsk tid|Vestaustralsk normaltid|Vestaustralsk sommertid|||
        zAustralia_Central=Centralaustralsk tid|Centralaustralsk normaltid|Centralaustralsk sommertid|||
        zAustralia_Eastern=Østaustralsk tid|Østaustralsk normaltid|Østaustralsk sommertid|||
        zLord_Howe=Lord Howe-tid|Lord Howe-normaltid|Lord Howe-sommertid|||
        zNew_Zealand=Newzealandsk tid|Newzealandsk normaltid|Newzealandsk sommertid|||
        zAfrica_Southern=|Sydafrikansk tid||||
        zAfrica_Western=Vestafrikansk tid|Vestafrikansk normaltid|Vestafrikansk sommertid|||
        zAfrica_Eastern=|Østafrikansk tid||||
        zOwn=Koordineret universaltid|Britisk sommertid|Irsk normaltid|
        Nl=aa~afar|af~afrikaans|am~amharisk|ar~arabisk|as~assamesisk|az~aserbajdsjansk|be~belarusisk|bg~bulgarsk|bn~bengali|bo~tibetansk|bs~bosnisk|ca~catalansk|cs~tjekkisk|cy~walisisk|da~dansk|de~tysk|el~græsk|en~engelsk|eo~esperanto|es~spansk|et~estisk|eu~baskisk|fa~persisk|fi~finsk|fil~filippinsk|fr~fransk|ga~irsk|gl~galicisk|gu~gujarati|he~hebraisk|hi~hindi|hr~kroatisk|hu~ungarsk|hy~armensk|id~indonesisk|is~islandsk|it~italiensk|ja~japansk|jv~javanesisk|ka~georgisk|kk~kasakhisk|km~khmer|kn~kannada|ko~koreansk|ku~kurdisk|ky~kirgisisk|la~latin|lb~luxembourgsk|lo~lao|lt~litauisk|lv~lettisk|mg~malagassisk|mi~maori|mk~makedonsk|ml~malayalam|mn~mongolsk|mr~marathi|ms~malajisk|mt~maltesisk|my~burmesisk|nb~norsk bokmål|ne~nepalesisk|nl~nederlandsk|nn~nynorsk|no~norsk|or~oriya|pa~punjabi|pl~polsk|ps~pashto|pt~portugisisk|qu~quechua|ro~rumænsk|ru~russisk|rw~kinyarwanda|sa~sanskrit|sd~sindhi|si~singalesisk|sk~slovakisk|sl~slovensk|so~somali|sq~albansk|sr~serbisk|su~sundanesisk|sv~svensk|sw~swahili|ta~tamil|te~telugu|tg~tadsjikisk|th~thai|tk~turkmensk|tl~tagalog|tr~tyrkisk|tt~tatarisk|ug~uygurisk|uk~ukrainsk|ur~urdu|uz~usbekisk|vi~vietnamesisk|wo~wolof|xh~xhosa|yi~jiddisch|yo~yoruba|yue~kantonesisk|zh~kinesisk|zh_Hans~forenklet kinesisk|zh_Hant~traditionelt kinesisk|zu~zulu
        cXXX=¤|¤|ukendt valuta
        Nv=computer
        Ns=Latn~latinsk|Cyrl~kyrillisk|Arab~arabisk|Hans~forenklet han|Hant~traditionelt han|Jpan~japansk|Kore~koreansk|Grek~græsk|Hebr~hebraisk|Deva~devanagari|Thai~thailandsk
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let nb = #"""
        n=,| |%|+|−|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤;-#,##0.00 ¤|¤ #,##0.00;(¤ #,##0.00)
        ks=0k|00k|000k|0 mill'.'|00 mill'.'|000 mill'.'|0 mrd'.'|00 mrd'.'|000 mrd'.'|0 bill'.'|00 bill'.'|000 bill'.'
        kl=0 tusen|00 tusen|000 tusen|one~0 million;other~0 millioner|00 millioner|000 millioner|one~0 milliard;other~0 milliarder|00 milliarder|000 milliarder|one~0 billion;other~0 billioner|00 billioner|000 billioner
        Mw=januar|februar|mars|april|mai|juni|juli|august|september|oktober|november|desember
        Ma=jan.|feb.|mars|apr.|mai|juni|juli|aug.|sep.|okt.|nov.|des.
        La=jan|feb|mar|apr|mai|jun|jul|aug|sep|okt|nov|des
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=søndag|mandag|tirsdag|onsdag|torsdag|fredag|lørdag
        Ea=søn.|man.|tir.|ons.|tor.|fre.|lør.
        En=S|M|T|O|T|F|L
        Es=sø.|ma.|ti.|on.|to.|fr.|lø.
        Qw=1. kvartal|2. kvartal|3. kvartal|4. kvartal
        Qa=K1|K2|K3|K4
        Qn=1.|2.|3.|4.
        Gw=før Kristus|etter Kristus
        Ga=f.Kr.|e.Kr.
        Gn=f.Kr.|e.Kr.
        Bw=afternoon1~på ettermiddagen|evening1~på kvelden|morning1~på morgenen|morning2~på formiddagen|night1~på natten
        Ba=afternoon1~etterm.|evening1~kveld|morning1~morg.|morning2~form.|night1~natt
        Bn=afternoon1~em.|evening1~kv.|morning1~mg.|morning2~fm.|night1~nt.
        aw=am|pm
        an=a|p
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d. MMMM y|d. MMMM y|d. MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'kl'. {0}|{1} 'kl'. {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~dd.MM.y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L.|MEd~E d.M.|MMM~LLL|MMMEd~E d. MMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~d.M.|Md~d.M.|d~d.|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEd~E d.MM.y|yMM~MM.y|yMMM~MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|tidsalder|år|kvartal|måned|uke|ukedag|dag|time|minutt|sekund|tidssone
        rwyear=-1~i fjor|0~i år|1~neste år|+one~om {0} år|+other~om {0} år|-one~for {0} år siden|-other~for {0} år siden
        rsyear=-1~i fjor|0~i år|1~neste år|+one~om {0} år|+other~om {0} år|-one~for {0} år siden|-other~for {0} år siden
        rnyear=-1~i fjor|0~i år|1~neste år|+one~+{0} år|+other~+{0} år|-one~-{0} år|-other~-{0} år
        rwmonth=-1~forrige måned|0~denne måneden|1~neste måned|+one~om {0} måned|+other~om {0} måneder|-one~for {0} måned siden|-other~for {0} måneder siden
        rsmonth=-1~forrige md.|0~denne md.|1~neste md.|+one~om {0} md.|+other~om {0} md.|-one~for {0} md. siden|-other~for {0} md. siden
        rnmonth=-1~forrige md.|0~denne md.|1~neste md.|+one~+{0} md.|+other~+{0} md.|-one~-{0} md.|-other~-{0} md.
        rwweek=-1~forrige uke|0~denne uken|1~neste uke|+one~om {0} uke|+other~om {0} uker|-one~for {0} uke siden|-other~for {0} uker siden
        rsweek=-1~forrige uke|0~denne uken|1~neste uke|+one~om {0} u.|+other~om {0} u.|-one~for {0} u. siden|-other~for {0} u. siden
        rnweek=-1~forrige uke|0~denne uken|1~neste uke|+one~om {0} u.|+other~om {0} u.|-one~for {0} u. siden|-other~for {0} u. siden
        rwday=-1~i går|-2~i forgårs|0~i dag|1~i morgen|2~i overmorgen|+one~om {0} dag|+other~om {0} dager|-one~for {0} dag siden|-other~for {0} dager siden
        rsday=-1~i går|-2~i forgårs|0~i dag|1~i morgen|2~i overmorgen|+one~om {0} d.|+other~om {0} d.|-one~for {0} d. siden|-other~for {0} d. siden
        rnday=-1~i går|-2~-2 d.|0~i dag|1~i morgen|2~+2 d.|+one~+{0} d.|+other~+{0} d.|-one~-{0} d.|-other~-{0} d.
        rwhour=0~denne timen|+one~om {0} time|+other~om {0} timer|-one~for {0} time siden|-other~for {0} timer siden
        rshour=0~denne timen|+one~om {0} t|+other~om {0} t|-one~for {0} t siden|-other~for {0} t siden
        rnhour=0~denne timen|+one~+{0} t|+other~+{0} t|-one~-{0} t|-other~-{0} t
        rwminute=0~dette minuttet|+one~om {0} minutt|+other~om {0} minutter|-one~for {0} minutt siden|-other~for {0} minutter siden
        rsminute=0~dette minuttet|+one~om {0} min|+other~om {0} min|-one~for {0} min siden|-other~for {0} min siden
        rnminute=0~dette minuttet|+one~+{0} min|+other~+{0} min|-one~-{0} min|-other~-{0} min
        rwsecond=0~nå|+one~om {0} sekund|+other~om {0} sekunder|-one~for {0} sekund siden|-other~for {0} sekunder siden
        rssecond=0~nå|+one~om {0} sek|+other~om {0} sek|-one~for {0} sek siden|-other~for {0} sek siden
        rnsecond=0~nå|+one~+{0} s|+other~+{0} s|-one~-{0} s|-other~-{0} s
        rwquarter=-1~forrige kvartal|0~dette kvartalet|1~neste kvartal|+one~om {0} kvartal|+other~om {0} kvartaler|-one~for {0} kvartal siden|-other~for {0} kvartaler siden
        rsquarter=-1~forrige kv.|0~dette kv.|1~neste kv.|+one~om {0} kv.|+other~om {0} kv.|-one~for {0} kv. siden|-other~for {0} kv. siden
        rnquarter=-1~forrige kv.|0~dette kv.|1~neste kv.|+one~+{0} kv.|+other~+{0} kv.|-one~-{0} kv.|-other~-{0} kv.
        uwyear={0} år
        usyear={0} år
        unyear={0} å
        uwmonth=one~{0} måned|other~{0} måneder
        usmonth={0} md.
        unmonth={0} m
        uwweek=one~{0} uke|other~{0} uker
        usweek={0} u
        unweek={0} u
        uwday={0} døgn
        usday={0} d
        unday={0} d
        uwhour=one~{0} time|other~{0} timer
        ushour={0} t
        unhour={0} t
        uwminute=one~{0} minutt|other~{0} minutter
        usminute={0} min
        unminute={0} min
        uwsecond=one~{0} sekund|other~{0} sekunder
        ussecond={0} sek
        unsecond={0} s
        uwmillisecond=one~{0} millisekund|other~{0} millisekunder
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} mikrosekund|other~{0} mikrosekunder
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanosekund|other~{0} nanosekunder
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} byte
        usbyte={0} B
        unbyte={0}B
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte={0} petabyte
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        las={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        lan={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        low={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        los={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        lon={0} eller {1}|{0}, {1}|{0}, {1}|{0} eller {1}
        luw={0} og {1}|{0}, {1}|{0}, {1}|{0} og {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        cUSD=USD|$|amerikanske dollar|one~amerikansk dollar;other~amerikanske dollar
        cEUR=€|€|euro|
        cGBP=£|£|britiske pund|one~britisk pund;other~britiske pund
        cJPY=JPY|¥|japanske yen|one~japansk yen;other~japanske yen
        cBRL=BRL|R$|brasilianske real|one~brasiliansk real;other~brasilianske real
        cCNY=CNY|¥|kinesiske yuan|one~kinesisk yuan;other~kinesiske yuan
        cINR=INR|₹|indiske rupier|one~indisk rupi;other~indiske rupier
        cCAD=CAD|$|kanadiske dollar|one~kanadisk dollar;other~kanadiske dollar
        cAUD=AUD|$|australske dollar|one~australsk dollar;other~australske dollar
        cMXN=MXN|$|meksikanske pesos|one~meksikansk peso;other~meksikanske pesos
        cKRW=KRW|₩|sørkoreanske won|one~sørkoreansk won;other~sørkoreanske won
        cCHF=CHF||sveitsiske franc|one~sveitsisk franc;other~sveitsiske franc
        cSEK=SEK|kr|svenske kroner|one~svensk krone;other~svenske kroner
        cNOK=kr|kr|norske kroner|one~norsk krone;other~norske kroner
        cDKK=DKK|kr|danske kroner|one~dansk krone;other~danske kroner
        cPLN=PLN|zł|polske zloty|one~polsk zloty;other~polske zloty
        cCZK=CZK|Kč|tsjekkiske koruna|one~tsjekkisk koruna;other~tsjekkiske koruna
        cHUF=HUF|Ft|ungarske forinter|one~ungarsk forint;other~ungarske forinter
        cTRY=TRY|₺|tyrkiske lire|one~tyrkisk lire;other~tyrkiske lire
        cRUB=RUB|₽|russiske rubler|one~russisk rubel;other~russiske rubler
        cUAH=UAH|₴|ukrainske hryvnia|one~ukrainsk hryvnia;other~ukrainske hryvnia
        cILS=ILS|₪|nye israelske shekler|one~ny israelsk shekel;other~nye israelske shekler
        cZAR=ZAR|R|sørafrikanske rand|one~sørafrikansk rand;other~sørafrikanske rand
        cARS=ARS|$|argentinske pesos|one~argentinsk peso;other~argentinske pesos
        cCLP=CLP|$|chilenske pesos|one~chilensk peso;other~chilenske pesos
        cCOP=COP|$|colombianske pesos|one~colombiansk peso;other~colombianske pesos
        cPEN=PEN||peruanske sol|one~peruansk sol;other~peruanske sol
        cNZD=NZD|$|newzealandske dollar|one~newzealandsk dollar;other~newzealandske dollar
        cHKD=HKD|$|Hongkong-dollar|
        cSGD=SGD|$|singaporske dollar|one~singaporsk dollar;other~singaporske dollar
        cTWD=TWD|NT$|nye taiwanske dollar|one~ny taiwansk dollar;other~nye taiwanske dollar
        cTHB=THB|฿|thailandske baht|one~thailandsk baht;other~thailandske baht
        cIDR=IDR|Rp|indonesiske rupier|one~indonesisk rupi;other~indonesiske rupier
        cMYR=MYR|RM|malaysiske ringgit|one~malaysisk ringgit;other~malaysiske ringgit
        cPHP=PHP|₱|filippinske pesos|one~filippinsk peso;other~filippinske pesos
        cVND=VND|₫|vietnamesiske dong|one~vietnamesisk dong;other~vietnamesiske dong
        cSAR=SAR||saudiarabiske riyaler|one~saudiarabisk riyal;other~saudiarabiske riyaler
        cAED=AED||emiratarabiske dirham|one~emiratarabisk dirham;other~emiratarabiske dirham
        cEGP=EGP|E£|egyptiske pund|one~egyptisk pund;other~egyptiske pund
        cNGN=NGN|₦|nigerianske naira|one~nigeriansk naira;other~nigerianske naira
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|tidssone for {0}|normaltid – {0}|sommertid – {0}
        zAmerica_Eastern=tidssone for den nordamerikanske østkysten|normaltid for den nordamerikanske østkysten|sommertid for den nordamerikanske østkysten|ET|EST|EDT
        zAmerica_Central=tidssone for det sentrale Nord-Amerika|normaltid for det sentrale Nord-Amerika|sommertid for det sentrale Nord-Amerika|CT|CST|CDT
        zAmerica_Mountain=tidssone for Rocky Mountains (USA)|normaltid for Rocky Mountains (USA)|sommertid for Rocky Mountains (USA)|MT|MST|MDT
        zAmerica_Pacific=tidssone for den nordamerikanske Stillehavskysten|normaltid for den nordamerikanske Stillehavskysten|sommertid for den nordamerikanske Stillehavskysten|PT|PST|PDT
        zAlaska=alaskisk tid|alaskisk normaltid|alaskisk sommertid|AKT|AKST|AKDT
        zHawaii_Aleutian=tidssone for Hawaii og Aleutene|normaltid for Hawaii og Aleutene|sommertid for Hawaii og Aleutene|HAT|HAST|HADT
        zAtlantic=tidssone for den nordamerikanske atlanterhavskysten|normaltid for den nordamerikanske atlanterhavskysten|sommertid for den nordamerikanske atlanterhavskysten|AT|AST|ADT
        zBrasilia=tidssone for Brasilia|normaltid for Brasilia|sommertid for Brasilia|||
        zArgentina=argentinsk tid|argentinsk normaltid|argentinsk sommertid|||
        zChile=chilensk tid|chilensk normaltid|chilensk sommertid|||
        zColombia=colombiansk tid|colombiansk normaltid|colombiansk sommertid|||
        zGMT=|Greenwich middeltid|||GMT|
        zEurope_Western=vesteuropeisk tid|vesteuropeisk normaltid|vesteuropeisk sommertid|WET|WET|WEST
        zEurope_Central=sentraleuropeisk tid|sentraleuropeisk normaltid|sentraleuropeisk sommertid|CET|CET|CEST
        zEurope_Eastern=østeuropeisk tid|østeuropeisk normaltid|østeuropeisk sommertid|EET|EET|EEST
        zMoscow=tidssone for Moskva|normaltid for Moskva|sommertid for Moskva|||
        zIsrael=israelsk tid|israelsk normaltid|israelsk sommertid|||
        zGulf=|tidssone for Persiabukta||||
        zIndia=|indisk tid||||
        zPakistan=pakistansk tid|pakistansk normaltid|pakistansk sommertid|||
        zIndochina=|indokinesisk tid||||
        zChina=kinesisk tid|kinesisk normaltid|kinesisk sommertid|||
        zHong_Kong=tidssone for Hongkong|normaltid for Hongkong|sommertid for Hongkong|||
        zSingapore=|singaporsk tid||||
        zJapan=japansk tid|japansk normaltid|japansk sommertid|||
        zKorea=koreansk tid|koreansk normaltid|koreansk sommertid|||
        zAustralia_Western=vestaustralsk tid|vestaustralsk normaltid|vestaustralsk sommertid|||
        zAustralia_Central=sentralaustralsk tid|sentralaustralsk normaltid|sentralaustralsk sommertid|||
        zAustralia_Eastern=østaustralsk tid|østaustralsk normaltid|østaustralsk sommertid|||
        zLord_Howe=tidssone for Lord Howe-øya|normaltid for Lord Howe-øya|sommertid for Lord Howe-øya|||
        zNew_Zealand=newzealandsk tid|newzealandsk normaltid|newzealandsk sommertid|||
        zAfrica_Southern=|sørafrikansk tid||||
        zAfrica_Western=vestafrikansk tid|vestafrikansk normaltid|vestafrikansk sommertid|||
        zAfrica_Eastern=|østafrikansk tid||||
        zOwn=koordinert universaltid|britisk sommertid|irsk sommertid|
        Nl=aa~afar|af~afrikaans|am~amharisk|ar~arabisk|as~assamesisk|az~aserbajdsjansk|be~belarusisk|bg~bulgarsk|bn~bengali|bo~tibetansk|bs~bosnisk|ca~katalansk|cs~tsjekkisk|cy~walisisk|da~dansk|de~tysk|el~gresk|en~engelsk|eo~esperanto|es~spansk|et~estisk|eu~baskisk|fa~persisk|fi~finsk|fil~filipino|fr~fransk|ga~irsk|gl~galisisk|gu~gujarati|he~hebraisk|hi~hindi|hr~kroatisk|hu~ungarsk|hy~armensk|id~indonesisk|is~islandsk|it~italiensk|ja~japansk|jv~javanesisk|ka~georgisk|kk~kasakhisk|km~khmer|kn~kannada|ko~koreansk|ku~kurdisk|ky~kirgisisk|la~latin|lb~luxemburgsk|lo~laotisk|lt~litauisk|lv~latvisk|mg~gassisk|mi~maori|mk~makedonsk|ml~malayalam|mn~mongolsk|mr~marathi|ms~malayisk|mt~maltesisk|my~burmesisk|nb~norsk bokmål|ne~nepali|nl~nederlandsk|nn~norsk nynorsk|no~norsk|or~odia|pa~panjabi|pl~polsk|ps~pashto|pt~portugisisk|qu~quechua|ro~rumensk|ru~russisk|rw~kinyarwanda|sa~sanskrit|sd~sindhi|si~singalesisk|sk~slovakisk|sl~slovensk|so~somali|sq~albansk|sr~serbisk|su~sundanesisk|sv~svensk|sw~swahili|ta~tamil|te~telugu|tg~tadsjikisk|th~thai|tk~turkmensk|tl~tagalog|tr~tyrkisk|tt~tatarisk|ug~uigurisk|uk~ukrainsk|ur~urdu|uz~usbekisk|vi~vietnamesisk|wo~wolof|xh~xhosa|yi~jiddisk|yo~joruba|yue~kantonesisk|zh~kinesisk|zh_Hans~forenklet kinesisk|zh_Hant~tradisjonell kinesisk|zu~zulu
        cXXX=¤|¤|ukjent valuta
        Nv=dataspråk
        Ns=Latn~latinsk|Cyrl~kyrillisk|Arab~arabisk|Hans~forenklet han|Hant~tradisjonell han|Jpan~japansk|Kore~koreansk|Grek~gresk|Hebr~hebraisk|Deva~devanagari|Thai~thai
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|‘|’
        """#
    private static let fi = #"""
        n=,| |%|+|−|E|∞|epäluku|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 t'.'|00 t'.'|000 t'.'|0 milj'.'|00 milj'.'|000 milj'.'|0 mrd'.'|00 mrd'.'|000 mrd'.'|0 bilj'.'|00 bilj'.'|000 bilj'.'
        kl=one~0 tuhat;other~0 tuhatta|00 tuhatta|000 tuhatta|one~0 miljoona;other~0 miljoonaa|00 miljoonaa|000 miljoonaa|one~0 miljardi;other~0 miljardia|00 miljardia|000 miljardia|one~0 biljoona;other~0 biljoonaa|00 biljoonaa|000 biljoonaa
        Mw=tammikuuta|helmikuuta|maaliskuuta|huhtikuuta|toukokuuta|kesäkuuta|heinäkuuta|elokuuta|syyskuuta|lokakuuta|marraskuuta|joulukuuta
        Lw=tammikuu|helmikuu|maaliskuu|huhtikuu|toukokuu|kesäkuu|heinäkuu|elokuu|syyskuu|lokakuu|marraskuu|joulukuu
        Ma=tammi|helmi|maalis|huhti|touko|kesä|heinä|elo|syys|loka|marras|joulu
        Mn=T|H|M|H|T|K|H|E|S|L|M|J
        Ew=sunnuntaina|maanantaina|tiistaina|keskiviikkona|torstaina|perjantaina|lauantaina
        cw=sunnuntai|maanantai|tiistai|keskiviikko|torstai|perjantai|lauantai
        Ea=su|ma|ti|ke|to|pe|la
        En=S|M|T|K|T|P|L
        Es=su|ma|ti|ke|to|pe|la
        Qw=1. neljännes|2. neljännes|3. neljännes|4. neljännes
        Qa=1. nelj.|2. nelj.|3. nelj.|4. nelj.
        Qn=1|2|3|4
        Gw=ennen Kristuksen syntymää|jälkeen Kristuksen syntymän
        Ga=eKr.|jKr.
        Gn=eKr|jKr
        Bw=afternoon1~iltapäivällä|evening1~illalla|morning1~aamulla|morning2~aamupäivällä|night1~yöllä|noon~keskipäivällä
        Ba=afternoon1~iltap.|evening1~illalla|morning1~aamulla|morning2~aamup.|night1~yöllä|noon~keskip.
        Bn=afternoon1~ip.|evening1~illalla|morning1~aamulla|morning2~ap.|night1~yöllä|noon~kp.
        aw=ap.|ip.
        an=ap.|ip.
        D=H.mm.ss zzzz|H.mm.ss z|H.mm.ss|H.mm|cccc d. MMMM y|d. MMMM y|d.M.y|d.M.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        Dt={1} 'klo' {0}|{1} 'klo' {0}|{1} 'klo' {0}|{1} 'klo' {0}
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~ccc|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E H.mm|EHms~E H.mm.ss|Ed~ccc d.|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~LLL y G|GyMMMEd~E d.M.y G|GyMMMMEd~E d. MMMM y G|GyMMMMd~d. MMMM y G|GyMMMd~d.M.y G|GyMd~M.d.y G|H~H|Hm~H.mm|Hms~H.mm.ss|Hmsv~H.mm.ss v|Hmv~H.mm v|M~L|MEd~ccc d.M.|MMM~LLL|MMMEEEEd~cccc d.M.|MMMEd~E d.M.|MMMMEEEEd~cccc d. MMMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d.M.|Md~d.M.|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss a v|hmv~h.mm a v|ms~m.ss|y~y|yM~L.y|yMEd~E d.M.y|yMM~M.y|yMMM~LLL y|yMMMEd~E d.M.y|yMMMM~LLLL y|yMMMMEd~E d. MMMM y|yMMMMccccd~cccc d. MMMM y|yMMMMd~d. MMMM y|yMMMd~d.M.y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|aikakausi|vuosi|neljännesvuosi|kuukausi|viikko|viikonpäivä|päivä|tunti|minuutti|sekunti|aikavyöhyke
        rwyear=-1~viime vuonna|0~tänä vuonna|1~ensi vuonna|+one~{0} vuoden päästä|+other~{0} vuoden päästä|-one~{0} vuosi sitten|-other~{0} vuotta sitten
        rsyear=-1~viime v|0~tänä v|1~ensi v|+one~{0} v päästä|+other~{0} v päästä|-one~{0} v sitten|-other~{0} v sitten
        rnyear=-1~viime v|0~tänä v|1~ensi v|+one~{0} v päästä|+other~{0} v päästä|-one~{0} v sitten|-other~{0} v sitten
        rwmonth=-1~viime kuussa|0~tässä kuussa|1~ensi kuussa|+one~{0} kuukauden päästä|+other~{0} kuukauden päästä|-one~{0} kuukausi sitten|-other~{0} kuukautta sitten
        rsmonth=-1~viime kk|0~tässä kk|1~ensi kk|+one~{0} kk päästä|+other~{0} kk päästä|-one~{0} kk sitten|-other~{0} kk sitten
        rnmonth=-1~viime kk|0~tässä kk|1~ensi kk|+one~{0} kk päästä|+other~{0} kk päästä|-one~{0} kk sitten|-other~{0} kk sitten
        rwweek=-1~viime viikolla|0~tällä viikolla|1~ensi viikolla|+one~{0} viikon päästä|+other~{0} viikon päästä|-one~{0} viikko sitten|-other~{0} viikkoa sitten
        rsweek=-1~viime vk|0~tällä vk|1~ensi vk|+one~{0} vk päästä|+other~{0} vk päästä|-one~{0} vk sitten|-other~{0} vk sitten
        rnweek=-1~viime vk|0~tällä vk|1~ensi vk|+one~{0} vk päästä|+other~{0} vk päästä|-one~{0} vk sitten|-other~{0} vk sitten
        rwday=-1~eilen|-2~toissa päivänä|0~tänään|1~huomenna|2~ylihuomenna|+one~{0} päivän päästä|+other~{0} päivän päästä|-one~{0} päivä sitten|-other~{0} päivää sitten
        rsday=-1~eilen|-2~toissap.|0~tänään|1~huom.|2~ylihuom.|+one~{0} pv päästä|+other~{0} pv päästä|-one~{0} pv sitten|-other~{0} pv sitten
        rnday=-1~eilen|-2~toissap.|0~tänään|1~huom.|2~ylihuom.|+one~{0} pv päästä|+other~{0} pv päästä|-one~{0} pv sitten|-other~{0} pv sitten
        rwhour=0~tämän tunnin aikana|+one~{0} tunnin päästä|+other~{0} tunnin päästä|-one~{0} tunti sitten|-other~{0} tuntia sitten
        rshour=0~tunnin sisällä|+one~{0} h päästä|+other~{0} h päästä|-one~{0} h sitten|-other~{0} h sitten
        rnhour=0~tunnin sisällä|+one~{0} h päästä|+other~{0} h päästä|-one~{0} h sitten|-other~{0} h sitten
        rwminute=0~tämän minuutin aikana|+one~{0} minuutin päästä|+other~{0} minuutin päästä|-one~{0} minuutti sitten|-other~{0} minuuttia sitten
        rsminute=0~minuutin sisällä|+one~{0} min päästä|+other~{0} min päästä|-one~{0} min sitten|-other~{0} min sitten
        rnminute=0~minuutin sisällä|+one~{0} min päästä|+other~{0} min päästä|-one~{0} min sitten|-other~{0} min sitten
        rwsecond=0~nyt|+one~{0} sekunnin päästä|+other~{0} sekunnin päästä|-one~{0} sekunti sitten|-other~{0} sekuntia sitten
        rssecond=0~nyt|+one~{0} s päästä|+other~{0} s päästä|-one~{0} s sitten|-other~{0} s sitten
        rnsecond=0~nyt|+one~{0} s päästä|+other~{0} s päästä|-one~{0} s sitten|-other~{0} s sitten
        rwquarter=-1~viime neljännesvuonna|0~tänä neljännesvuonna|1~ensi neljännesvuonna|+one~{0} neljännesvuoden päästä|+other~{0} neljännesvuoden päästä|-one~{0} neljännesvuosi sitten|-other~{0} neljännesvuotta sitten
        rsquarter=-1~viime neljänneksenä|0~tänä neljänneksenä|1~ensi neljänneksenä|+one~{0} neljänneksen päästä|+other~{0} neljänneksen päästä|-one~{0} neljännes sitten|-other~{0} neljännestä sitten
        rnquarter=-1~viime nelj.|0~tänä nelj.|1~ensi nelj.|+one~{0} nelj. päästä|+other~{0} nelj. päästä|-one~{0} nelj. sitten|-other~{0} nelj. sitten
        uwyear=one~{0} vuosi|other~{0} vuotta
        usyear={0} v
        unyear={0} v
        uwmonth=one~{0} kuukausi|other~{0} kuukautta
        usmonth={0} kk
        unmonth={0} kk
        uwweek=one~{0} viikko|other~{0} viikkoa
        usweek={0} vk
        unweek={0} vk
        uwday=one~{0} päivä|other~{0} päivää
        usday={0} pv
        unday={0} pv
        uwhour=one~{0} tunti|other~{0} tuntia
        ushour={0} h
        unhour={0} h
        uwminute=one~{0} minuutti|other~{0} minuuttia
        usminute={0} min
        unminute={0} min
        uwsecond=one~{0} sekunti|other~{0} sekuntia
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=one~{0} millisekunti|other~{0} millisekuntia
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} mikrosekunti|other~{0} mikrosekuntia
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanosekunti|other~{0} nanosekuntia
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=one~{0} tavu|other~{0} tavua
        usbyte={0} t
        unbyte={0} t
        uwkilobyte=one~{0} kilotavu|other~{0} kilotavua
        uskilobyte={0} kt
        unkilobyte={0} kt
        uwmegabyte=one~{0} megatavu|other~{0} megatavua
        usmegabyte={0} Mt
        unmegabyte={0} Mt
        uwgigabyte=one~{0} gigatavu|other~{0} gigatavua
        usgigabyte={0} Gt
        ungigabyte={0} Gt
        uwterabyte=one~{0} teratavu|other~{0} teratavua
        usterabyte={0} Tt
        unterabyte={0} Tt
        uwpetabyte=one~{0} petatavu|other~{0} petatavua
        uspetabyte={0} Pt
        unpetabyte={0} Pt
        law={0} ja {1}|{0}, {1}|{0}, {1}|{0} ja {1}
        las={0} ja {1}|{0}, {1}|{0}, {1}|{0} ja {1}
        lan={0} ja {1}|{0}, {1}|{0}, {1}|{0} ja {1}
        low={0} tai {1}|{0}, {1}|{0}, {1}|{0} tai {1}
        los={0} tai {1}|{0}, {1}|{0}, {1}|{0} tai {1}
        lon={0} tai {1}|{0}, {1}|{0}, {1}|{0} tai {1}
        luw={0} ja {1}|{0} {1}|{0} {1}|{0} ja {1}
        lus={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|Yhdysvaltain dollari|one~Yhdysvaltain dollari;other~Yhdysvaltain dollaria
        cEUR=€|€|euro|one~euro;other~euroa
        cGBP=£|£|Englannin punta|one~Englannin punta;other~Englannin puntaa
        cJPY=¥|¥|Japanin jeni|one~Japanin jeni;other~Japanin jeniä
        cBRL=BRL|BRL|Brasilian real|one~Brasilian real;other~Brasilian realia
        cCNY=CNY|CNY|Kiinan juan|one~Kiinan juan;other~Kiinan juania
        cINR=INR|INR|Intian rupia|one~Intian rupia;other~Intian rupiaa
        cCAD=CAD|CAD|Kanadan dollari|one~Kanadan dollari;other~Kanadan dollaria
        cAUD=AUD|AUD|Australian dollari|one~Australian dollari;other~Australian dollaria
        cMXN=MXN|MXN|Meksikon peso|one~Meksikon peso;other~Meksikon pesoa
        cKRW=KRW|KRW|Etelä-Korean won|one~Etelä-Korean won;other~Etelä-Korean wonia
        cCHF=CHF||Sveitsin frangi|one~Sveitsin frangi;other~Sveitsin frangia
        cSEK=SEK|SEK|Ruotsin kruunu|one~Ruotsin kruunu;other~Ruotsin kruunua
        cNOK=NOK|NOK|Norjan kruunu|one~Norjan kruunu;other~Norjan kruunua
        cDKK=DKK|DKK|Tanskan kruunu|one~Tanskan kruunu;other~Tanskan kruunua
        cPLN=PLN|PLN|Puolan złoty|one~Puolan złoty;other~Puolan złotya
        cCZK=CZK|CZK|Tšekin koruna|one~Tšekin koruna;other~Tšekin korunaa
        cHUF=HUF|HUF|Unkarin forintti|one~Unkarin forintti;other~Unkarin forinttia
        cTRY=TRY|TRY|Turkin liira|one~Turkin liira;other~Turkin liiraa
        cRUB=RUB|₽|Venäjän rupla|one~Venäjän rupla;other~Venäjän ruplaa
        cUAH=UAH|UAH|Ukrainan hryvnia|one~Ukrainan hryvnia;other~Ukrainan hryvniaa
        cILS=ILS|ILS|Israelin uusi sekeli|one~Israelin uusi sekeli;other~Israelin uutta sekeliä
        cZAR=ZAR|ZAR|Etelä-Afrikan randi|one~Etelä-Afrikan randi;other~Etelä-Afrikan randia
        cARS=ARS|ARS|Argentiinan peso|one~Argentiinan peso;other~Argentiinan pesoa
        cCLP=CLP|CLP|Chilen peso|one~Chilen peso;other~Chilen pesoa
        cCOP=COP|COP|Kolumbian peso|one~Kolumbian peso;other~Kolumbian pesoa
        cPEN=PEN||Perun sol|one~Perun sol;other~Perun solia
        cNZD=NZD|NZD|Uuden-Seelannin dollari|one~Uuden-Seelannin dollari;other~Uuden-Seelannin dollaria
        cHKD=HKD|HKD|Hongkongin dollari|one~Hongkongin dollari;other~Hongkongin dollaria
        cSGD=SGD|SGD|Singaporen dollari|one~Singaporen dollari;other~Singaporen dollaria
        cTWD=TWD|TWD|Taiwanin uusi dollari|one~Taiwanin uusi dollari;other~Taiwanin uutta dollaria
        cTHB=THB|THB|Thaimaan baht|one~Thaimaan baht;other~Thaimaan bahtia
        cIDR=IDR|IDR|Indonesian rupia|one~Indonesian rupia;other~Indonesian rupiaa
        cMYR=MYR|MYR|Malesian ringgit|one~Malesian ringgit;other~Malesian ringgitiä
        cPHP=PHP|PHP|Filippiinien peso|one~Filippiinien peso;other~Filippiinien pesoa
        cVND=VND|VND|Vietnamin dong|one~Vietnamin dong;other~Vietnamin dongia
        cSAR=SAR||Saudi-Arabian rial|one~Saudi-Arabian rial;other~Saudi-Arabian rialia
        cAED=AED||Arabiemiirikuntien dirhami|one~Arabiemiirikuntien dirhami;other~Arabiemiirikuntien dirhamia
        cEGP=EGP|EGP|Egyptin punta|one~Egyptin punta;other~Egyptin puntaa
        cNGN=NGN|NGN|Nigerian naira|one~Nigerian naira;other~Nigerian nairaa
        cp={0} {1}
        z=UTC{0}|UTC|+H.mm;-H.mm|aikavyöhyke: {0}|{0} (normaaliaika)|{0} (kesäaika)
        zAmerica_Eastern=Yhdysvaltain itäinen aika|Yhdysvaltain itäinen normaaliaika|Yhdysvaltain itäinen kesäaika|||
        zAmerica_Central=Yhdysvaltain keskinen aika|Yhdysvaltain keskinen normaaliaika|Yhdysvaltain keskinen kesäaika|||
        zAmerica_Mountain=Kalliovuorten aika|Kalliovuorten normaaliaika|Kalliovuorten kesäaika|||
        zAmerica_Pacific=Yhdysvaltain Tyynenmeren aika|Yhdysvaltain Tyynenmeren normaaliaika|Yhdysvaltain Tyynenmeren kesäaika|||
        zAlaska=Alaskan aika|Alaskan normaaliaika|Alaskan kesäaika|||
        zHawaii_Aleutian=Havaijin-Aleuttien aika|Havaijin-Aleuttien normaaliaika|Havaijin-Aleuttien kesäaika|||
        zAtlantic=Kanadan Atlantin aika|Kanadan Atlantin normaaliaika|Kanadan Atlantin kesäaika|||
        zBrasilia=Brasilian aika|Brasilian normaaliaika|Brasilian kesäaika|||
        zArgentina=Argentiinan aika|Argentiinan normaaliaika|Argentiinan kesäaika|||
        zChile=Chilen aika|Chilen normaaliaika|Chilen kesäaika|||
        zColombia=Kolumbian aika|Kolumbian normaaliaika|Kolumbian kesäaika|||
        zGMT=|Greenwichin normaaliaika||||
        zEurope_Western=Länsi-Euroopan aika|Länsi-Euroopan normaaliaika|Länsi-Euroopan kesäaika|||
        zEurope_Central=Keski-Euroopan aika|Keski-Euroopan normaaliaika|Keski-Euroopan kesäaika|||
        zEurope_Eastern=Itä-Euroopan aika|Itä-Euroopan normaaliaika|Itä-Euroopan kesäaika|||
        zMoscow=Moskovan aika|Moskovan normaaliaika|Moskovan kesäaika|||
        zIsrael=Israelin aika|Israelin normaaliaika|Israelin kesäaika|||
        zGulf=|Arabiemiirikuntien normaaliaika||||
        zIndia=|Intian aika||||
        zPakistan=Pakistanin aika|Pakistanin normaaliaika|Pakistanin kesäaika|||
        zIndochina=|Indokiinan aika||||
        zChina=Kiinan aika|Kiinan normaaliaika|Kiinan kesäaika|||
        zHong_Kong=Hongkongin aika|Hongkongin normaaliaika|Hongkongin kesäaika|||
        zSingapore=|Singaporen aika||||
        zJapan=Japanin aika|Japanin normaaliaika|Japanin kesäaika|||
        zKorea=Korean aika|Korean normaaliaika|Korean kesäaika|||
        zAustralia_Western=Länsi-Australian aika|Länsi-Australian normaaliaika|Länsi-Australian kesäaika|||
        zAustralia_Central=Keski-Australian aika|Keski-Australian normaaliaika|Keski-Australian kesäaika|||
        zAustralia_Eastern=Itä-Australian aika|Itä-Australian normaaliaika|Itä-Australian kesäaika|||
        zLord_Howe=Lord Howen aika|Lord Howen normaaliaika|Lord Howen kesäaika|||
        zNew_Zealand=Uuden-Seelannin aika|Uuden-Seelannin normaaliaika|Uuden-Seelannin kesäaika|||
        zAfrica_Southern=|Etelä-Afrikan aika||||
        zAfrica_Western=Länsi-Afrikan aika|Länsi-Afrikan normaaliaika|Länsi-Afrikan kesäaika|||
        zAfrica_Eastern=|Itä-Afrikan aika||||
        zOwn=UTC-yleisaika|Britannian kesäaika|Irlannin kesäaika|
        Nl=aa~afar|af~afrikaans|am~amhara|ar~arabia|as~assami|az~azeri|be~valkovenäjä|bg~bulgaria|bn~bengali|bo~tiibet|bs~bosnia|ca~katalaani|cs~tšekki|cy~kymri|da~tanska|de~saksa|el~kreikka|en~englanti|eo~esperanto|es~espanja|et~viro|eu~baski|fa~persia|fi~suomi|fil~filipino|fr~ranska|ga~iiri|gl~galicia|gu~gudžarati|he~heprea|hi~hindi|hr~kroatia|hu~unkari|hy~armenia|id~indonesia|is~islanti|it~italia|ja~japani|jv~jaava|ka~georgia|kk~kazakki|km~khmer|kn~kannada|ko~korea|ku~kurdi|ky~kirgiisi|la~latina|lb~luxemburg|lo~lao|lt~liettua|lv~latvia|mg~malagassi|mi~maori|mk~makedonia|ml~malajalam|mn~mongoli|mr~marathi|ms~malaiji|mt~malta|my~burma|nb~norjan bokmål|ne~nepali|nl~hollanti|nn~norjan nynorsk|no~norja|or~orija|pa~pandžabi|pl~puola|ps~paštu|pt~portugali|qu~ketšua|ro~romania|ru~venäjä|rw~ruanda|sa~sanskrit|sd~sindhi|si~sinhala|sk~slovakki|sl~sloveeni|so~somali|sq~albania|sr~serbia|su~sunda|sv~ruotsi|sw~swahili|ta~tamili|te~telugu|tg~tadžikki|th~thai|tk~turkmeeni|tl~tagalog|tr~turkki|tt~tataari|ug~uiguuri|uk~ukraina|ur~urdu|uz~uzbekki|vi~vietnam|wo~wolof|xh~xhosa|yi~jiddiš|yo~joruba|yue~kantoninkiina|zh~kiina|zu~zulu
        cXXX=¤|¤|tuntematon rahayksikkö
        Nv=tietokonemäärittely POSIX
        Ns=Latn~latinalainen|Cyrl~kyrillinen|Arab~arabialainen|Hans~yksinkertaistettu han|Hant~perinteinen han|Jpan~japanilainen|Kore~korealainen|Grek~kreikkalainen|Hebr~heprealainen|Deva~devanagari|Thai~thailainen
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=”|”|’|’
        """#
    private static let pl = #"""
        n=,| |%|+|-|E|∞|NaN|2|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 tys'.'|00 tys'.'|000 tys'.'|0 mln|00 mln|000 mln|0 mld|00 mld|000 mld|0 bln|00 bln|000 bln
        kl=few~0 tysiące;many~0 tysięcy;one~0 tysiąc;other~0 tysiąca|few~00 tysiące;many~00 tysięcy;one~00 tysiąc;other~00 tysiąca|few~000 tysiące;many~000 tysięcy;one~000 tysiąc;other~000 tysiąca|few~0 miliony;many~0 milionów;one~0 milion;other~0 miliona|few~00 miliony;many~00 milionów;one~00 milion;other~00 miliona|few~000 miliony;many~000 milionów;one~000 milion;other~000 miliona|few~0 miliardy;many~0 miliardów;one~0 miliard;other~0 miliarda|few~00 miliardy;many~00 miliardów;one~00 miliard;other~00 miliarda|few~000 miliardy;many~000 miliardów;one~000 miliard;other~000 miliarda|few~0 biliony;many~0 bilionów;one~0 bilion;other~0 biliona|few~00 biliony;many~00 bilionów;one~00 bilion;other~00 biliona|few~000 biliony;many~000 bilionów;one~000 bilion;other~000 biliona
        Mw=stycznia|lutego|marca|kwietnia|maja|czerwca|lipca|sierpnia|września|października|listopada|grudnia
        Lw=styczeń|luty|marzec|kwiecień|maj|czerwiec|lipiec|sierpień|wrzesień|październik|listopad|grudzień
        Ma=sty|lut|mar|kwi|maj|cze|lip|sie|wrz|paź|lis|gru
        Mn=s|l|m|k|m|c|l|s|w|p|l|g
        Ew=niedziela|poniedziałek|wtorek|środa|czwartek|piątek|sobota
        Ea=niedz.|pon.|wt.|śr.|czw.|pt.|sob.
        En=n|p|w|ś|c|p|s
        cn=N|P|W|Ś|C|P|S
        Es=nie|pon|wto|śro|czw|pią|sob
        Qw=I kwartał|II kwartał|III kwartał|IV kwartał
        Qa=I kw.|II kw.|III kw.|IV kw.
        Qn=1|2|3|4
        Gw=przed naszą erą|naszej ery
        Ga=p.n.e.|n.e.
        Gn=p.n.e.|n.e.
        Ba=afternoon1~po południu|evening1~wieczorem|morning1~rano|morning2~przed południem|night1~w nocy|noon~w południe
        Bn=afternoon1~po poł.|evening1~wiecz.|morning1~rano|morning2~przed poł.|night1~w nocy|noon~w poł.
        cap=1
        aw=AM|PM
        an=a|p
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|d.MM.y|{1}, {0}|{1} {0}|{1} {0}|{1}, {0}|{1}, {0}
        Dt={1} 'o' {0}|{1} 'o' {0}|{1} 'o' {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E, d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~LLLL y G|GyMMMMEd~E, d MMMM y G|GyMMMMd~d MMMM y G|GyMMMd~d MMM y G|GyMd~d.MM.y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d.MM|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|Md~d.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, d.MM.y|yMMM~LLL y|yMMMEd~E, d MMM y|yMMMM~LLLL y|yMMMMEd~E, d MMMM y|yMMMMd~d MMMM y|yMMMd~d MMM y|yMd~d.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|rok|kwartał|miesiąc|tydzień|dzień tygodnia|dzień|godzina|minuta|sekunda|strefa czasowa
        rwyear=-1~w zeszłym roku|0~w tym roku|1~w przyszłym roku|+few~za {0} lata|+many~za {0} lat|+one~za {0} rok|+other~za {0} roku|-few~{0} lata temu|-many~{0} lat temu|-one~{0} rok temu|-other~{0} roku temu
        rsyear=-1~w zeszłym roku|0~w tym roku|1~w przyszłym roku|+few~za {0} lata|+many~za {0} lat|+one~za {0} rok|+other~za {0} roku|-few~{0} lata temu|-many~{0} lat temu|-one~{0} rok temu|-other~{0} roku temu
        rnyear=-1~w zeszłym roku|0~w tym roku|1~w przyszłym roku|+few~za {0} lata|+many~za {0} lat|+one~za {0} rok|+other~za {0} roku|-few~{0} lata temu|-many~{0} lat temu|-one~{0} rok temu|-other~{0} roku temu
        rwmonth=-1~w zeszłym miesiącu|0~w tym miesiącu|1~w przyszłym miesiącu|+few~za {0} miesiące|+many~za {0} miesięcy|+one~za {0} miesiąc|+other~za {0} miesiąca|-few~{0} miesiące temu|-many~{0} miesięcy temu|-one~{0} miesiąc temu|-other~{0} miesiąca temu
        rsmonth=-1~w zeszłym mies.|0~w tym mies.|1~w przyszłym mies.|+few~za {0} mies.|+many~za {0} mies.|+one~za {0} mies.|+other~za {0} mies.|-few~{0} mies. temu|-many~{0} mies. temu|-one~{0} mies. temu|-other~{0} mies. temu
        rnmonth=-1~w zeszłym mies.|0~w tym mies.|1~w przyszłym mies.|+few~za {0} mies.|+many~za {0} mies.|+one~za {0} mies.|+other~za {0} mies.|-few~{0} mies. temu|-many~{0} mies. temu|-one~{0} mies. temu|-other~{0} mies. temu
        rwweek=-1~w zeszłym tygodniu|0~w tym tygodniu|1~w przyszłym tygodniu|+few~za {0} tygodnie|+many~za {0} tygodni|+one~za {0} tydzień|+other~za {0} tygodnia|-few~{0} tygodnie temu|-many~{0} tygodni temu|-one~{0} tydzień temu|-other~{0} tygodnia temu
        rsweek=-1~w zeszłym tyg.|0~w tym tyg.|1~w przyszłym tyg.|+few~za {0} tyg.|+many~za {0} tyg.|+one~za {0} tydz.|+other~za {0} tyg.|-few~{0} tyg. temu|-many~{0} tyg. temu|-one~{0} tydz. temu|-other~{0} tyg. temu
        rnweek=-1~w zeszłym tyg.|0~w tym tyg.|1~w przyszłym tyg.|+few~za {0} tyg.|+many~za {0} tyg.|+one~za {0} tydz.|+other~za {0} tyg.|-few~{0} tyg. temu|-many~{0} tyg. temu|-one~{0} tydz. temu|-other~{0} tyg. temu
        rwday=-1~wczoraj|-2~przedwczoraj|0~dzisiaj|1~jutro|2~pojutrze|+few~za {0} dni|+many~za {0} dni|+one~za {0} dzień|+other~za {0} dnia|-few~{0} dni temu|-many~{0} dni temu|-one~{0} dzień temu|-other~{0} dnia temu
        rsday=-1~wczoraj|-2~przedwczoraj|0~dzisiaj|1~jutro|2~pojutrze|+few~za {0} dni|+many~za {0} dni|+one~za {0} dzień|+other~za {0} dnia|-few~{0} dni temu|-many~{0} dni temu|-one~{0} dzień temu|-other~{0} dnia temu
        rnday=-1~wcz.|-2~przedwczoraj|0~dziś|1~jutro|2~pojutrze|+few~za {0} dni|+many~za {0} dni|+one~za {0} dzień|+other~za {0} dnia|-few~{0} dni temu|-many~{0} dni temu|-one~{0} dzień temu|-other~{0} dnia temu
        rwhour=0~ta godzina|+few~za {0} godziny|+many~za {0} godzin|+one~za {0} godzinę|+other~za {0} godziny|-few~{0} godziny temu|-many~{0} godzin temu|-one~{0} godzinę temu|-other~{0} godziny temu
        rshour=0~ta godzina|+few~za {0} godz.|+many~za {0} godz.|+one~za {0} godz.|+other~za {0} godz.|-few~{0} godz. temu|-many~{0} godz. temu|-one~{0} godz. temu|-other~{0} godz. temu
        rnhour=0~ta godzina|+few~za {0} g.|+many~za {0} g.|+one~za {0} g.|+other~za {0} g.|-few~{0} g. temu|-many~{0} g. temu|-one~{0} g. temu|-other~{0} g. temu
        rwminute=0~ta minuta|+few~za {0} minuty|+many~za {0} minut|+one~za {0} minutę|+other~za {0} minuty|-few~{0} minuty temu|-many~{0} minut temu|-one~{0} minutę temu|-other~{0} minuty temu
        rsminute=0~ta minuta|+few~za {0} min|+many~za {0} min|+one~za {0} min|+other~za {0} min|-few~{0} min temu|-many~{0} min temu|-one~{0} min temu|-other~{0} min temu
        rnminute=0~ta minuta|+few~za {0} min|+many~za {0} min|+one~za {0} min|+other~za {0} min|-few~{0} min temu|-many~{0} min temu|-one~{0} min temu|-other~{0} min temu
        rwsecond=0~teraz|+few~za {0} sekundy|+many~za {0} sekund|+one~za {0} sekundę|+other~za {0} sekundy|-few~{0} sekundy temu|-many~{0} sekund temu|-one~{0} sekundę temu|-other~{0} sekundy temu
        rssecond=0~teraz|+few~za {0} sek.|+many~za {0} sek.|+one~za {0} sek.|+other~za {0} sek.|-few~{0} sek. temu|-many~{0} sek. temu|-one~{0} sek. temu|-other~{0} sek. temu
        rnsecond=0~teraz|+few~za {0} s|+many~za {0} s|+one~za {0} s|+other~za {0} s|-few~{0} s temu|-many~{0} s temu|-one~{0} s temu|-other~{0} s temu
        rwquarter=-1~w zeszłym kwartale|0~w tym kwartale|1~w przyszłym kwartale|+few~za {0} kwartały|+many~za {0} kwartałów|+one~za {0} kwartał|+other~za {0} kwartału|-few~{0} kwartały temu|-many~{0} kwartałów temu|-one~{0} kwartał temu|-other~{0} kwartału temu
        rsquarter=-1~w zeszłym kwartale|0~w tym kwartale|1~w przyszłym kwartale|+few~za {0} kw.|+many~za {0} kw.|+one~za {0} kw.|+other~za {0} kw.|-few~{0} kw. temu|-many~{0} kw. temu|-one~{0} kw. temu|-other~{0} kw. temu
        rnquarter=-1~w zeszłym kwartale|0~w tym kwartale|1~w przyszłym kwartale|+few~za {0} kw.|+many~za {0} kw.|+one~za {0} kw.|+other~za {0} kw.|-few~{0} kw. temu|-many~{0} kw. temu|-one~{0} kw. temu|-other~{0} kw. temu
        uwyear=few~{0} lata|many~{0} lat|one~{0} rok|other~{0} roku
        usyear=few~{0} lata|many~{0} lat|one~{0} rok|other~{0} roku
        unyear=few~{0} l.|many~{0} l.|one~{0} r.|other~{0} r.
        uwmonth=few~{0} miesiące|many~{0} miesięcy|one~{0} miesiąc|other~{0} miesiąca
        usmonth={0} mies.
        unmonth=few~{0} m-ce|many~{0} m-cy|one~{0} m-c|other~{0} m-ca
        uwweek=few~{0} tygodnie|many~{0} tygodni|one~{0} tydzień|other~{0} tygodnia
        usweek=few~{0} tyg.|many~{0} tyg.|one~{0} tydz.|other~{0} tyg.
        unweek=few~{0} tyg.|many~{0} t.|one~{0} t.|other~{0} t.
        uwday=few~{0} dni|many~{0} dni|one~{0} dzień|other~{0} dnia
        usday=few~{0} dni|many~{0} dni|one~{0} dzień|other~{0} dnia
        unday=few~{0} dn.|many~{0} dn.|one~{0} d.|other~{0} dn.
        uwhour=few~{0} godziny|many~{0} godzin|one~{0} godzina|other~{0} godziny
        ushour={0} godz.
        unhour={0}h
        uwminute=few~{0} minuty|many~{0} minut|one~{0} minuta|other~{0} minuty
        usminute={0} min
        unminute={0}min
        uwsecond=few~{0} sekundy|many~{0} sekund|one~{0} sekunda|other~{0} sekundy
        ussecond={0} sek.
        unsecond={0}s
        uwmillisecond=few~{0} milisekundy|many~{0} milisekund|one~{0} milisekunda|other~{0} milisekundy
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=few~{0} mikrosekundy|many~{0} mikrosekund|one~{0} mikrosekunda|other~{0} mikrosekundy
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=few~{0} nanosekundy|many~{0} nanosekund|one~{0} nanosekunda|other~{0} nanosekundy
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=few~{0} bajty|many~{0} bajtów|one~{0} bajt|other~{0} bajta
        usbyte={0} B
        unbyte={0} B
        uwkilobyte=few~{0} kilobajty|many~{0} kilobajtów|one~{0} kilobajt|other~{0} kilobajta
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=few~{0} megabajty|many~{0} megabajtów|one~{0} megabajt|other~{0} megabajta
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=few~{0} gigabajty|many~{0} gigabajtów|one~{0} gigabajt|other~{0} gigabajta
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=few~{0} terabajty|many~{0} terabajtów|one~{0} terabajt|other~{0} terabajta
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=few~{0} petabajty|many~{0} petabajtów|one~{0} petabajt|other~{0} petabajta
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        las={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lan={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        low={0} lub {1}|{0}, {1}|{0}, {1}|{0} lub {1}
        los={0} lub {1}|{0}, {1}|{0}, {1}|{0} lub {1}
        lon={0} lub {1}|{0}, {1}|{0}, {1}|{0} lub {1}
        luw={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lus={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|dolar amerykański|few~dolary amerykańskie;many~dolarów amerykańskich;one~dolar amerykański;other~dolara amerykańskiego
        cEUR=€|€|euro|
        cGBP=GBP|£|funt szterling|few~funty szterlingi;many~funtów szterlingów;one~funt szterling;other~funta szterlinga
        cJPY=JPY|¥|jen japoński|few~jeny japońskie;many~jenów japońskich;one~jen japoński;other~jena japońskiego
        cBRL=R$|R$|real brazylijski|few~reale brazylijskie;many~reali brazylijskich;one~real brazylijski;other~reala brazylijskiego
        cCNY=CNY|¥|juan chiński|few~juany chińskie;many~juanów chińskich;one~juan chiński;other~juana chińskiego
        cINR=INR|₹|rupia indyjska|few~rupie indyjskie;many~rupii indyjskich;one~rupia indyjska;other~rupii indyjskiej
        cCAD=CAD|$|dolar kanadyjski|few~dolary kanadyjskie;many~dolarów kanadyjskich;one~dolar kanadyjski;other~dolara kanadyjskiego
        cAUD=AUD|$|dolar australijski|few~dolary australijskie;many~dolarów australijskich;one~dolar australijski;other~dolara australijskiego
        cMXN=MXN|$|peso meksykańskie|few~pesos meksykańskie;many~pesos meksykańskich;one~peso meksykańskie;other~peso meksykańskiego
        cKRW=KRW|₩|won południowokoreański|few~wony południowokoreańskie;many~wonów południowokoreańskich;one~won południowokoreański;other~wona południowokoreańskiego
        cCHF=CHF||frank szwajcarski|few~franki szwajcarskie;many~franków szwajcarskich;one~frank szwajcarski;other~franka szwajcarskiego
        cSEK=SEK|kr|korona szwedzka|few~korony szwedzkie;many~koron szwedzkich;one~korona szwedzka;other~korony szwedzkiej
        cNOK=NOK|kr|korona norweska|few~korony norweskie;many~koron norweskich;one~korona norweska;other~korony norweskiej
        cDKK=DKK|kr|korona duńska|few~korony duńskie;many~koron duńskich;one~korona duńska;other~korony duńskiej
        cPLN=zł|zł|złoty polski|few~złote polskie;many~złotych polskich;one~złoty polski;other~złotego polskiego
        cCZK=CZK|Kč|korona czeska|few~korony czeskie;many~koron czeskich;one~korona czeska;other~korony czeskiej
        cHUF=HUF|Ft|forint węgierski|few~forinty węgierskie;many~forintów węgierskich;one~forint węgierski;other~forinta węgierskiego
        cTRY=TRY|₺|lira turecka|few~liry tureckie;many~lir tureckich;one~lira turecka;other~liry tureckiej
        cRUB=RUB|₽|rubel rosyjski|few~ruble rosyjskie;many~rubli rosyjskich;one~rubel rosyjski;other~rubla rosyjskiego
        cUAH=UAH|₴|hrywna ukraińska|few~hrywny ukraińskie;many~hrywien ukraińskich;one~hrywna ukraińska;other~hrywny ukraińskiej
        cILS=ILS|₪|nowy szekel izraelski|few~nowe szekle izraelskie;many~nowych szekli izraelskich;one~nowy szekel izraelski;other~nowego szekla izraelskiego
        cZAR=ZAR|R|rand południowoafrykański|few~randy południowoafrykańskie;many~randów południowoafrykańskich;one~rand południowoafrykański;other~randa południowoafrykańskiego
        cARS=ARS|$|peso argentyńskie|few~pesos argentyńskie;many~pesos argentyńskich;one~peso argentyńskie;other~peso argentyńskiego
        cCLP=CLP|$|peso chilijskie|few~pesos chilijskie;many~pesos chilijskich;one~peso chilijskie;other~peso chilijskiego
        cCOP=COP|$|peso kolumbijskie|few~pesos kolumbijskie;many~pesos kolumbijskich;one~peso kolumbijskie;other~peso kolumbijskiego
        cPEN=PEN||sol peruwiański|few~sole peruwiańskie;many~soli peruwiańskich;one~sol peruwiański;other~sola peruwiańskiego
        cNZD=NZD|$|dolar nowozelandzki|few~dolary nowozelandzkie;many~dolarów nowozelandzkich;one~dolar nowozelandzki;other~dolara nowozelandzkiego
        cHKD=HKD|$|dolar hongkoński|few~dolary hongkońskie;many~dolarów hongkońskich;one~dolar hongkoński;other~dolara hongkońskiego
        cSGD=SGD|$|dolar singapurski|few~dolary singapurskie;many~dolarów singapurskich;one~dolar singapurski;other~dolara singapurskiego
        cTWD=TWD|NT$|nowy dolar tajwański|few~nowe dolary tajwańskie;many~nowych dolarów tajwańskich;one~nowy dolar tajwański;other~nowego dolara tajwańskiego
        cTHB=THB|฿|baht tajski|few~bahty tajskie;many~bahtów tajskich;one~baht tajski;other~bahta tajskiego
        cIDR=IDR|Rp|rupia indonezyjska|few~rupie indonezyjskie;many~rupii indonezyjskich;one~rupia indonezyjska;other~rupii indonezyjskiej
        cMYR=MYR|RM|ringgit malezyjski|few~ringgity malezyjskie;many~ringgitów malezyjskich;one~ringgit malezyjski;other~ringgita malezyjskiego
        cPHP=PHP|₱|peso filipińskie|few~pesos filipińskie;many~pesos filipińskich;one~peso filipińskie;other~peso filipińskiego
        cVND=VND|₫|dong wietnamski|few~dongi wietnamskie;many~dongów wietnamskich;one~dong wietnamski;other~donga wietnamskiego
        cSAR=SAR||rial saudyjski|few~riale saudyjskie;many~riali saudyjskich;one~rial saudyjski;other~riala saudyjskiego
        cAED=AED||dirham ZEA|few~dirhamy ZEA;many~dirhamów ZEA;one~dirham ZEA;other~dirhama ZEA
        cEGP=EGP|E£|funt egipski|few~funty egipskie;many~funtów egipskich;one~funt egipski;other~funta egipskiego
        cNGN=NGN|₦|naira nigeryjska|few~nairy nigeryjskie;many~nair nigeryjskich;one~naira nigeryjska;other~nairy nigeryjskiej
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|czas: {0}|{0} (czas standardowy)|{0} (czas letni)
        zAmerica_Eastern=czas wschodnioamerykański|czas wschodnioamerykański standardowy|czas wschodnioamerykański letni|||
        zAmerica_Central=czas środkowoamerykański|czas środkowoamerykański standardowy|czas środkowoamerykański letni|||
        zAmerica_Mountain=czas górski|czas górski standardowy|czas górski letni|||
        zAmerica_Pacific=czas pacyficzny|czas pacyficzny standardowy|czas pacyficzny letni|||
        zAlaska=czas Alaska|Alaska (czas standardowy)|Alaska (czas letni)|||
        zHawaii_Aleutian=czas Hawaje-Aleuty|Hawaje-Aleuty (czas standardowy)|Hawaje-Aleuty (czas letni)|||
        zAtlantic=czas atlantycki|czas atlantycki standardowy|czas atlantycki letni|||
        zBrasilia=czas Brasília|Brasília (czas standardowy)|Brasília (czas letni)|||
        zArgentina=czas Argentyna|Argentyna (czas standardowy)|Argentyna (czas letni)|||
        zChile=czas Chile|Chile (czas standardowy)|Chile (czas letni)|||
        zColombia=czas Kolumbia|Kolumbia (czas standardowy)|Kolumbia (czas letni)|||
        zGMT=|czas uniwersalny||||
        zEurope_Western=czas zachodnioeuropejski|czas zachodnioeuropejski standardowy|czas zachodnioeuropejski letni|WET|WET|WEST
        zEurope_Central=czas środkowoeuropejski|czas środkowoeuropejski standardowy|czas środkowoeuropejski letni|CET|CET|CEST
        zEurope_Eastern=czas wschodnioeuropejski|czas wschodnioeuropejski standardowy|czas wschodnioeuropejski letni|EET|EET|EEST
        zMoscow=czas Moskwa|Moskwa (czas standardowy)|Moskwa (czas letni)|||
        zIsrael=czas Izrael|Izrael (czas standardowy)|Izrael (czas letni)|||
        zGulf=|czas Zatoka Perska||||
        zIndia=|czas indyjski standardowy||||
        zPakistan=czas Pakistan|Pakistan (czas standardowy)|Pakistan (czas letni)|||
        zIndochina=|czas indochiński||||
        zChina=czas Chiny|Chiny (czas standardowy)|Chiny (czas letni)|||
        zHong_Kong=czas Hongkong|Hongkong (czas standardowy)|Hongkong (czas letni)|||
        zSingapore=|czas Singapur||||
        zJapan=czas Japonia|Japonia (czas standardowy)|Japonia (czas letni)|||
        zKorea=czas Korea|Korea (czas standardowy)|Korea (czas letni)|||
        zAustralia_Western=czas zachodnioaustralijski|czas zachodnioaustralijski standardowy|czas zachodnioaustralijski letni|||
        zAustralia_Central=czas środkowoaustralijski|czas środkowoaustralijski standardowy|czas środkowoaustralijski letni|||
        zAustralia_Eastern=czas wschodnioaustralijski|czas wschodnioaustralijski standardowy|czas wschodnioaustralijski letni|||
        zLord_Howe=czas Lord Howe|Lord Howe (czas standardowy)|Lord Howe (czas letni)|||
        zNew_Zealand=czas Nowa Zelandia|Nowa Zelandia (czas standardowy)|Nowa Zelandia (czas letni)|||
        zAfrica_Southern=|czas południowoafrykański||||
        zAfrica_Western=czas zachodnioafrykański|czas zachodnioafrykański standardowy|czas zachodnioafrykański letni|||
        zAfrica_Eastern=|czas wschodnioafrykański||||
        zOwn=uniwersalny czas koordynowany|Brytyjski czas letni|Irlandia (czas letni)|
        Nl=aa~afar|af~afrikaans|am~amharski|ar~arabski|as~asamski|az~azerbejdżański|be~białoruski|bg~bułgarski|bn~bengalski|bo~tybetański|bs~bośniacki|ca~kataloński|cs~czeski|cy~walijski|da~duński|de~niemiecki|el~grecki|en~angielski|eo~esperanto|es~hiszpański|et~estoński|eu~baskijski|fa~perski|fi~fiński|fil~filipiński|fr~francuski|ga~irlandzki|gl~galicyjski|gu~gudżarati|he~hebrajski|hi~hindi|hr~chorwacki|hu~węgierski|hy~ormiański|id~indonezyjski|is~islandzki|it~włoski|ja~japoński|jv~jawajski|ka~gruziński|kk~kazachski|km~khmerski|kn~kannada|ko~koreański|ku~kurdyjski|ky~kirgiski|la~łaciński|lb~luksemburski|lo~laotański|lt~litewski|lv~łotewski|mg~malgaski|mi~maoryjski|mk~macedoński|ml~malajalam|mn~mongolski|mr~marathi|ms~malajski|mt~maltański|my~birmański|nb~norweski (bokmål)|ne~nepalski|nl~niderlandzki|nn~norweski (nynorsk)|no~norweski|or~orija|pa~pendżabski|pl~polski|ps~paszto|pt~portugalski|qu~keczua|ro~rumuński|ru~rosyjski|rw~kinya-ruanda|sa~sanskryt|sd~sindhi|si~syngaleski|sk~słowacki|sl~słoweński|so~somalijski|sq~albański|sr~serbski|su~sundajski|sv~szwedzki|sw~suahili|ta~tamilski|te~telugu|tg~tadżycki|th~tajski|tk~turkmeński|tl~tagalski|tr~turecki|tt~tatarski|ug~ujgurski|uk~ukraiński|ur~urdu|uz~uzbecki|vi~wietnamski|wo~wolof|xh~khosa|yi~jidysz|yo~joruba|yue~kantoński|zh~chiński|zh_Hans~chiński uproszczony|zh_Hant~chiński tradycyjny|zu~zulu
        cXXX=¤|¤|nieznana waluta
        Nv=komputerowy
        Ns=Latn~łacińskie|Cyrl~cyrylica|Arab~arabskie|Hans~chińskie uproszczone|Hant~chińskie tradycyjne|Jpan~japońskie|Kore~koreańskie|Grek~greckie|Hebr~hebrajskie|Deva~dewanagari|Thai~tajskie
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=„|”|«|»
        """#
    private static let cs = #"""
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 tis'.'|00 tis'.'|000 tis'.'|0 mil'.'|00 mil'.'|000 mil'.'|0 mld'.'|00 mld'.'|000 mld'.'|0 bil'.'|00 bil'.'|000 bil'.'
        kl=few~0 tisíce;many~0 tisíce;one~0 tisíc;other~0 tisíc|few~00 tisíc;many~00 tisíce;one~00 tisíc;other~00 tisíc|few~000 tisíc;many~000 tisíce;one~000 tisíc;other~000 tisíc|few~0 miliony;many~0 milionu;one~0 milion;other~0 milionů|few~00 milionů;many~00 milionu;one~00 milionů;other~00 milionů|few~000 milionů;many~000 milionu;one~000 milionů;other~000 milionů|few~0 miliardy;many~0 miliardy;one~0 miliarda;other~0 miliard|few~00 miliard;many~00 miliardy;one~00 miliard;other~00 miliard|few~000 miliard;many~000 miliardy;one~000 miliard;other~000 miliard|few~0 biliony;many~0 bilionu;one~0 bilion;other~0 bilionů|few~00 bilionů;many~00 bilionu;one~00 bilionů;other~00 bilionů|few~000 bilionů;many~000 bilionu;one~000 bilionů;other~000 bilionů
        Mw=ledna|února|března|dubna|května|června|července|srpna|září|října|listopadu|prosince
        Lw=leden|únor|březen|duben|květen|červen|červenec|srpen|září|říjen|listopad|prosinec
        Ma=led|úno|bře|dub|kvě|čvn|čvc|srp|zář|říj|lis|pro
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=neděle|pondělí|úterý|středa|čtvrtek|pátek|sobota
        Ea=ne|po|út|st|čt|pá|so
        En=N|P|Ú|S|Č|P|S
        Es=ne|po|út|st|čt|pá|so
        Qw=1. čtvrtletí|2. čtvrtletí|3. čtvrtletí|4. čtvrtletí
        Qa=Q1|Q2|Q3|Q4
        Qn=1|2|3|4
        Gw=před naším letopočtem|našeho letopočtu
        Ga=př. n. l.|n. l.
        Gn=př.n.l.|n.l.
        Bw=afternoon1~odpoledne|evening1~večer|morning1~ráno|morning2~dopoledne|night1~v noci|noon~poledne
        Ba=afternoon1~odp.|evening1~več.|morning1~r.|morning2~dop.|night1~v n.|noon~pol.
        Bn=afternoon1~o.|evening1~v.|morning1~r.|morning2~d.|night1~n.|noon~pol.
        cap=1
        aw=dop.|odp.
        an=dop.|odp.
        D=H:mm:ss, zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE d. MMMM y|d. MMMM y|d. M. y|dd.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        Dt={1} 'v' {0}|{1} 'v' {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E H:mm|EHms~E H:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~LLLL y G|GyMMMEd~E d. M. y G|GyMMMMEd~E d. MMMM y G|GyMMMMd~d. MMMM y G|GyMMMd~d. M. y G|GyMd~d. M. y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmsvvvv~H:mm:ss, vvvv|Hmv~H:mm v|Hmvvvv~H:mm, vvvv|M~L|MEd~E d. M.|MMM~LLL|MMMEd~E d. M.|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. M.|Md~d. M.|d~d.|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a, vvvv|hmv~h:mm a v|hmvvvv~h:mm a, vvvv|ms~mm:ss|y~y|yM~M/y|yMEd~E d. M. y|yMMM~LLLL y|yMMMEd~E d. M. y|yMMMM~LLLL y|yMMMMEd~E d. MMMM y|yMMMMd~d. MMMM y|yMMMd~d. M. y|yMd~d. M. y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|letopočet|rok|čtvrtletí|měsíc|týden|den v týdnu|den|hodina|minuta|sekunda|časové pásmo
        rwyear=-1~minulý rok|0~tento rok|1~příští rok|+few~za {0} roky|+many~za {0} roku|+one~za {0} rok|+other~za {0} let|-few~před {0} lety|-many~před {0} roku|-one~před {0} rokem|-other~před {0} lety
        rsyear=-1~minulý rok|0~tento rok|1~příští rok|+few~za {0} r.|+many~za {0} r.|+one~za {0} r.|+other~za {0} l.|-few~před {0} r.|-many~před {0} r.|-one~před {0} r.|-other~před {0} l.
        rnyear=-1~minulý rok|0~tento rok|1~příští rok|+few~za {0} r.|+many~za {0} r.|+one~za {0} r.|+other~za {0} l.|-few~před {0} r.|-many~před {0} r.|-one~před {0} r.|-other~před {0} l.
        rwmonth=-1~minulý měsíc|0~tento měsíc|1~příští měsíc|+few~za {0} měsíce|+many~za {0} měsíce|+one~za {0} měsíc|+other~za {0} měsíců|-few~před {0} měsíci|-many~před {0} měsíce|-one~před {0} měsícem|-other~před {0} měsíci
        rsmonth=-1~minulý měs.|0~tento měs.|1~příští měs.|+few~za {0} měs.|+many~za {0} měs.|+one~za {0} měs.|+other~za {0} měs.|-few~před {0} měs.|-many~před {0} měs.|-one~před {0} měs.|-other~před {0} měs.
        rnmonth=-1~minulý měs.|0~tento měs.|1~příští měs.|+few~za {0} měs.|+many~za {0} měs.|+one~za {0} měs.|+other~za {0} měs.|-few~před {0} měs.|-many~před {0} měs.|-one~před {0} měs.|-other~před {0} měs.
        rwweek=-1~minulý týden|0~tento týden|1~příští týden|+few~za {0} týdny|+many~za {0} týdne|+one~za {0} týden|+other~za {0} týdnů|-few~před {0} týdny|-many~před {0} týdne|-one~před {0} týdnem|-other~před {0} týdny
        rsweek=-1~minulý týd.|0~tento týd.|1~příští týd.|+few~za {0} týd.|+many~za {0} týd.|+one~za {0} týd.|+other~za {0} týd.|-few~před {0} týd.|-many~před {0} týd.|-one~před {0} týd.|-other~před {0} týd.
        rnweek=-1~minulý týd.|0~tento týd.|1~příští týd.|+few~za {0} týd.|+many~za {0} týd.|+one~za {0} týd.|+other~za {0} týd.|-few~před {0} týd.|-many~před {0} týd.|-one~před {0} týd.|-other~před {0} týd.
        rwday=-1~včera|-2~předevčírem|0~dnes|1~zítra|2~pozítří|+few~za {0} dny|+many~za {0} dne|+one~za {0} den|+other~za {0} dní|-few~před {0} dny|-many~před {0} dne|-one~před {0} dnem|-other~před {0} dny
        rsday=-1~včera|-2~předevčírem|0~dnes|1~zítra|2~pozítří|+few~za {0} dny|+many~za {0} dne|+one~za {0} den|+other~za {0} dní|-few~před {0} dny|-many~před {0} dne|-one~před {0} dnem|-other~před {0} dny
        rnday=-1~včera|-2~předevčírem|0~dnes|1~zítra|2~pozítří|+few~za {0} dny|+many~za {0} dne|+one~za {0} den|+other~za {0} dní|-few~před {0} dny|-many~před {0} dne|-one~před {0} dnem|-other~před {0} dny
        rwhour=0~tuto hodinu|+few~za {0} hodiny|+many~za {0} hodiny|+one~za {0} hodinu|+other~za {0} hodin|-few~před {0} hodinami|-many~před {0} hodiny|-one~před {0} hodinou|-other~před {0} hodinami
        rshour=0~tuto hodinu|+few~za {0} h|+many~za {0} h|+one~za {0} h|+other~za {0} h|-few~před {0} h|-many~před {0} h|-one~před {0} h|-other~před {0} h
        rnhour=0~tuto hodinu|+few~za {0} h|+many~za {0} h|+one~za {0} h|+other~za {0} h|-few~před {0} h|-many~před {0} h|-one~před {0} h|-other~před {0} h
        rwminute=0~tuto minutu|+few~za {0} minuty|+many~za {0} minuty|+one~za {0} minutu|+other~za {0} minut|-few~před {0} minutami|-many~před {0} minuty|-one~před {0} minutou|-other~před {0} minutami
        rsminute=0~tuto minutu|+few~za {0} min|+many~za {0} min|+one~za {0} min|+other~za {0} min|-few~před {0} min|-many~před {0} min|-one~před {0} min|-other~před {0} min
        rnminute=0~tuto minutu|+few~za {0} min|+many~za {0} min|+one~za {0} min|+other~za {0} min|-few~před {0} min|-many~před {0} min|-one~před {0} min|-other~před {0} min
        rwsecond=0~nyní|+few~za {0} sekundy|+many~za {0} sekundy|+one~za {0} sekundu|+other~za {0} sekund|-few~před {0} sekundami|-many~před {0} sekundy|-one~před {0} sekundou|-other~před {0} sekundami
        rssecond=0~nyní|+few~za {0} s|+many~za {0} s|+one~za {0} s|+other~za {0} s|-few~před {0} s|-many~před {0} s|-one~před {0} s|-other~před {0} s
        rnsecond=0~nyní|+few~za {0} s|+many~za {0} s|+one~za {0} s|+other~za {0} s|-few~před {0} s|-many~před {0} s|-one~před {0} s|-other~před {0} s
        rwquarter=-1~minulé čtvrtletí|0~toto čtvrtletí|1~příští čtvrtletí|+few~za {0} čtvrtletí|+many~za {0} čtvrtletí|+one~za {0} čtvrtletí|+other~za {0} čtvrtletí|-few~před {0} čtvrtletími|-many~před {0} čtvrtletí|-one~před {0} čtvrtletím|-other~před {0} čtvrtletími
        rsquarter=-1~minulé čtvrtletí|0~toto čtvrtletí|1~příští čtvrtletí|+few~+{0} Q|+many~+{0} Q|+one~+{0} Q|+other~+{0} Q|-few~-{0} Q|-many~-{0} Q|-one~-{0} Q|-other~-{0} Q
        rnquarter=-1~minulé čtvrtletí|0~toto čtvrtletí|1~příští čtvrtletí|+few~+{0} Q|+many~+{0} Q|+one~+{0} Q|+other~+{0} Q|-few~-{0} Q|-many~-{0} Q|-one~-{0} Q|-other~-{0} Q
        uwyear=few~{0} roky|many~{0} roku|one~{0} rok|other~{0} let
        usyear=few~{0} roky|many~{0} roku|one~{0} rok|other~{0} let
        unyear=few~{0} r.|many~{0} r.|one~{0} r.|other~{0} l.
        uwmonth=few~{0} měsíce|many~{0} měsíce|one~{0} měsíc|other~{0} měsíců
        usmonth={0} měs.
        unmonth={0} m.
        uwweek=few~{0} týdny|many~{0} týdne|one~{0} týden|other~{0} týdnů
        usweek={0} týd.
        unweek={0} t.
        uwday=few~{0} dny|many~{0} dne|one~{0} den|other~{0} dnů
        usday=few~{0} dny|many~{0} dne|one~{0} den|other~{0} dnů
        unday={0} d.
        uwhour=few~{0} hodiny|many~{0} hodiny|one~{0} hodina|other~{0} hodin
        ushour={0} h
        unhour={0} h
        uwminute=few~{0} minuty|many~{0} minuty|one~{0} minuta|other~{0} minut
        usminute={0} min
        unminute={0} m
        uwsecond=few~{0} sekundy|many~{0} sekundy|one~{0} sekunda|other~{0} sekund
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=few~{0} milisekundy|many~{0} milisekundy|one~{0} milisekunda|other~{0} milisekund
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=few~{0} mikrosekundy|many~{0} mikrosekundy|one~{0} mikrosekunda|other~{0} mikrosekund
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=few~{0} nanosekundy|many~{0} nanosekundy|one~{0} nanosekunda|other~{0} nanosekund
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=few~{0} bajty|many~{0} bajtu|one~{0} bajt|other~{0} bajtů
        usbyte={0} B
        unbyte={0} B
        uwkilobyte=few~{0} kilobajty|many~{0} kilobajtu|one~{0} kilobajt|other~{0} kilobajtů
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=few~{0} megabajty|many~{0} megabajtu|one~{0} megabajt|other~{0} megabajtů
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=few~{0} gigabajty|many~{0} gigabajtu|one~{0} gigabajt|other~{0} gigabajtů
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=few~{0} terabajty|many~{0} terabajtu|one~{0} terabajt|other~{0} terabajtů
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=few~{0} petabajty|many~{0} petabajtu|one~{0} petabajt|other~{0} petabajtů
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} a {1}|{0}, {1}|{0}, {1}|{0} a {1}
        las={0} a {1}|{0}, {1}|{0}, {1}|{0} a {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} nebo {1}|{0}, {1}|{0}, {1}|{0} nebo {1}
        los={0} nebo {1}|{0}, {1}|{0}, {1}|{0} nebo {1}
        lon={0} nebo {1}|{0}, {1}|{0}, {1}|{0} nebo {1}
        luw={0} a {1}|{0}, {1}|{0}, {1}|{0} a {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0} a {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|americký dolar|few~americké dolary;many~amerického dolaru;one~americký dolar;other~amerických dolarů
        cEUR=€|€|euro|few~eura;many~eura;one~euro;other~eur
        cGBP=£|£|britská libra|few~britské libry;many~britské libry;one~britská libra;other~britských liber
        cJPY=JP¥|¥|japonský jen|few~japonské jeny;many~japonského jenu;one~japonský jen;other~japonských jenů
        cBRL=R$|R$|brazilský real|few~brazilské realy;many~brazilského realu;one~brazilský real;other~brazilských realů
        cCNY=CN¥|¥|čínský jüan|few~čínské jüany;many~čínského jüanu;one~čínský jüan;other~čínských jüanů
        cINR=INR|₹|indická rupie|few~indické rupie;many~indické rupie;one~indická rupie;other~indických rupií
        cCAD=CA$|$|kanadský dolar|few~kanadské dolary;many~kanadského dolaru;one~kanadský dolar;other~kanadských dolarů
        cAUD=AU$|$|australský dolar|few~australské dolary;many~australského dolaru;one~australský dolar;other~australských dolarů
        cMXN=MX$|$|mexické peso|few~mexická pesa;many~mexického pesa;one~mexické peso;other~mexických pes
        cKRW=₩|₩|jihokorejský won|few~jihokorejské wony;many~jihokorejského wonu;one~jihokorejský won;other~jihokorejských wonů
        cCHF=CHF||švýcarský frank|few~švýcarské franky;many~švýcarského franku;one~švýcarský frank;other~švýcarských franků
        cSEK=SEK|kr|švédská koruna|few~švédské koruny;many~švédské koruny;one~švédská koruna;other~švédských korun
        cNOK=NOK|kr|norská koruna|few~norské koruny;many~norské koruny;one~norská koruna;other~norských korun
        cDKK=DKK|kr|dánská koruna|few~dánské koruny;many~dánské koruny;one~dánská koruna;other~dánských korun
        cPLN=PLN|zł|polský zlotý|few~polské zloté;many~polského zlotého;one~polský zlotý;other~polských zlotých
        cCZK=Kč|Kč|česká koruna|few~české koruny;many~české koruny;one~česká koruna;other~českých korun
        cHUF=HUF|Ft|maďarský forint|few~maďarské forinty;many~maďarského forintu;one~maďarský forint;other~maďarských forintů
        cTRY=TRY|₺|turecká lira|few~turecké liry;many~turecké liry;one~turecká lira;other~tureckých lir
        cRUB=RUB|₽|ruský rubl|few~ruské rubly;many~ruského rublu;one~ruský rubl;other~ruských rublů
        cUAH=UAH|₴|ukrajinská hřivna|few~ukrajinské hřivny;many~ukrajinské hřivny;one~ukrajinská hřivna;other~ukrajinských hřiven
        cILS=ILS|₪|izraelský nový šekel|few~izraelské nové šekely;many~izraelského nového šekelu;one~izraelský nový šekel;other~izraelských nových šekelů
        cZAR=ZAR|R|jihoafrický rand|few~jihoafrické randy;many~jihoafrického randu;one~jihoafrický rand;other~jihoafrických randů
        cARS=ARS|$|argentinské peso|few~argentinská pesa;many~argentinského pesa;one~argentinské peso;other~argentinských pes
        cCLP=CLP|$|chilské peso|few~chilská pesa;many~chilského pesa;one~chilské peso;other~chilských pes
        cCOP=COP|$|kolumbijské peso|few~kolumbijská pesa;many~kolumbijského pesa;one~kolumbijské peso;other~kolumbijských pes
        cPEN=PEN||peruánský sol|few~peruánské soly;many~peruánského solu;one~peruánský sol;other~peruánských solů
        cNZD=NZ$|$|novozélandský dolar|few~novozélandské dolary;many~novozélandského dolaru;one~novozélandský dolar;other~novozélandských dolarů
        cHKD=HK$|$|hongkongský dolar|few~hongkongské dolary;many~hongkongského dolaru;one~hongkongský dolar;other~hongkongských dolarů
        cSGD=SGD|$|singapurský dolar|few~singapurské dolary;many~singapurského dolaru;one~singapurský dolar;other~singapurských dolarů
        cTWD=NT$|NT$|tchajwanský dolar|few~tchajwanské dolary;many~tchajwanského dolaru;one~tchajwanský dolar;other~tchajwanských dolarů
        cTHB=THB|฿|thajský baht|few~thajské bahty;many~thajského bahtu;one~thajský baht;other~thajských bahtů
        cIDR=IDR|Rp|indonéská rupie|few~indonéské rupie;many~indonéské rupie;one~indonéská rupie;other~indonéských rupií
        cMYR=MYR|RM|malajsijský ringgit|few~malajsijské ringgity;many~malajsijského ringgitu;one~malajsijský ringgit;other~malajsijských ringgitů
        cPHP=PHP|₱|filipínské peso|few~filipínská pesa;many~filipínského pesa;one~filipínské peso;other~filipínských pes
        cVND=VND|₫|vietnamský dong|few~vietnamské dongy;many~vietnamského dongu;one~vietnamský dong;other~vietnamských dongů
        cSAR=SAR||saúdský rijál|few~saúdské rijály;many~saúdského rijálu;one~saúdský rijál;other~saúdských rijálů
        cAED=AED||SAE dirham|few~SAE dirhamy;many~SAE dirhamu;one~SAE dirham;other~SAE dirhamů
        cEGP=EGP|E£|egyptská libra|few~egyptské libry;many~egyptské libry;one~egyptská libra;other~egyptských liber
        cNGN=NGN|₦|nigerijská naira|few~nigerijské nairy;many~nigerijské nairy;one~nigerijská naira;other~nigerijských nair
        cp={0} {1}
        z=GMT{0}|GMT|+H:mm;-H:mm|časové pásmo {0}|{0} (+0)|{0} (+1)
        zAmerica_Eastern=severoamerický východní čas|severoamerický východní standardní čas|severoamerický východní letní čas|ET|EST|EDT
        zAmerica_Central=severoamerický centrální čas|severoamerický centrální standardní čas|severoamerický centrální letní čas|CT|CST|CDT
        zAmerica_Mountain=severoamerický horský čas|severoamerický horský standardní čas|severoamerický horský letní čas|MT|MST|MDT
        zAmerica_Pacific=severoamerický pacifický čas|severoamerický pacifický standardní čas|severoamerický pacifický letní čas|PT|PST|PDT
        zAlaska=aljašský čas|aljašský standardní čas|aljašský letní čas|AKT|AKST|AKDT
        zHawaii_Aleutian=havajsko-aleutský čas|havajsko-aleutský standardní čas|havajsko-aleutský letní čas|||
        zAtlantic=atlantický čas|atlantický standardní čas|atlantický letní čas|AT|AST|ADT
        zBrasilia=brasilijský čas|brasilijský standardní čas|brasilijský letní čas|||
        zArgentina=argentinský čas|argentinský standardní čas|argentinský letní čas|||
        zChile=chilský čas|chilský standardní čas|chilský letní čas|||
        zColombia=kolumbijský čas|kolumbijský standardní čas|kolumbijský letní čas|||
        zGMT=|greenwichský střední čas||||
        zEurope_Western=západoevropský čas|západoevropský standardní čas|západoevropský letní čas|||
        zEurope_Central=středoevropský čas|středoevropský standardní čas|středoevropský letní čas|SEČ|SEČ|SELČ
        zEurope_Eastern=východoevropský čas|východoevropský standardní čas|východoevropský letní čas|||
        zMoscow=moskevský čas|moskevský standardní čas|moskevský letní čas|||
        zIsrael=izraelský čas|izraelský standardní čas|izraelský letní čas|||
        zGulf=|standardní čas Perského zálivu||||
        zIndia=|indický čas||||
        zPakistan=pákistánský čas|pákistánský standardní čas|pákistánský letní čas|||
        zIndochina=|indočínský čas||||
        zChina=čínský čas|čínský standardní čas|čínský letní čas|||
        zHong_Kong=hongkongský čas|hongkongský standardní čas|hongkongský letní čas|||
        zSingapore=|singapurský čas||||
        zJapan=japonský čas|japonský standardní čas|japonský letní čas|||
        zKorea=korejský čas|korejský standardní čas|korejský letní čas|||
        zAustralia_Western=západoaustralský čas|západoaustralský standardní čas|západoaustralský letní čas|||
        zAustralia_Central=středoaustralský čas|středoaustralský standardní čas|středoaustralský letní čas|||
        zAustralia_Eastern=východoaustralský čas|východoaustralský standardní čas|východoaustralský letní čas|||
        zLord_Howe=čas ostrova lorda Howa|standardní čas ostrova lorda Howa|letní čas ostrova lorda Howa|||
        zNew_Zealand=novozélandský čas|novozélandský standardní čas|novozélandský letní čas|||
        zAfrica_Southern=|jihoafrický čas||||
        zAfrica_Western=západoafrický čas|západoafrický standardní čas|západoafrický letní čas|||
        zAfrica_Eastern=|východoafrický čas||||
        zOwn=koordinovaný světový čas|britský letní čas|irský letní čas|
        Nl=aa~afarština|af~afrikánština|am~amharština|ar~arabština|as~ásámština|az~ázerbájdžánština|be~běloruština|bg~bulharština|bn~bengálština|bo~tibetština|bs~bosenština|ca~katalánština|cs~čeština|cy~velština|da~dánština|de~němčina|el~řečtina|en~angličtina|eo~esperanto|es~španělština|et~estonština|eu~baskičtina|fa~perština|fi~finština|fil~filipínština|fr~francouzština|ga~irština|gl~galicijština|gu~gudžarátština|he~hebrejština|hi~hindština|hr~chorvatština|hu~maďarština|hy~arménština|id~indonéština|is~islandština|it~italština|ja~japonština|jv~javánština|ka~gruzínština|kk~kazaština|km~khmérština|kn~kannadština|ko~korejština|ku~kurdština|ky~kyrgyzština|la~latina|lb~lucemburština|lo~laoština|lt~litevština|lv~lotyština|mg~malgaština|mi~maorština|mk~makedonština|ml~malajálamština|mn~mongolština|mr~maráthština|ms~malajština|mt~maltština|my~barmština|nb~norština (bokmål)|ne~nepálština|nl~nizozemština|nn~norština (nynorsk)|no~norština|or~urijština|pa~paňdžábština|pl~polština|ps~paštština|pt~portugalština|qu~kečuánština|ro~rumunština|ru~ruština|rw~kiňarwandština|sa~sanskrt|sd~sindhština|si~sinhálština|sk~slovenština|sl~slovinština|so~somálština|sq~albánština|sr~srbština|su~sundština|sv~švédština|sw~svahilština|ta~tamilština|te~telugština|tg~tádžičtina|th~thajština|tk~turkmenština|tl~tagalog|tr~turečtina|tt~tatarština|ug~ujgurština|uk~ukrajinština|ur~urdština|uz~uzbečtina|vi~vietnamština|wo~wolofština|xh~xhoština|yi~jidiš|yo~jorubština|yue~kantonština|zh~čínština|zh_Hans~čínština (zjednodušená)|zu~zuluština
        cXXX=¤|¤|neznámá měna
        Ns=Latn~latinka|Cyrl~cyrilice|Arab~arabské|Hans~han (zjednodušené)|Hant~han (tradiční)|Jpan~japonské|Kore~korejské|Grek~řecké|Hebr~hebrejské|Deva~dévanágarí|Thai~thajské
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=„|“|‚|‘
        """#
    private static let tr = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|%#,##0|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0 B|00 B|000 B|0 Mn|00 Mn|000 Mn|0 Mr|00 Mr|000 Mr|0 Tn|00 Tn|000 Tn
        kl=0 bin|00 bin|000 bin|0 milyon|00 milyon|000 milyon|0 milyar|00 milyar|000 milyar|0 trilyon|00 trilyon|000 trilyon
        Mw=Ocak|Şubat|Mart|Nisan|Mayıs|Haziran|Temmuz|Ağustos|Eylül|Ekim|Kasım|Aralık
        Ma=Oca|Şub|Mar|Nis|May|Haz|Tem|Ağu|Eyl|Eki|Kas|Ara
        Mn=O|Ş|M|N|M|H|T|A|E|E|K|A
        Ew=Pazar|Pazartesi|Salı|Çarşamba|Perşembe|Cuma|Cumartesi
        Ea=Paz|Pzt|Sal|Çar|Per|Cum|Cmt
        En=P|P|S|Ç|P|C|C
        Es=Pa|Pt|Sa|Ça|Pe|Cu|Ct
        Qw=1. çeyrek|2. çeyrek|3. çeyrek|4. çeyrek
        Qa=Ç1|Ç2|Ç3|Ç4
        Qn=1.|2.|3.|4.
        Gw=Milattan Önce|Milattan Sonra
        Ga=MÖ|MS
        Gn=MÖ|MS
        Ba=afternoon1~öğleden sonra|afternoon2~akşamüstü|evening1~akşam|morning1~sabah|morning2~öğleden önce|night1~gece|noon~öğle
        Bn=afternoon1~öğleden sonra|afternoon2~akşamüstü|evening1~akşam|morning1~sabah|morning2~öğleden önce|night1~gece|noon~ö
        cap=1
        aw=ÖÖ|ÖS
        an=öö|ös
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|d MMMM y EEEE|d MMMM y|d MMM y|d.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~B h|Bhm~B h:mm|Bhms~B h:mm:ss|E~ccc|EBhm~E B h:mm|EBhms~E B h:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d E|Ehm~E a h:mm|Ehms~E a h:mm:ss|Gy~G y|GyMMM~G MMM y|GyMMMEd~G d MMM y E|GyMMMd~G d MMM y|GyMd~GGGGG dd.MM.y|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~d.MM E|MMM~LLL|MMMEd~d MMM E|MMMMEd~d MMMM E|MMMMd~d MMMM|MMMd~d MMM|Md~d.MM|d~d|h~a h|hm~a h:mm|hms~a h:mm:ss|hmsv~a h:mm:ss v|hmv~a h:mm v|mmss~mm:ss|ms~mm:ss|y~y|yM~MM.y|yMEd~d.M.y E|yMM~MM.y|yMMM~MMM y|yMMMEd~d MMM y E|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d.MM.y|yQQQ~y QQQ|yQQQQ~y QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|çağ|yıl|çeyrek|ay|hafta|haftanın günü|gün|saat|dakika|saniye|saat dilimi
        rwyear=-1~geçen yıl|0~bu yıl|1~gelecek yıl|+one~{0} yıl sonra|+other~{0} yıl sonra|-one~{0} yıl önce|-other~{0} yıl önce
        rsyear=-1~geçen yıl|0~bu yıl|1~gelecek yıl|+one~{0} yıl sonra|+other~{0} yıl sonra|-one~{0} yıl önce|-other~{0} yıl önce
        rnyear=-1~geçen yıl|0~bu yıl|1~gelecek yıl|+one~{0} yıl sonra|+other~{0} yıl sonra|-one~{0} yıl önce|-other~{0} yıl önce
        rwmonth=-1~geçen ay|0~bu ay|1~gelecek ay|+one~{0} ay sonra|+other~{0} ay sonra|-one~{0} ay önce|-other~{0} ay önce
        rsmonth=-1~geçen ay|0~bu ay|1~gelecek ay|+one~{0} ay sonra|+other~{0} ay sonra|-one~{0} ay önce|-other~{0} ay önce
        rnmonth=-1~geçen ay|0~bu ay|1~gelecek ay|+one~{0} ay sonra|+other~{0} ay sonra|-one~{0} ay önce|-other~{0} ay önce
        rwweek=-1~geçen hafta|0~bu hafta|1~gelecek hafta|+one~{0} hafta sonra|+other~{0} hafta sonra|-one~{0} hafta önce|-other~{0} hafta önce
        rsweek=-1~geçen hf.|0~bu hf.|1~gelecek hf.|+one~{0} hf. sonra|+other~{0} hf. sonra|-one~{0} hf. önce|-other~{0} hf. önce
        rnweek=-1~geçen hf.|0~bu hf.|1~gelecek hf.|+one~{0} hf. sonra|+other~{0} hf. sonra|-one~{0} hf. önce|-other~{0} hf. önce
        rwday=-1~dün|-2~evvelsi gün|0~bugün|1~yarın|2~öbür gün|+one~{0} gün sonra|+other~{0} gün sonra|-one~{0} gün önce|-other~{0} gün önce
        rsday=-1~dün|-2~evvelsi gün|0~bugün|1~yarın|2~öbür gün|+one~{0} gün sonra|+other~{0} gün sonra|-one~{0} gün önce|-other~{0} gün önce
        rnday=-1~dün|-2~evvelsi gün|0~bugün|1~yarın|2~öbür gün|+one~{0} gün sonra|+other~{0} gün sonra|-one~{0} gün önce|-other~{0} gün önce
        rwhour=0~bu saat|+one~{0} saat sonra|+other~{0} saat sonra|-one~{0} saat önce|-other~{0} saat önce
        rshour=0~bu saat|+one~{0} sa. sonra|+other~{0} sa. sonra|-one~{0} sa. önce|-other~{0} sa. önce
        rnhour=0~bu saat|+one~{0} sa. sonra|+other~{0} sa. sonra|-one~{0} sa. önce|-other~{0} sa. önce
        rwminute=0~bu dakika|+one~{0} dakika sonra|+other~{0} dakika sonra|-one~{0} dakika önce|-other~{0} dakika önce
        rsminute=0~bu dakika|+one~{0} dk. sonra|+other~{0} dk. sonra|-one~{0} dk. önce|-other~{0} dk. önce
        rnminute=0~bu dakika|+one~{0} dk. sonra|+other~{0} dk. sonra|-one~{0} dk. önce|-other~{0} dk. önce
        rwsecond=0~şimdi|+one~{0} saniye sonra|+other~{0} saniye sonra|-one~{0} saniye önce|-other~{0} saniye önce
        rssecond=0~şimdi|+one~{0} sn. sonra|+other~{0} sn. sonra|-one~{0} sn. önce|-other~{0} sn. önce
        rnsecond=0~şimdi|+one~{0} sn. sonra|+other~{0} sn. sonra|-one~{0} sn. önce|-other~{0} sn. önce
        rwquarter=-1~geçen çeyrek|0~bu çeyrek|1~gelecek çeyrek|+one~{0} çeyrek sonra|+other~{0} çeyrek sonra|-one~{0} çeyrek önce|-other~{0} çeyrek önce
        rsquarter=-1~geçen çyr.|0~bu çyr.|1~gelecek çyr.|+one~{0} çyr. sonra|+other~{0} çyr. sonra|-one~{0} çyr. önce|-other~{0} çyr. önce
        rnquarter=-1~geçen çyr.|0~bu çyr.|1~gelecek çyr.|+one~{0} çyr. sonra|+other~{0} çyr. sonra|-one~{0} çyr. önce|-other~{0} çyr. önce
        uwyear={0} yıl
        usyear={0} yıl
        unyear={0}y
        uwmonth={0} ay
        usmonth={0} ay
        unmonth={0}a
        uwweek={0} hafta
        usweek={0} hf.
        unweek={0}h
        uwday={0} gün
        usday={0} gün
        unday={0}g
        uwhour={0} saat
        ushour={0} sa.
        unhour={0}sa
        uwminute={0} dakika
        usminute={0} dk.
        unminute={0}d
        uwsecond={0} saniye
        ussecond={0} sn.
        unsecond={0}sn
        uwmillisecond={0} milisaniye
        usmillisecond={0} msn
        unmillisecond={0}msn
        uwmicrosecond={0} mikrosaniye
        usmicrosecond={0} μsn
        unmicrosecond={0} μsn
        uwnanosecond={0} nanosaniye
        usnanosecond={0} nsn
        unnanosecond={0} nsn
        uwbyte={0} bayt
        usbyte={0} bayt
        unbyte={0} bayt
        uwkilobyte={0} kilobayt
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabayt
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabayt
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabayt
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} petabayt
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} ve {1}|{0}, {1}|{0}, {1}|{0} ve {1}
        las={0} ve {1}|{0}, {1}|{0}, {1}|{0} ve {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} veya {1}|{0}, {1}|{0}, {1}|{0} veya {1}
        los={0} veya {1}|{0}, {1}|{0}, {1}|{0} veya {1}
        lon={0} veya {1}|{0}, {1}|{0}, {1}|{0} veya {1}
        luw={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lus={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|ABD doları|
        cEUR=€|€|Euro|
        cGBP=£|£|İngiliz sterlini|
        cJPY=¥|¥|Japon yeni|
        cBRL=R$|R$|Brezilya reali|
        cCNY=CN¥|¥|Çin yuanı|
        cINR=₹|₹|Hindistan rupisi|
        cCAD=CA$|$|Kanada doları|
        cAUD=AU$|$|Avustralya doları|
        cMXN=MX$|$|Meksika pesosu|
        cKRW=₩|₩|Güney Kore wonu|
        cCHF=CHF||İsviçre frangı|
        cSEK=SEK|kr|İsveç kronu|
        cNOK=NOK|kr|Norveç kronu|
        cDKK=DKK|kr|Danimarka kronu|
        cPLN=PLN|zł|Polonya zlotisi|
        cCZK=CZK|Kč|Çek korunası|
        cHUF=HUF|Ft|Macar forinti|
        cTRY=₺|₺|Türk lirası|
        cRUB=RUB|₽|Rus rublesi|
        cUAH=UAH|₴|Ukrayna grivnası|
        cILS=₪|₪|Yeni İsrail şekeli|
        cZAR=ZAR|R|Güney Afrika randı|
        cARS=ARS|$|Arjantin pesosu|
        cCLP=CLP|$|Şili pesosu|
        cCOP=COP|$|Kolombiya pesosu|
        cPEN=PEN||Peru solü|
        cNZD=NZ$|$|Yeni Zelanda doları|
        cHKD=HK$|$|Hong Kong doları|
        cSGD=SGD|$|Singapur doları|
        cTWD=NT$|NT$|Yeni Tayvan doları|
        cTHB=฿|฿|Tayland bahtı|
        cIDR=IDR|Rp|Endonezya rupisi|
        cMYR=MYR|RM|Malezya ringgiti|
        cPHP=PHP|₱|Filipinler pesosu|
        cVND=₫|₫|Vietnam dongu|
        cSAR=SAR||Suudi Arabistan riyali|
        cAED=AED||Birleşik Arap Emirlikleri dirhemi|BAE dirhemi
        cEGP=EGP|E£|Mısır lirası|
        cNGN=NGN|₦|Nijerya nairası|
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} Saati|{0} Standart Saati|{0} Yaz Saati
        zAmerica_Eastern=Kuzey Amerika Doğu Saati|Kuzey Amerika Doğu Standart Saati|Kuzey Amerika Doğu Yaz Saati|||
        zAmerica_Central=Kuzey Amerika Merkezi Saati|Kuzey Amerika Merkezi Standart Saati|Kuzey Amerika Merkezi Yaz Saati|||
        zAmerica_Mountain=Kuzey Amerika Dağ Saati|Kuzey Amerika Dağ Standart Saati|Kuzey Amerika Dağ Yaz Saati|||
        zAmerica_Pacific=Kuzey Amerika Pasifik Saati|Kuzey Amerika Pasifik Standart Saati|Kuzey Amerika Pasifik Yaz Saati|||
        zAlaska=Alaska Saati|Alaska Standart Saati|Alaska Yaz Saati|||
        zHawaii_Aleutian=Hawaii-Aleut Saati|Hawaii-Aleut Standart Saati|Hawaii-Aleut Yaz Saati|||
        zAtlantic=Atlantik Saati|Atlantik Standart Saati|Atlantik Yaz Saati|||
        zBrasilia=Brasilia Saati|Brasilia Standart Saati|Brasilia Yaz Saati|||
        zArgentina=Arjantin Saati|Arjantin Standart Saati|Arjantin Yaz Saati|||
        zChile=Şili Saati|Şili Standart Saati|Şili Yaz Saati|||
        zColombia=Kolombiya Saati|Kolombiya Standart Saati|Kolombiya Yaz Saati|||
        zGMT=|Greenwich Ortalama Saati||||
        zEurope_Western=Batı Avrupa Saati|Batı Avrupa Standart Saati|Batı Avrupa Yaz Saati|||
        zEurope_Central=Orta Avrupa Saati|Orta Avrupa Standart Saati|Orta Avrupa Yaz Saati|||
        zEurope_Eastern=Doğu Avrupa Saati|Doğu Avrupa Standart Saati|Doğu Avrupa Yaz Saati|||
        zMoscow=Moskova Saati|Moskova Standart Saati|Moskova Yaz Saati|||
        zIsrael=İsrail Saati|İsrail Standart Saati|İsrail Yaz Saati|||
        zGulf=|Körfez Saati||||
        zIndia=|Hindistan Standart Saati||||
        zPakistan=Pakistan Saati|Pakistan Standart Saati|Pakistan Yaz Saati|||
        zIndochina=|Hindiçin Saati||||
        zChina=Çin Saati|Çin Standart Saati|Çin Yaz Saati|||
        zHong_Kong=Hong Kong Saati|Hong Kong Standart Saati|Hong Kong Yaz Saati|||
        zSingapore=|Singapur Standart Saati||||
        zJapan=Japonya Saati|Japonya Standart Saati|Japonya Yaz Saati|||
        zKorea=Kore Saati|Kore Standart Saati|Kore Yaz Saati|||
        zAustralia_Western=Batı Avustralya Saati|Batı Avustralya Standart Saati|Batı Avustralya Yaz Saati|||
        zAustralia_Central=Orta Avustralya Saati|Orta Avustralya Standart Saati|Orta Avustralya Yaz Saati|||
        zAustralia_Eastern=Doğu Avustralya Saati|Doğu Avustralya Standart Saati|Doğu Avustralya Yaz Saati|||
        zLord_Howe=Lord Howe Saati|Lord Howe Standart Saati|Lord Howe Yaz Saati|||
        zNew_Zealand=Yeni Zelanda Saati|Yeni Zelanda Standart Saati|Yeni Zelanda Yaz Saati|||
        zAfrica_Southern=|Güney Afrika Standart Saati||||
        zAfrica_Western=Batı Afrika Saati|Batı Afrika Standart Saati|Batı Afrika Yaz Saati|||
        zAfrica_Eastern=|Doğu Afrika Saati||||
        zOwn=Eş Güdümlü Evrensel Zaman|İngiltere Yaz Saati|İrlanda Standart Saati|
        Nl=aa~Afar|af~Afrikaanca|am~Amharca|ar~Arapça|as~Assamca|az~Azerbaycan dili|be~Belarusça|bg~Bulgarca|bn~Bengalce|bo~Tibetçe|bs~Boşnakça|ca~Katalanca|cs~Çekçe|cy~Galce|da~Danca|de~Almanca|el~Yunanca|en~İngilizce|eo~Esperanto|es~İspanyolca|et~Estonca|eu~Baskça|fa~Farsça|fi~Fince|fil~Filipince|fr~Fransızca|ga~İrlandaca|gl~Galiçyaca|gu~Güceratça|he~İbranice|hi~Hintçe|hr~Hırvatça|hu~Macarca|hy~Ermenice|id~Endonezce|is~İzlandaca|it~İtalyanca|ja~Japonca|jv~Cava dili|ka~Gürcüce|kk~Kazakça|km~Khmer dili|kn~Kannada dili|ko~Korece|ku~Kürtçe|ky~Kırgızca|la~Latince|lb~Lüksemburgca|lo~Lao dili|lt~Litvanca|lv~Letonca|mg~Malgaşça|mi~Maori dili|mk~Makedonca|ml~Malayalam dili|mn~Moğolca|mr~Marathi dili|ms~Malayca|mt~Maltaca|my~Birman dili|nb~Norveççe Bokmål|ne~Nepalce|nl~Felemenkçe|nn~Norveççe Nynorsk|no~Norveççe|or~Oriya dili|pa~Pencapça|pl~Lehçe|ps~Peştuca|pt~Portekizce|qu~Keçuva dili|ro~Rumence|ru~Rusça|rw~Kinyarwanda|sa~Sanskrit|sd~Sindhi dili|si~Sinhali dili|sk~Slovakça|sl~Slovence|so~Somalice|sq~Arnavutça|sr~Sırpça|su~Sunda dili|sv~İsveççe|sw~Svahili dili|ta~Tamilce|te~Telugu dili|tg~Tacikçe|th~Tayca|tk~Türkmence|tl~Tagalogca|tr~Türkçe|tt~Tatarca|ug~Uygurca|uk~Ukraynaca|ur~Urduca|uz~Özbekçe|vi~Vietnamca|wo~Volofça|xh~Zosa dili|yi~Yidiş|yo~Yorubaca|yue~Kantonca|zh~Çince|zh_Hans~Basitleştirilmiş Çince|zh_Hant~Geleneksel Çince|zu~Zuluca
        cXXX=¤|¤|Bilinmeyen Para Birimi
        Nv=Bilgisayar
        Ns=Latn~Latin|Cyrl~Kiril|Arab~Arap|Hans~Basitleştirilmiş Han|Hant~Geleneksel Han|Jpan~Japon|Kore~Korece|Grek~Yunan|Hebr~İbrani|Deva~Devanagari|Thai~Tay
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let uk = #"""
        n=,| |%|+|-|Е|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        ks=0 тис'.'|00 тис'.'|000 тис'.'|0 млн|00 млн|000 млн|0 млрд|00 млрд|000 млрд|0 трлн|00 трлн|000 трлн
        kl=few~0 тисячі;many~0 тисяч;one~0 тисяча;other~0 тисячі|few~00 тисячі;many~00 тисяч;one~00 тисяча;other~00 тисячі|few~000 тисячі;many~000 тисяч;one~000 тисяча;other~000 тисячі|few~0 мільйони;many~0 мільйонів;one~0 мільйон;other~0 мільйона|few~00 мільйони;many~00 мільйонів;one~00 мільйон;other~00 мільйона|few~000 мільйони;many~000 мільйонів;one~000 мільйон;other~000 мільйона|few~0 мільярди;many~0 мільярдів;one~0 мільярд;other~0 мільярда|few~00 мільярди;many~00 мільярдів;one~00 мільярд;other~00 мільярда|few~000 мільярди;many~000 мільярдів;one~000 мільярд;other~000 мільярда|few~0 трильйони;many~0 трильйонів;one~0 трильйон;other~0 трильйона|few~00 трильйони;many~00 трильйонів;one~00 трильйон;other~00 трильйона|few~000 трильйони;many~000 трильйонів;one~000 трильйон;other~000 трильйона
        Mw=січня|лютого|березня|квітня|травня|червня|липня|серпня|вересня|жовтня|листопада|грудня
        Lw=січень|лютий|березень|квітень|травень|червень|липень|серпень|вересень|жовтень|листопад|грудень
        Ma=січ.|лют.|бер.|квіт.|трав.|черв.|лип.|серп.|вер.|жовт.|лист.|груд.
        Mn=с|л|б|к|т|ч|л|с|в|ж|л|г
        Ln=С|Л|Б|К|Т|Ч|Л|С|В|Ж|Л|Г
        Ew=неділя|понеділок|вівторок|середа|четвер|пʼятниця|субота
        Ea=нд|пн|вт|ср|чт|пт|сб
        En=Н|П|В|С|Ч|П|С
        Es=нд|пн|вт|ср|чт|пт|сб
        Qw=1-й квартал|2-й квартал|3-й квартал|4-й квартал
        Qa=1-й кв.|2-й кв.|3-й кв.|4-й кв.
        Qn=1|2|3|4
        Gw=до нашої ери|нашої ери
        Ga=до н. е.|н. е.
        Gn=до н.е.|н.е.
        Bw=afternoon1~дня|evening1~вечора|morning1~ранку|night1~ночі|noon~дня
        Ba=afternoon1~дня|evening1~вечора|morning1~ранку|night1~ночі|noon~дня
        Bn=afternoon1~дня|evening1~вечора|morning1~ранку|night1~ночі|noon~дня
        cap=1
        aw=дп|пп
        an=дп|пп
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y 'р'.|d MMMM y 'р'.|d MMM y 'р'.|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'о' {0}|{1} 'о' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E, d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~LLL y 'р'. G|GyMMMEd~E, d MMM y 'р'. G|GyMMMd~d MMM y 'р'. G|GyMd~dd-MM-y GGGGG|H~H|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~LL|MEd~E, dd.MM|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, dd.MM.y|yMMM~LLL y 'р'.|yMMMEd~E, d MMM y 'р'.|yMMMM~LLLL y 'р'.|yMMMd~d MMM y 'р'.|yMd~dd.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y 'р'.
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|ера|рік|квартал|місяць|тиждень|день тижня|день|година|хвилина|секунда|часовий пояс
        rwyear=-1~минулого року|0~цього року|1~наступного року|+few~через {0} роки|+many~через {0} років|+one~через {0} рік|+other~через {0} року|-few~{0} роки тому|-many~{0} років тому|-one~{0} рік тому|-other~{0} року тому
        rsyear=-1~торік|0~цьогоріч|1~наст. року|+few~через {0} р.|+many~через {0} р.|+one~через {0} р.|+other~через {0} р.|-few~{0} р. тому|-many~{0} р. тому|-one~{0} р. тому|-other~{0} р. тому
        rnyear=-1~торік|0~цього року|1~наст. р.|+few~за {0} р.|+many~за {0} р.|+one~за {0} р.|+other~за {0} р.|-few~{0} р. тому|-many~{0} р. тому|-one~{0} р. тому|-other~{0} р. тому
        rwmonth=-1~минулого місяця|0~цього місяця|1~наступного місяця|+few~через {0} місяці|+many~через {0} місяців|+one~через {0} місяць|+other~через {0} місяця|-few~{0} місяці тому|-many~{0} місяців тому|-one~{0} місяць тому|-other~{0} місяця тому
        rsmonth=-1~минулого місяця|0~цього місяця|1~наступного місяця|+few~через {0} міс.|+many~через {0} міс.|+one~через {0} міс.|+other~через {0} міс.|-few~{0} міс. тому|-many~{0} міс. тому|-one~{0} міс. тому|-other~{0} міс. тому
        rnmonth=-1~мин. міс.|0~цього міс.|1~наст. міс.|+few~за {0} міс.|+many~за {0} міс.|+one~за {0} міс.|+other~за {0} міс.|-few~{0} міс. тому|-many~{0} міс. тому|-one~{0} міс. тому|-other~{0} міс. тому
        rwweek=-1~минулого тижня|0~цього тижня|1~наступного тижня|+few~через {0} тижні|+many~через {0} тижнів|+one~через {0} тиждень|+other~через {0} тижня|-few~{0} тижні тому|-many~{0} тижнів тому|-one~{0} тиждень тому|-other~{0} тижня тому
        rsweek=-1~мин. тижня|0~цього тижня|1~наст. тижня|+few~через {0} тиж.|+many~через {0} тиж.|+one~через {0} тиж.|+other~через {0} тиж.|-few~{0} тиж. тому|-many~{0} тиж. тому|-one~{0} тиж. тому|-other~{0} тиж. тому
        rnweek=-1~минулого тижня|0~цього тижня|1~наступного тижня|+few~за {0} тиж.|+many~за {0} тиж.|+one~за {0} тиж.|+other~за {0} тиж.|-few~{0} тиж. тому|-many~{0} тиж. тому|-one~{0} тиж. тому|-other~{0} тиж. тому
        rwday=-1~учора|-2~позавчора|0~сьогодні|1~завтра|2~післязавтра|+few~через {0} дні|+many~через {0} днів|+one~через {0} день|+other~через {0} дня|-few~{0} дні тому|-many~{0} днів тому|-one~{0} день тому|-other~{0} дня тому
        rsday=-1~учора|-2~позавчора|0~сьогодні|1~завтра|2~післязавтра|+few~через {0} дн.|+many~через {0} дн.|+one~через {0} дн.|+other~через {0} дн.|-few~{0} дн. тому|-many~{0} дн. тому|-one~{0} дн. тому|-other~{0} дн. тому
        rnday=-1~учора|-2~позавчора|0~сьогодні|1~завтра|2~післязавтра|+few~за {0} дн.|+many~за {0} дн.|+one~за {0} дн.|+other~за {0} дн.|-few~{0} дн. тому|-many~{0} дн. тому|-one~{0} дн. тому|-other~{0} дн. тому
        rwhour=0~цієї години|+few~через {0} години|+many~через {0} годин|+one~через {0} годину|+other~через {0} години|-few~{0} години тому|-many~{0} годин тому|-one~{0} годину тому|-other~{0} години тому
        rshour=0~цієї години|+few~через {0} год|+many~через {0} год|+one~через {0} год|+other~через {0} год|-few~{0} год тому|-many~{0} год тому|-one~{0} год тому|-other~{0} год тому
        rnhour=0~цієї години|+few~за {0} год|+many~за {0} год|+one~за {0} год|+other~за {0} год|-few~{0} год тому|-many~{0} год тому|-one~{0} год тому|-other~{0} год тому
        rwminute=0~цієї хвилини|+few~через {0} хвилини|+many~через {0} хвилин|+one~через {0} хвилину|+other~через {0} хвилини|-few~{0} хвилини тому|-many~{0} хвилин тому|-one~{0} хвилину тому|-other~{0} хвилини тому
        rsminute=0~цієї хвилини|+few~через {0} хв|+many~через {0} хв|+one~через {0} хв|+other~через {0} хв|-few~{0} хв тому|-many~{0} хв тому|-one~{0} хв тому|-other~{0} хв тому
        rnminute=0~цієї хвилини|+few~за {0} хв|+many~за {0} хв|+one~за {0} хв|+other~за {0} хв|-few~{0} хв тому|-many~{0} хв тому|-one~{0} хв тому|-other~{0} хв тому
        rwsecond=0~зараз|+few~через {0} секунди|+many~через {0} секунд|+one~через {0} секунду|+other~через {0} секунди|-few~{0} секунди тому|-many~{0} секунд тому|-one~{0} секунду тому|-other~{0} секунди тому
        rssecond=0~зараз|+few~через {0} с|+many~через {0} с|+one~через {0} с|+other~через {0} с|-few~{0} с тому|-many~{0} с тому|-one~{0} с тому|-other~{0} с тому
        rnsecond=0~зараз|+few~за {0} с|+many~за {0} с|+one~за {0} с|+other~за {0} с|-few~{0} с тому|-many~{0} с тому|-one~{0} с тому|-other~{0} с тому
        rwquarter=-1~минулого кварталу|0~цього кварталу|1~наступного кварталу|+few~через {0} квартали|+many~через {0} кварталів|+one~через {0} квартал|+other~через {0} кварталу|-few~{0} квартали тому|-many~{0} кварталів тому|-one~{0} квартал тому|-other~{0} кварталу тому
        rsquarter=-1~минулого кв.|0~цього кв.|1~наступного кв.|+few~через {0} кв.|+many~через {0} кв.|+one~через {0} кв.|+other~через {0} кв.|-few~{0} кв. тому|-many~{0} кв. тому|-one~{0} кв. тому|-other~{0} кв. тому
        rnquarter=-1~минулого кв.|0~цього кв.|1~наступного кв.|+few~за {0} кв.|+many~за {0} кв.|+one~за {0} кв.|+other~за {0} кв.|-few~{0} кв. тому|-many~{0} кв. тому|-one~{0} кв. тому|-other~{0} кв. тому
        uwyear=few~{0} роки|many~{0} років|one~{0} рік|other~{0} року
        usyear={0} р.
        unyear={0}р
        uwmonth=few~{0} місяці|many~{0} місяців|one~{0} місяць|other~{0} місяця
        usmonth={0} міс.
        unmonth={0}м
        uwweek=few~{0} тижні|many~{0} тижнів|one~{0} тиждень|other~{0} тижня
        usweek={0} тиж.
        unweek={0}т
        uwday=few~{0} дні|many~{0} днів|one~{0} день|other~{0} дня
        usday={0} дн.
        unday={0} д
        uwhour=few~{0} години|many~{0} годин|one~{0} година|other~{0} години
        ushour={0} год
        unhour={0} г
        uwminute=few~{0} хвилини|many~{0} хвилин|one~{0} хвилина|other~{0} хвилини
        usminute={0} хв
        unminute={0} хв
        uwsecond=few~{0} секунди|many~{0} секунд|one~{0} секунда|other~{0} секунди
        ussecond={0} с
        unsecond=few~{0} с|many~{0} с|one~{0} с|other~{0} xс
        uwmillisecond=few~{0} мілісекунди|many~{0} мілісекунд|one~{0} мілісекунда|other~{0} мілісекунди
        usmillisecond={0} мс
        unmillisecond={0}мс
        uwmicrosecond=few~{0} мікросекунди|many~{0} мікросекунд|one~{0} мікросекунда|other~{0} мікросекунди
        usmicrosecond={0} мкс
        unmicrosecond={0}мкс
        uwnanosecond=few~{0} наносекунди|many~{0} наносекунд|one~{0} наносекунда|other~{0} наносекунди
        usnanosecond={0} нс
        unnanosecond={0}нс
        uwbyte=few~{0} байти|many~{0} байтів|one~{0} байт|other~{0} байта
        usbyte={0} Б
        unbyte={0}Б
        uwkilobyte=few~{0} кілобайти|many~{0} кілобайтів|one~{0} кілобайт|other~{0} кілобайта
        uskilobyte={0} кБ
        unkilobyte={0}кБ
        uwmegabyte=few~{0} мегабайти|many~{0} мегабайтів|one~{0} мегабайт|other~{0} мегабайта
        usmegabyte={0} МБ
        unmegabyte={0}МБ
        uwgigabyte=few~{0} гігабайти|many~{0} гігабайтів|one~{0} гігабайт|other~{0} гігабайта
        usgigabyte={0} ГБ
        ungigabyte={0}ГБ
        uwterabyte=few~{0} терабайти|many~{0} терабайтів|one~{0} терабайт|other~{0} терабайта
        usterabyte={0} ТБ
        unterabyte={0}ТБ
        uwpetabyte=few~{0} петабайти|many~{0} петабайтів|one~{0} петабайт|other~{0} петабайта
        uspetabyte={0} ПБ
        unpetabyte={0}ПБ
        law={0} і {1}|{0}, {1}|{0}, {1}|{0} і {1}
        las={0} і {1}|{0}, {1}|{0}, {1}|{0} і {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} або {1}|{0}, {1}|{0}, {1}|{0} або {1}
        los={0} або {1}|{0}, {1}|{0}, {1}|{0} або {1}
        lon={0} або {1}|{0}, {1}|{0}, {1}|{0} або {1}
        luw={0} і {1}|{0}, {1}|{0}, {1}|{0} і {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|долар США|few~долари США;many~доларів США;one~долар США;other~долара США
        cEUR=EUR|€|євро|
        cGBP=GBP|£|англійський фунт|few~англійські фунти;many~англійських фунтів;one~англійський фунт;other~англійського фунта
        cJPY=¥|¥|японська єна|few~японські єни;many~японських єн;one~японська єна;other~японської єни
        cBRL=BRL|R$|бразильський реал|few~бразильські реали;many~бразильських реалів;one~бразильський реал;other~бразильського реала
        cCNY=CNY|¥|китайський юань|few~китайські юані;many~китайських юанів;one~китайський юань;other~китайського юаня
        cINR=INR|₹|індійська рупія|few~індійські рупії;many~індійських рупій;one~індійська рупія;other~індійської рупії
        cCAD=CAD|$|канадський долар|few~канадські долари;many~канадських доларів;one~канадський долар;other~канадського долара
        cAUD=AUD|$|австралійський долар|few~австралійські долари;many~австралійських доларів;one~австралійський долар;other~австралійського долара
        cMXN=MXN|$|мексиканський песо|few~мексиканські песо;many~мексиканських песо;one~мексиканський песо;other~мексиканського песо
        cKRW=KRW|₩|південнокорейський вон|few~південнокорейські вони;many~південнокорейських вонів;one~південнокорейський вон;other~південнокорейського вона
        cCHF=CHF||швейцарський франк|few~швейцарські франки;many~швейцарських франків;one~швейцарський франк;other~швейцарського франка
        cSEK=SEK|kr|шведська крона|few~шведські крони;many~шведських крон;one~шведська крона;other~шведської крони
        cNOK=NOK|kr|норвезька крона|few~норвезькі крони;many~норвезьких крон;one~норвезька крона;other~норвезької крони
        cDKK=DKK|kr|данська крона|few~данські крони;many~данських крон;one~данська крона;other~данської крони
        cPLN=PLN|zł|польський злотий|few~польські злоті;many~польських злотих;one~польський злотий;other~польського злотого
        cCZK=CZK|Kč|чеська крона|few~чеські крони;many~чеських крон;one~чеська крона;other~чеської крони
        cHUF=HUF|Ft|угорський форинт|few~угорські форинти;many~угорських форинтів;one~угорський форинт;other~угорського форинта
        cTRY=TRY|₺|турецька ліра|few~турецькі ліри;many~турецьких лір;one~турецька ліра;other~турецької ліри
        cRUB=RUB|₽|російський рубль|few~російські рублі;many~російських рублів;one~російський рубль;other~російського рубля
        cUAH=₴|₴|українська гривня|few~українські гривні;many~українських гривень;one~українська гривня;other~української гривні
        cILS=ILS|₪|ізраїльський новий шекель|few~ізраїльські нові шекелі;many~ізраїльських нових шекелів;one~ізраїльський новий шекель;other~ізраїльського нового шекеля
        cZAR=ZAR|R|південноафриканський ранд|few~південноафриканські ранди;many~південноафриканських рандів;one~південноафриканський ранд;other~південноафриканського ранда
        cARS=ARS|$|аргентинський песо|few~аргентинські песо;many~аргентинських песо;one~аргентинський песо;other~аргентинського песо
        cCLP=CLP|$|чилійський песо|few~чилійські песо;many~чилійських песо;one~чилійський песо;other~чилійського песо
        cCOP=COP|$|колумбійський песо|few~колумбійські песо;many~колумбійських песо;one~колумбійський песо;other~колумбійського песо
        cPEN=PEN||перуанський новий сол|few~перуанські нові соли;many~перуанських нових солів;one~перуанський новий сол;other~перуанського нового сола
        cNZD=NZD|$|новозеландський долар|few~новозеландські долари;many~новозеландських доларів;one~новозеландський долар;other~новозеландського долара
        cHKD=HKD|$|гонконгський долар|few~гонконгські долари;many~гонконгських доларів;one~гонконгський долар;other~гонконгського долара
        cSGD=SGD|$|сінгапурський долар|few~сінгапурські долари;many~сінгапурських доларів;one~сінгапурський долар;other~сінгапурського долара
        cTWD=TWD|$|новий тайванський долар|few~нові тайванські долари;many~нових тайванських доларів;one~новий тайванський долар;other~нового тайванського долара
        cTHB=THB|฿|таїландський бат|few~таїландські бати;many~таїландських батів;one~таїландський бат;other~таїландського бата
        cIDR=IDR|Rp|індонезійська рупія|few~індонезійські рупії;many~індонезійських рупій;one~індонезійська рупія;other~індонезійські рупії
        cMYR=MYR|RM|малайзійський рингіт|few~малайзійські рингіти;many~малайзійських рингітів;one~малайзійський рингіт;other~малайзійського рингіта
        cPHP=PHP|₱|філіппінський песо|few~філіппінські песо;many~філіппінських песо;one~філіппінський песо;other~філіппінського песо
        cVND=VND|₫|вʼєтнамський донг|few~вʼєтнамські донги;many~вʼєтнамських донгів;one~вʼєтнамський донг;other~вʼєтнамського донга
        cSAR=SAR||саудівський ріал|few~саудівські ріали;many~саудівських ріалів;one~саудівський ріал;other~саудівського ріала
        cAED=AED||дирхам ОАЕ|few~дирхами ОАЕ;many~дирхамів ОАЕ;one~дирхам ОАЕ;other~дирхама ОАЕ
        cEGP=EGP|E£|єгипетський фунт|few~єгипетські фунти;many~єгипетських фунтів;one~єгипетський фунт;other~єгипетського фунта
        cNGN=NGN|₦|нігерійська найра|few~нігерійські найри;many~нігерійських найр;one~нігерійська найра;other~нігерійської найри
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|час: {0}|час: {0}, стандартний|час: {0}, літній
        zAmerica_Eastern=за північноамериканським східним часом|за північноамериканським східним стандартним часом|за північноамериканським східним літнім часом|||
        zAmerica_Central=за північноамериканським центральним часом|за північноамериканським центральним стандартним часом|за північноамериканським центральним літнім часом|||
        zAmerica_Mountain=за північноамериканським гірським часом|за північноамериканським гірським стандартним часом|за північноамериканським гірським літнім часом|||
        zAmerica_Pacific=за північноамериканським тихоокеанським часом|за північноамериканським тихоокеанським стандартним часом|за північноамериканським тихоокеанським літнім часом|||
        zAlaska=за часом на Алясці|за стандартним часом на Алясці|за літнім часом на Алясці|||
        zHawaii_Aleutian=за гавайсько-алеутським часом|за стандартним гавайсько-алеутським часом|за літнім гавайсько-алеутським часом|||
        zAtlantic=за атлантичним часом|за атлантичним стандартним часом|за атлантичним літнім часом|||
        zBrasilia=за бразильським часом|за стандартним бразильським часом|за літнім бразильським часом|||
        zArgentina=за аргентинським часом|за стандартним аргентинським часом|за літнім аргентинським часом|||
        zChile=за чилійським часом|за стандартним чилійським часом|за літнім чилійським часом|||
        zColombia=за колумбійським часом|за стандартним колумбійським часом|за літнім колумбійським часом|||
        zGMT=|за Гринвічем||||
        zEurope_Western=за західноєвропейським часом|за західноєвропейським стандартним часом|за західноєвропейським літнім часом|||
        zEurope_Central=за центральноєвропейським часом|за центральноєвропейським стандартним часом|за центральноєвропейським літнім часом|||
        zEurope_Eastern=за східноєвропейським часом|за східноєвропейським стандартним часом|за східноєвропейським літнім часом|||
        zMoscow=за московським часом|за московським стандартним часом|за московським літнім часом|||
        zIsrael=за ізраїльським часом|за ізраїльським стандартним часом|за ізраїльським літнім часом|||
        zGulf=|за часом Перської затоки||||
        zIndia=|за індійським стандартним часом||||
        zPakistan=за часом у Пакистані|за стандартним часом у Пакистані|за літнім часом у Пакистані|||
        zIndochina=|за часом в Індокитаї||||
        zChina=за китайським часом|за китайським стандартним часом|за китайським літнім часом|||
        zHong_Kong=за часом у Гонконзі|за стандартним часом у Гонконзі|за літнім часом у Гонконзі|||
        zSingapore=|за часом у Сінгапурі||||
        zJapan=за японським часом|за японським стандартним часом|за японським літнім часом|||
        zKorea=за корейським часом|за корейським стандартним часом|за корейським літнім часом|||
        zAustralia_Western=за західноавстралійським часом|за стандартним західноавстралійським часом|за літнім західноавстралійським часом|||
        zAustralia_Central=за центральноавстралійським часом|за стандартним центральноавстралійським часом|за літнім центральноавстралійським часом|||
        zAustralia_Eastern=за східноавстралійським часом|за стандартним східноавстралійським часом|за літнім східноавстралійським часом|||
        zLord_Howe=за часом на острові Лорд-Хау|за стандартним часом на острові Лорд-Хау|за літнім часом на острові Лорд-Хау|||
        zNew_Zealand=за часом у Новій Зеландії|за стандартним часом у Новій Зеландії|за літнім часом у Новій Зеландії|||
        zAfrica_Southern=|за південноафриканським часом||||
        zAfrica_Western=за західноафриканським часом|за західноафриканським стандартним часом|за західноафриканським літнім часом|||
        zAfrica_Eastern=|за східноафриканським часом||||
        zOwn=за всесвітнім координованим часом|за літнім часом у Великій Британії|за літнім часом в Ірландії|
        Nl=aa~афарська|af~африкаанс|am~амхарська|ar~арабська|as~асамська|az~азербайджанська|be~білоруська|bg~болгарська|bn~бенгальська|bo~тибетська|bs~боснійська|ca~каталонська|cs~чеська|cy~валлійська|da~данська|de~німецька|el~грецька|en~англійська|eo~есперанто|es~іспанська|et~естонська|eu~баскська|fa~перська|fi~фінська|fil~філіппінська|fr~французька|ga~ірландська|gl~галісійська|gu~гуджараті|he~іврит|hi~гінді|hr~хорватська|hu~угорська|hy~вірменська|id~індонезійська|is~ісландська|it~італійська|ja~японська|jv~яванська|ka~грузинська|kk~казахська|km~кхмерська|kn~каннада|ko~корейська|ku~курдська|ky~киргизька|la~латинська|lb~люксембурзька|lo~лаоська|lt~литовська|lv~латиська|mg~малагасійська|mi~маорі|mk~македонська|ml~малаялам|mn~монгольська|mr~маратхі|ms~малайська|mt~мальтійська|my~бірманська|nb~норвезька (букмол)|ne~непальська|nl~нідерландська|nn~норвезька (нюношк)|no~норвезька|or~одія|pa~панджабі|pl~польська|ps~пушту|pt~португальська|qu~кечуа|ro~румунська|ru~російська|rw~кіньяруанда|sa~санскрит|sd~синдхі|si~сингальська|sk~словацька|sl~словенська|so~сомалі|sq~албанська|sr~сербська|su~сунданська|sv~шведська|sw~суахілі|ta~тамільська|te~телугу|tg~таджицька|th~тайська|tk~туркменська|tl~тагальська|tr~турецька|tt~татарська|ug~уйгурська|uk~українська|ur~урду|uz~узбецька|vi~вʼєтнамська|wo~волоф|xh~кхоса|yi~їдиш|yo~йоруба|yue~кантонська|zh~китайська|zh_Hans~китайська (спрощене письмо)|zh_Hant~китайська (традиційне письмо)|zu~зулуська
        cXXX=¤|¤|невідома грошова одиниця
        Nv=Компʼютерний
        Ns=Latn~латиниця|Cyrl~кирилиця|Arab~арабиця|Hans~китайська спрощена|Hant~китайська традиційна|Jpan~японська|Kore~корейська|Grek~грецька|Hebr~іврит|Deva~деванагарі|Thai~тайська
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|„|“
        """#
    private static let ru = #"""
        n=,| |%|+|-|E|∞|не число|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        ks=0 тыс'.'|00 тыс'.'|000 тыс'.'|0 млн|00 млн|000 млн|0 млрд|00 млрд|000 млрд|0 трлн|00 трлн|000 трлн
        kl=few~0 тысячи;many~0 тысяч;one~0 тысяча;other~0 тысячи|few~00 тысячи;many~00 тысяч;one~00 тысяча;other~00 тысячи|few~000 тысячи;many~000 тысяч;one~000 тысяча;other~000 тысячи|few~0 миллиона;many~0 миллионов;one~0 миллион;other~0 миллиона|few~00 миллиона;many~00 миллионов;one~00 миллион;other~00 миллиона|few~000 миллиона;many~000 миллионов;one~000 миллион;other~000 миллиона|few~0 миллиарда;many~0 миллиардов;one~0 миллиард;other~0 миллиарда|few~00 миллиарда;many~00 миллиардов;one~00 миллиард;other~00 миллиарда|few~000 миллиарда;many~000 миллиардов;one~000 миллиард;other~000 миллиарда|few~0 триллиона;many~0 триллионов;one~0 триллион;other~0 триллиона|few~00 триллиона;many~00 триллионов;one~00 триллион;other~00 триллиона|few~000 триллиона;many~000 триллионов;one~000 триллион;other~000 триллиона
        Mw=января|февраля|марта|апреля|мая|июня|июля|августа|сентября|октября|ноября|декабря
        Lw=январь|февраль|март|апрель|май|июнь|июль|август|сентябрь|октябрь|ноябрь|декабрь
        Ma=янв.|февр.|марта|апр.|мая|июня|июля|авг.|сент.|окт.|нояб.|дек.
        La=янв.|февр.|март|апр.|май|июнь|июль|авг.|сент.|окт.|нояб.|дек.
        Mn=Я|Ф|М|А|М|И|И|А|С|О|Н|Д
        Ew=воскресенье|понедельник|вторник|среда|четверг|пятница|суббота
        Ea=Вс|Пн|Вт|Ср|Чт|Пт|Сб
        En=Вс|Пн|Вт|Ср|Чт|Пт|Сб
        cn=В|П|В|С|Ч|П|С
        Es=Вс|Пн|Вт|Ср|Чт|Пт|Сб
        Qw=1-й квартал|2-й квартал|3-й квартал|4-й квартал
        Qa=1-й кв.|2-й кв.|3-й кв.|4-й кв.
        Qn=1|2|3|4
        Gw=до Рождества Христова|от Рождества Христова
        Ga=до н. э.|н. э.
        Gn=до н.э.|н.э.
        Bw=afternoon1~дня|evening1~вечера|morning1~утра|night1~ночи|noon~полдень
        Ba=afternoon1~дня|evening1~вечера|morning1~утра|night1~ночи|noon~полд.
        Bn=afternoon1~дня|evening1~веч.|morning1~утра|night1~ночи|noon~полд.
        cap=1
        aw=AM|PM
        an=AM|PM
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y 'г'.|d MMMM y 'г'.|d MMM y 'г'.|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'в' {0}|{1} 'в' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~ccc, h:mm B|EBhms~ccc, h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~ccc, d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y 'г'. G|GyMMM~LLL y 'г'. G|GyMMMEd~E, d MMM y 'г'. G|GyMMMd~d MMM y 'г'. G|GyMd~dd.MM.y GGGGG|H~H|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM|MMM~LLL|MMMEd~ccc, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd.MM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~ccc, dd.MM.y 'г'.|yMM~MM.y|yMMM~LLL y 'г'.|yMMMEd~E, d MMM y 'г'.|yMMMM~LLLL y 'г'.|yMMMd~d MMM y 'г'.|yMd~dd.MM.y|yQQQ~QQQ y 'г'.|yQQQQ~QQQQ y 'г'.
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|эра|год|квартал|месяц|неделя|день недели|день|час|минута|секунда|часовой пояс
        rwyear=-1~в прошлом году|0~в этом году|1~в следующем году|+few~через {0} года|+many~через {0} лет|+one~через {0} год|+other~через {0} года|-few~{0} года назад|-many~{0} лет назад|-one~{0} год назад|-other~{0} года назад
        rsyear=-1~в прошлом г.|0~в этом г.|1~в след. г.|+few~через {0} г.|+many~через {0} л.|+one~через {0} г.|+other~через {0} г.|-few~{0} г. назад|-many~{0} л. назад|-one~{0} г. назад|-other~{0} г. назад
        rnyear=-1~в пр. г.|0~в эт. г.|1~в сл. г.|+few~+{0} г.|+many~+{0} л.|+one~+{0} г.|+other~+{0} г.|-few~-{0} г.|-many~-{0} л.|-one~-{0} г.|-other~-{0} г.
        rwmonth=-1~в прошлом месяце|0~в этом месяце|1~в следующем месяце|+few~через {0} месяца|+many~через {0} месяцев|+one~через {0} месяц|+other~через {0} месяца|-few~{0} месяца назад|-many~{0} месяцев назад|-one~{0} месяц назад|-other~{0} месяца назад
        rsmonth=-1~в прошлом мес.|0~в этом мес.|1~в следующем мес.|+few~через {0} мес.|+many~через {0} мес.|+one~через {0} мес.|+other~через {0} мес.|-few~{0} мес. назад|-many~{0} мес. назад|-one~{0} мес. назад|-other~{0} мес. назад
        rnmonth=-1~в пр. мес.|0~в эт. мес.|1~в след. мес.|+few~+{0} мес.|+many~+{0} мес.|+one~+{0} мес.|+other~+{0} мес.|-few~-{0} мес.|-many~-{0} мес.|-one~-{0} мес.|-other~-{0} мес.
        rwweek=-1~на прошлой неделе|0~на этой неделе|1~на следующей неделе|+few~через {0} недели|+many~через {0} недель|+one~через {0} неделю|+other~через {0} недели|-few~{0} недели назад|-many~{0} недель назад|-one~{0} неделю назад|-other~{0} недели назад
        rsweek=-1~на прошлой нед.|0~на этой нед.|1~на следующей нед.|+few~через {0} нед.|+many~через {0} нед.|+one~через {0} нед.|+other~через {0} нед.|-few~{0} нед. назад|-many~{0} нед. назад|-one~{0} нед. назад|-other~{0} нед. назад
        rnweek=-1~на пр. нед.|0~на эт. нед.|1~на след. нед.|+few~+{0} нед.|+many~+{0} нед.|+one~+{0} нед.|+other~+{0} нед.|-few~-{0} нед.|-many~-{0} нед.|-one~-{0} нед.|-other~-{0} нед.
        rwday=-1~вчера|-2~позавчера|0~сегодня|1~завтра|2~послезавтра|+few~через {0} дня|+many~через {0} дней|+one~через {0} день|+other~через {0} дня|-few~{0} дня назад|-many~{0} дней назад|-one~{0} день назад|-other~{0} дня назад
        rsday=-1~вчера|-2~позавчера|0~сегодня|1~завтра|2~послезавтра|+few~через {0} дн.|+many~через {0} дн.|+one~через {0} дн.|+other~через {0} дн.|-few~{0} дн. назад|-many~{0} дн. назад|-one~{0} дн. назад|-other~{0} дн. назад
        rnday=-1~вчера|-2~позавчера|0~сегодня|1~завтра|2~послезавтра|+few~+{0} дн|+many~+{0} дн|+one~+{0} дн|+other~+{0} дн|-few~-{0} дн|-many~-{0} дн|-one~-{0} дн|-other~-{0} дн
        rwhour=0~в этот час|+few~через {0} часа|+many~через {0} часов|+one~через {0} час|+other~через {0} часа|-few~{0} часа назад|-many~{0} часов назад|-one~{0} час назад|-other~{0} часа назад
        rshour=0~в этот час|+few~через {0} ч|+many~через {0} ч|+one~через {0} ч|+other~через {0} ч|-few~{0} ч назад|-many~{0} ч назад|-one~{0} ч назад|-other~{0} ч назад
        rnhour=0~в этот час|+few~+{0} ч|+many~+{0} ч|+one~+{0} ч|+other~+{0} ч|-few~-{0} ч|-many~-{0} ч|-one~-{0} ч|-other~-{0} ч
        rwminute=0~в эту минуту|+few~через {0} минуты|+many~через {0} минут|+one~через {0} минуту|+other~через {0} минуты|-few~{0} минуты назад|-many~{0} минут назад|-one~{0} минуту назад|-other~{0} минуты назад
        rsminute=0~в эту минуту|+few~через {0} мин.|+many~через {0} мин.|+one~через {0} мин.|+other~через {0} мин.|-few~{0} мин. назад|-many~{0} мин. назад|-one~{0} мин. назад|-other~{0} мин. назад
        rnminute=0~в эту минуту|+few~+{0} мин|+many~+{0} мин|+one~+{0} мин|+other~+{0} мин|-few~-{0} мин|-many~-{0} мин|-one~-{0} мин|-other~-{0} мин
        rwsecond=0~сейчас|+few~через {0} секунды|+many~через {0} секунд|+one~через {0} секунду|+other~через {0} секунды|-few~{0} секунды назад|-many~{0} секунд назад|-one~{0} секунду назад|-other~{0} секунды назад
        rssecond=0~сейчас|+few~через {0} сек.|+many~через {0} сек.|+one~через {0} сек.|+other~через {0} сек.|-few~{0} сек. назад|-many~{0} сек. назад|-one~{0} сек. назад|-other~{0} сек. назад
        rnsecond=0~сейчас|+few~+{0} с|+many~+{0} с|+one~+{0} с|+other~+{0} с|-few~-{0} с|-many~-{0} с|-one~-{0} с|-other~-{0} с
        rwquarter=-1~в прошлом квартале|0~в текущем квартале|1~в следующем квартале|+few~через {0} квартала|+many~через {0} кварталов|+one~через {0} квартал|+other~через {0} квартала|-few~{0} квартала назад|-many~{0} кварталов назад|-one~{0} квартал назад|-other~{0} квартала назад
        rsquarter=-1~последний кв.|0~текущий кв.|1~следующий кв.|+few~через {0} кв.|+many~через {0} кв.|+one~через {0} кв.|+other~через {0} кв.|-few~{0} кв. назад|-many~{0} кв. назад|-one~{0} кв. назад|-other~{0} кв. назад
        rnquarter=-1~посл. кв.|0~тек. кв.|1~след. кв.|+few~+{0} кв.|+many~+{0} кв.|+one~+{0} кв.|+other~+{0} кв.|-few~-{0} кв.|-many~-{0} кв.|-one~-{0} кв.|-other~-{0} кв.
        uwyear=few~{0} года|many~{0} лет|one~{0} год|other~{0} года
        usyear=few~{0} г.|many~{0} л.|one~{0} г.|other~{0} г.
        unyear=few~{0} г.|many~{0} л.|one~{0} г.|other~{0} г.
        uwmonth=few~{0} месяца|many~{0} месяцев|one~{0} месяц|other~{0} месяца
        usmonth={0} мес
        unmonth={0} м.
        uwweek=few~{0} недели|many~{0} недель|one~{0} неделя|other~{0} недели
        usweek={0} нед
        unweek={0} н.
        uwday=few~{0} дня|many~{0} дней|one~{0} день|other~{0} дня
        usday={0} дн
        unday={0} д.
        uwhour=few~{0} часа|many~{0} часов|one~{0} час|other~{0} часа
        ushour={0} ч
        unhour={0} ч
        uwminute=few~{0} минуты|many~{0} минут|one~{0} минута|other~{0} минуты
        usminute={0} мин
        unminute={0} мин
        uwsecond=few~{0} секунды|many~{0} секунд|one~{0} секунда|other~{0} секунды
        ussecond={0} с
        unsecond={0} с
        uwmillisecond=few~{0} миллисекунды|many~{0} миллисекунд|one~{0} миллисекунда|other~{0} миллисекунды
        usmillisecond={0} мс
        unmillisecond={0} мс
        uwmicrosecond=few~{0} микросекунды|many~{0} микросекунд|one~{0} микросекунда|other~{0} микросекунды
        usmicrosecond={0} мкс
        unmicrosecond={0} мкс
        uwnanosecond=few~{0} наносекунды|many~{0} наносекунд|one~{0} наносекунда|other~{0} наносекунды
        usnanosecond={0} нс
        unnanosecond={0} нс
        uwbyte=few~{0} байта|many~{0} байт|one~{0} байт|other~{0} байта
        usbyte={0} Б
        unbyte={0} Б
        uwkilobyte=few~{0} килобайта|many~{0} килобайт|one~{0} килобайт|other~{0} килобайта
        uskilobyte={0} кБ
        unkilobyte={0} кБ
        uwmegabyte=few~{0} мегабайта|many~{0} мегабайт|one~{0} мегабайт|other~{0} мегабайта
        usmegabyte={0} МБ
        unmegabyte={0} МБ
        uwgigabyte=few~{0} гигабайта|many~{0} гигабайт|one~{0} гигабайт|other~{0} гигабайта
        usgigabyte={0} ГБ
        ungigabyte={0} ГБ
        uwterabyte=few~{0} терабайта|many~{0} терабайт|one~{0} терабайт|other~{0} терабайта
        usterabyte={0} ТБ
        unterabyte={0} ТБ
        uwpetabyte=few~{0} петабайта|many~{0} петабайт|one~{0} петабайт|other~{0} петабайта
        uspetabyte={0} ПБ
        unpetabyte={0} ПБ
        law={0} и {1}|{0}, {1}|{0}, {1}|{0} и {1}
        las={0} и {1}|{0}, {1}|{0}, {1}|{0} и {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} или {1}|{0}, {1}|{0}, {1}|{0} или {1}
        los={0} или {1}|{0}, {1}|{0}, {1}|{0} или {1}
        lon={0} или {1}|{0}, {1}|{0}, {1}|{0} или {1}
        luw={0} {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0} {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|доллар США|few~доллара США;many~долларов США;one~доллар США;other~доллара США
        cEUR=€|€|евро|
        cGBP=£|£|британский фунт стерлингов|few~британских фунта стерлингов;many~британских фунтов стерлингов;one~британский фунт стерлингов;other~британского фунта стерлингов
        cJPY=¥|¥|японская иена|few~японские иены;many~японских иен;one~японская иена;other~японской иены
        cBRL=R$|R$|бразильский реал|few~бразильских реала;many~бразильских реалов;one~бразильский реал;other~бразильского реала
        cCNY=CN¥|¥|китайский юань|few~китайских юаня;many~китайских юаней;one~китайский юань;other~китайского юаня
        cINR=₹|₹|индийская рупия|few~индийские рупии;many~индийских рупий;one~индийская рупия;other~индийской рупии
        cCAD=CA$|$|канадский доллар|few~канадских доллара;many~канадских долларов;one~канадский доллар;other~канадского доллара
        cAUD=A$|$|австралийский доллар|few~австралийских доллара;many~австралийских долларов;one~австралийский доллар;other~австралийского доллара
        cMXN=MX$|$|мексиканский песо|few~мексиканских песо;many~мексиканских песо;one~мексиканский песо;other~мексиканского песо
        cKRW=₩|₩|южнокорейская вона|few~южнокорейские воны;many~южнокорейских вон;one~южнокорейская вона;other~южнокорейской воны
        cCHF=CHF||швейцарский франк|few~швейцарских франка;many~швейцарских франков;one~швейцарский франк;other~швейцарского франка
        cSEK=SEK|kr|шведская крона|few~шведские кроны;many~шведских крон;one~шведская крона;other~шведской кроны
        cNOK=NOK|kr|норвежская крона|few~норвежские кроны;many~норвежских крон;one~норвежская крона;other~норвежской кроны
        cDKK=DKK|kr|датская крона|few~датские кроны;many~датских крон;one~датская крона;other~датской кроны
        cPLN=PLN|zł|польский злотый|few~польских злотых;many~польских злотых;one~польский злотый;other~польского злотого
        cCZK=CZK|Kč|чешская крона|few~чешские кроны;many~чешских крон;one~чешская крона;other~чешской кроны
        cHUF=HUF|Ft|венгерский форинт|few~венгерских форинта;many~венгерских форинтов;one~венгерский форинт;other~венгерского форинта
        cTRY=TRY|₺|турецкая лира|few~турецкие лиры;many~турецких лир;one~турецкая лира;other~турецкой лиры
        cRUB=₽|₽|российский рубль|few~российских рубля;many~российских рублей;one~российский рубль;other~российского рубля
        cUAH=₴|₴|украинская гривна|few~украинские гривны;many~украинских гривен;one~украинская гривна;other~украинской гривны
        cILS=₪|₪|новый израильский шекель|few~новых израильских шекеля;many~новых израильских шекелей;one~новый израильский шекель;other~нового израильского шекеля
        cZAR=ZAR|R|южноафриканский рэнд|few~южноафриканских рэнда;many~южноафриканских рэндов;one~южноафриканский рэнд;other~южноафриканского рэнда
        cARS=ARS|$|аргентинский песо|few~аргентинских песо;many~аргентинских песо;one~аргентинский песо;other~аргентинского песо
        cCLP=CLP|$|чилийский песо|few~чилийских песо;many~чилийских песо;one~чилийский песо;other~чилийского песо
        cCOP=COP|$|колумбийский песо|few~колумбийских песо;many~колумбийских песо;one~колумбийский песо;other~колумбийского песо
        cPEN=PEN||перуанский соль|few~перуанских соля;many~перуанских солей;one~перуанский соль;other~перуанского соля
        cNZD=NZ$|$|новозеландский доллар|few~новозеландских доллара;many~новозеландских долларов;one~новозеландский доллар;other~новозеландского доллара
        cHKD=HK$|$|гонконгский доллар|few~гонконгских доллара;many~гонконгских долларов;one~гонконгский доллар;other~гонконгского доллара
        cSGD=SGD|$|сингапурский доллар|few~сингапурских доллара;many~сингапурских долларов;one~сингапурский доллар;other~сингапурского доллара
        cTWD=NT$|NT$|новый тайваньский доллар|few~новых тайваньских доллара;many~новых тайваньских долларов;one~новый тайваньский доллар;other~нового тайваньского доллара
        cTHB=฿|฿|таиландский бат|few~таиландских бата;many~таиландских батов;one~таиландский бат;other~таиландского бата
        cIDR=IDR|Rp|индонезийская рупия|few~индонезийские рупии;many~индонезийских рупий;one~индонезийская рупия;other~индонезийской рупии
        cMYR=MYR|RM|малайзийский ринггит|few~малайзийских ринггита;many~малайзийских ринггитов;one~малайзийский ринггит;other~малайзийского ринггита
        cPHP=PHP|₱|филиппинский песо|few~филиппинских песо;many~филиппинских песо;one~филиппинский песо;other~филиппинского песо
        cVND=₫|₫|вьетнамский донг|few~вьетнамских донга;many~вьетнамских донгов;one~вьетнамский донг;other~вьетнамского донга
        cSAR=SAR||саудовский риял|few~саудовских рияла;many~саудовских риялов;one~саудовский риял;other~саудовского рияла
        cAED=AED||дирхам ОАЭ|few~дирхама ОАЭ;many~дирхамов ОАЭ;one~дирхам ОАЭ;other~дирхама ОАЭ
        cEGP=EGP|E£|египетский фунт|few~египетских фунта;many~египетских фунтов;one~египетский фунт;other~египетского фунта
        cNGN=NGN|₦|нигерийская найра|few~нигерийские найры;many~нигерийских найр;one~нигерийская найра;other~нигерийской найры
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}|{0}, стандартное время|{0}, летнее время
        zAmerica_Eastern=Восточная Америка|Восточная Америка, стандартное время|Восточная Америка, летнее время|||
        zAmerica_Central=Центральная Америка|Центральная Америка, стандартное время|Центральная Америка, летнее время|||
        zAmerica_Mountain=Горное время (США)|Горное стандартное время (США)|Горное летнее время (США)|||
        zAmerica_Pacific=Тихоокеанское время|Тихоокеанское стандартное время|Тихоокеанское летнее время|||
        zAlaska=Аляска|Аляска, стандартное время|Аляска, летнее время|||
        zHawaii_Aleutian=Гавайско-алеутское время|Гавайско-алеутское стандартное время|Гавайско-алеутское летнее время|||
        zAtlantic=Атлантическое время|Атлантическое стандартное время|Атлантическое летнее время|||
        zBrasilia=Бразилия|Бразилия, стандартное время|Бразилия, летнее время|||
        zArgentina=Аргентина|Аргентина, стандартное время|Аргентина, летнее время|||
        zChile=Чили|Чили, стандартное время|Чили, летнее время|||
        zColombia=Колумбия|Колумбия, стандартное время|Колумбия, летнее время|||
        zGMT=|Среднее по Гринвичу, стандартное время||||
        zEurope_Western=Западная Европа|Западная Европа, стандартное время|Западная Европа, летнее время|||
        zEurope_Central=Центральная Европа|Центральная Европа, стандартное время|Центральная Европа, летнее время|||
        zEurope_Eastern=Восточная Европа|Восточная Европа, стандартное время|Восточная Европа, летнее время|||
        zMoscow=Москва|Москва, стандартное время|Москва, летнее время|||
        zIsrael=Израиль|Израиль, стандартное время|Израиль, летнее время|||
        zGulf=|Персидский залив||||
        zIndia=|Индия, стандартное время||||
        zPakistan=Пакистан|Пакистан, стандартное время|Пакистан, летнее время|||
        zIndochina=|Индокитай, стандартное время||||
        zChina=Китай|Китай, стандартное время|Китай, летнее время|||
        zHong_Kong=Гонконг|Гонконг, стандартное время|Гонконг, летнее время|||
        zSingapore=|Сингапур||||
        zJapan=Япония|Япония, стандартное время|Япония, летнее время|||
        zKorea=Корея|Корея, стандартное время|Корея, летнее время|||
        zAustralia_Western=Западная Австралия|Западная Австралия, стандартное время|Западная Австралия, летнее время|||
        zAustralia_Central=Центральная Австралия|Центральная Австралия, стандартное время|Центральная Австралия, летнее время|||
        zAustralia_Eastern=Восточная Австралия|Восточная Австралия, стандартное время|Восточная Австралия, летнее время|||
        zLord_Howe=Лорд-Хау|Лорд-Хау, стандартное время|Лорд-Хау, летнее время|||
        zNew_Zealand=Новая Зеландия|Новая Зеландия, стандартное время|Новая Зеландия, летнее время|||
        zAfrica_Southern=|Южная Африка||||
        zAfrica_Western=Западная Африка|Западная Африка, стандартное время|Западная Африка, летнее время|||
        zAfrica_Eastern=|Восточная Африка||||
        zOwn=Всемирное координированное время|Великобритания, летнее время|Ирландия, стандартное время|
        Nl=aa~афарский|af~африкаанс|am~амхарский|ar~арабский|as~ассамский|az~азербайджанский|be~белорусский|bg~болгарский|bn~бенгальский|bo~тибетский|bs~боснийский|ca~каталанский|cs~чешский|cy~валлийский|da~датский|de~немецкий|el~греческий|en~английский|eo~эсперанто|es~испанский|et~эстонский|eu~баскский|fa~персидский|fi~финский|fil~филиппинский|fr~французский|ga~ирландский|gl~галисийский|gu~гуджарати|he~иврит|hi~хинди|hr~хорватский|hu~венгерский|hy~армянский|id~индонезийский|is~исландский|it~итальянский|ja~японский|jv~яванский|ka~грузинский|kk~казахский|km~кхмерский|kn~каннада|ko~корейский|ku~курдский|ky~киргизский|la~латинский|lb~люксембургский|lo~лаосский|lt~литовский|lv~латышский|mg~малагасийский|mi~маори|mk~македонский|ml~малаялам|mn~монгольский|mr~маратхи|ms~малайский|mt~мальтийский|my~бирманский|nb~норвежский букмол|ne~непальский|nl~нидерландский|nn~нюнорск|no~норвежский|or~ория|pa~панджаби|pl~польский|ps~пушту|pt~португальский|qu~кечуа|ro~румынский|ru~русский|rw~киньяруанда|sa~санскрит|sd~синдхи|si~сингальский|sk~словацкий|sl~словенский|so~сомали|sq~албанский|sr~сербский|su~сунданский|sv~шведский|sw~суахили|ta~тамильский|te~телугу|tg~таджикский|th~тайский|tk~туркменский|tl~тагалог|tr~турецкий|tt~татарский|ug~уйгурский|uk~украинский|ur~урду|uz~узбекский|vi~вьетнамский|wo~волоф|xh~коса|yi~идиш|yo~йоруба|yue~кантонский|zh~китайский|zh_Hans~китайский (упрощенный)|zh_Hant~китайский (традиционный)|zu~зулу
        cXXX=¤|¤|неизвестная валюта
        Nv=Компьютерный
        Ns=Latn~латиница|Cyrl~кириллица|Arab~арабица|Hans~упрощенная китайская|Hant~традиционная китайская|Jpan~японская|Kore~корейская|Grek~греческая|Hebr~еврейская|Deva~деванагари|Thai~тайская
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|„|“
        """#
    private static let el = #"""
        n=,|.|%|+|-|e|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        ks=0 χιλ'.'|00 χιλ'.'|000 χιλ'.'|0 εκ'.'|00 εκ'.'|000 εκ'.'|0 δισ'.'|00 δισ'.'|000 δισ'.'|0 τρισ'.'|00 τρισ'.'|000 τρισ'.'
        kl=one~0 χιλιάδα;other~0 χιλιάδες|00 χιλιάδες|000 χιλιάδες|one~0 εκατομμύριο;other~0 εκατομμύρια|00 εκατομμύρια|000 εκατομμύρια|one~0 δισεκατομμύριο;other~0 δισεκατομμύρια|00 δισεκατομμύρια|000 δισεκατομμύρια|one~0 τρισεκατομμύριο;other~0 τρισεκατομμύρια|00 τρισεκατομμύρια|000 τρισεκατομμύρια
        Mw=Ιανουαρίου|Φεβρουαρίου|Μαρτίου|Απριλίου|Μαΐου|Ιουνίου|Ιουλίου|Αυγούστου|Σεπτεμβρίου|Οκτωβρίου|Νοεμβρίου|Δεκεμβρίου
        Lw=Ιανουάριος|Φεβρουάριος|Μάρτιος|Απρίλιος|Μάιος|Ιούνιος|Ιούλιος|Αύγουστος|Σεπτέμβριος|Οκτώβριος|Νοέμβριος|Δεκέμβριος
        Ma=Ιαν|Φεβ|Μαρ|Απρ|Μαΐ|Ιουν|Ιουλ|Αυγ|Σεπ|Οκτ|Νοε|Δεκ
        La=Ιαν|Φεβ|Μάρ|Απρ|Μάι|Ιούν|Ιούλ|Αύγ|Σεπ|Οκτ|Νοέ|Δεκ
        Mn=Ι|Φ|Μ|Α|Μ|Ι|Ι|Α|Σ|Ο|Ν|Δ
        Ew=Κυριακή|Δευτέρα|Τρίτη|Τετάρτη|Πέμπτη|Παρασκευή|Σάββατο
        Ea=Κυρ|Δευ|Τρί|Τετ|Πέμ|Παρ|Σάβ
        En=Κ|Δ|Τ|Τ|Π|Π|Σ
        Es=Κυ|Δε|Τρ|Τε|Πέ|Πα|Σά
        Qw=1ο τρίμηνο|2ο τρίμηνο|3ο τρίμηνο|4ο τρίμηνο
        Qa=Τ1|Τ2|Τ3|Τ4
        Qn=1|2|3|4
        Gw=προ Χριστού|μετά Χριστόν
        Ga=π.Χ.|μ.Χ.
        Gn=π.Χ.|μ.Χ.
        Bw=afternoon1~το μεσημέρι|evening1~το απόγευμα|morning1~το πρωί|night1~το βράδυ
        Ba=afternoon1~μεσημ.|evening1~απόγ.|morning1~πρωί|night1~βράδυ
        cap=1
        aw=πμ|μμ
        an=πμ|μμ
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|d/M/yy|{1}, {0}|{1} - {0}|{1} - {0}|{1}, {0}|{1}, {0}
        Dt={1} στις {0}|{1} στις {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~LLL y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E d MMM|MMMMEd~E d MMMM|MMMMd~d MMMM|MMMd~d MMM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMMM~LLL y|yMMMEd~E d MMM y|yMMMM~LLLL y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|περίοδος|έτος|τρίμηνο|μήνας|εβδομάδα|καθημερινή|ημέρα|ώρα|λεπτό|δευτερόλεπτο|ζώνη ώρας
        rwyear=-1~πέρσι|0~φέτος|1~επόμενο έτος|+one~σε {0} έτος|+other~σε {0} έτη|-one~πριν από {0} έτος|-other~πριν από {0} έτη
        rsyear=-1~πέρσι|0~φέτος|1~επόμενο έτος|+one~σε {0} έτος|+other~σε {0} έτη|-one~πριν από {0} έτος|-other~πριν από {0} έτη
        rnyear=-1~πέρσι|0~φέτος|1~επόμενο έτος|+one~σε {0} έτος|+other~σε {0} έτη|-one~{0} έτος πριν|-other~{0} έτη πριν
        rwmonth=-1~προηγούμενος μήνας|0~τρέχων μήνας|1~επόμενος μήνας|+one~σε {0} μήνα|+other~σε {0} μήνες|-one~πριν από {0} μήνα|-other~πριν από {0} μήνες
        rsmonth=-1~προηγ. μήνας|0~τρέχων μήνας|1~επόμ. μήνας|+one~σε {0} μήνα|+other~σε {0} μήνες|-one~πριν από {0} μήνα|-other~πριν από {0} μήνες
        rnmonth=-1~προηγ. μήνας|0~τρέχ. μήνας|1~επόμ. μήνας|+one~σε {0} μ.|+other~σε {0} μ.|-one~{0} μ. πριν|-other~{0} μ. πριν
        rwweek=-1~προηγούμενη εβδομάδα|0~τρέχουσα εβδομάδα|1~επόμενη εβδομάδα|+one~σε {0} εβδομάδα|+other~σε {0} εβδομάδες|-one~πριν από {0} εβδομάδα|-other~πριν από {0} εβδομάδες
        rsweek=-1~προηγ. εβδομάδα|0~τρέχ. εβδομάδα|1~επόμ. εβδομάδα|+one~σε {0} εβδ.|+other~σε {0} εβδ.|-one~πριν από {0} εβδ.|-other~πριν από {0} εβδ.
        rnweek=-1~προηγ. εβδ.|0~τρέχ. εβδ.|1~επόμ. εβδ.|+one~σε {0} εβδ.|+other~σε {0} εβδ.|-one~{0} εβδ. πριν|-other~{0} εβδ. πριν
        rwday=-1~χθες|-2~προχθές|0~σήμερα|1~αύριο|2~μεθαύριο|+one~σε {0} ημέρα|+other~σε {0} ημέρες|-one~πριν από {0} ημέρα|-other~πριν από {0} ημέρες
        rsday=-1~χθες|-2~προχθές|0~σήμερα|1~αύριο|2~μεθαύριο|+one~σε {0} ημ.|+other~σε {0} ημ.|-one~πριν από {0} ημ.|-other~πριν από {0} ημ.
        rnday=-1~χθες|-2~προχθές|0~σήμερα|1~αύριο|2~μεθαύριο|+one~σε {0} ημ.|+other~σε {0} ημ.|-one~{0} ημ. πριν|-other~{0} ημ. πριν
        rwhour=0~τρέχουσα ώρα|+one~σε {0} ώρα|+other~σε {0} ώρες|-one~πριν από {0} ώρα|-other~πριν από {0} ώρες
        rshour=0~τρέχουσα ώρα|+one~σε {0} ώ.|+other~σε {0} ώ.|-one~πριν από {0} ώ.|-other~πριν από {0} ώ.
        rnhour=0~τρέχουσα ώρα|+one~σε {0} ώ.|+other~σε {0} ώ.|-one~{0} ώ. πριν|-other~{0} ώ. πριν
        rwminute=0~τρέχον λεπτό|+one~σε {0} λεπτό|+other~σε {0} λεπτά|-one~πριν από {0} λεπτό|-other~πριν από {0} λεπτά
        rsminute=0~τρέχον λεπτό|+one~σε {0} λεπ.|+other~σε {0} λεπ.|-one~πριν από {0} λεπ.|-other~πριν από {0} λεπ.
        rnminute=0~τρέχον λεπτό|+one~σε {0} λ.|+other~σε {0} λ.|-one~{0} λ. πριν|-other~{0} λ. πριν
        rwsecond=0~τώρα|+one~σε {0} δευτερόλεπτο|+other~σε {0} δευτερόλεπτα|-one~πριν από {0} δευτερόλεπτο|-other~πριν από {0} δευτερόλεπτα
        rssecond=0~τώρα|+one~σε {0} δευτ.|+other~σε {0} δευτ.|-one~πριν από {0} δευτ.|-other~πριν από {0} δευτ.
        rnsecond=0~τώρα|+one~σε {0} δ.|+other~σε {0} δ.|-one~{0} δ. πριν|-other~{0} δ. πριν
        rwquarter=-1~προηγούμενο τρίμηνο|0~τρέχον τρίμηνο|1~επόμενο τρίμηνο|+one~σε {0} τρίμηνο|+other~σε {0} τρίμηνα|-one~πριν από {0} τρίμηνο|-other~πριν από {0} τρίμηνα
        rsquarter=-1~προηγ. τρίμ.|0~τρέχον τρίμ.|1~επόμ. τρίμ.|+one~σε {0} τρίμ.|+other~σε {0} τρίμ.|-one~πριν από {0} τρίμ.|-other~πριν από {0} τρίμ.
        rnquarter=-1~προηγ. τρίμ.|0~τρέχον τρίμ.|1~επόμ. τρίμ.|+one~σε {0} τρίμ.|+other~σε {0} τρίμ.|-one~{0} τρίμ. πριν|-other~{0} τρίμ. πριν
        uwyear=one~{0} έτος|other~{0} έτη
        usyear={0} έτ.
        unyear={0} έ
        uwmonth=one~{0} μήνας|other~{0} μήνες
        usmonth={0} μήν.
        unmonth={0} μ
        uwweek=one~{0} εβδομάδα|other~{0} εβδομάδες
        usweek={0} εβδ.
        unweek={0} ε
        uwday=one~{0} ημέρα|other~{0} ημέρες
        usday=one~{0} ημέρα|other~{0} ημέρες
        unday={0} η
        uwhour=one~{0} ώρα|other~{0} ώρες
        ushour={0} ώ.
        unhour={0} ώ
        uwminute=one~{0} λεπτό|other~{0} λεπτά
        usminute={0} λ.
        unminute={0} λ
        uwsecond=one~{0} δευτερόλεπτο|other~{0} δευτερόλεπτα
        ussecond={0} δευτ.
        unsecond={0} δ
        uwmillisecond=one~{0} χιλιοστό του δευτερολέπτου|other~{0} χιλιοστά του δευτερολέπτου
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} μικροδευτερόλεπτο|other~{0} μικροδευτερόλεπτα
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} νανοδευτερόλεπτο|other~{0} νανοδευτερόλεπτα
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} byte
        usbyte={0} byte
        unbyte={0} byte
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} petabyte
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} και {1}|{0}, {1}|{0}, {1}|{0} και {1}
        las={0} και {1}|{0}, {1}|{0}, {1}|{0} και {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} ή {1}|{0}, {1}|{0}, {1}|{0} ή {1}
        los={0} ή {1}|{0}, {1}|{0}, {1}|{0} ή {1}
        lon={0} ή {1}|{0}, {1}|{0}, {1}|{0} ή {1}
        luw={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=$|$|Δολάριο ΗΠΑ|one~δολάριο ΗΠΑ;other~δολάρια ΗΠΑ
        cEUR=€|€|Ευρώ|ευρώ
        cGBP=£|£|Λίρα Στερλίνα Βρετανίας|one~λίρα στερλίνα Βρετανίας;other~λίρες στερλίνες Βρετανίας
        cJPY=JP¥|¥|Γιεν Ιαπωνίας|γιεν Ιαπωνίας
        cBRL=R$|R$|Ρεάλ Βραζιλίας|ρεάλ Βραζιλίας
        cCNY=CN¥|¥|Γουάν Κίνας|γουάν Κίνας
        cINR=₹|₹|Ρουπία Ινδίας|one~ρουπία Ινδίας;other~ρουπίες Ινδίας
        cCAD=CA$|$|Δολάριο Καναδά|one~δολάριο Καναδά;other~δολάρια Καναδά
        cAUD=A$|$|Δολάριο Αυστραλίας|one~δολάριο Αυστραλίας;other~δολάρια Αυστραλίας
        cMXN=MX$|$|Πέσο Μεξικού|πέσο Μεξικού
        cKRW=₩|₩|Γουόν Νότιας Κορέας|γουόν Νότιας Κορέας
        cCHF=CHF||Φράγκο Ελβετίας|one~φράγκο Ελβετίας;other~φράγκα Ελβετίας
        cSEK=SEK|kr|Κορόνα Σουηδίας|one~κορόνα Σουηδίας;other~κορόνες Σουηδίας
        cNOK=NOK|kr|Κορόνα Νορβηγίας|one~κορόνα Νορβηγίας;other~κορόνες Νορβηγίας
        cDKK=DKK|kr|Κορόνα Δανίας|one~κορόνα Δανίας;other~κορόνες Δανίας
        cPLN=PLN|zł|Ζλότι Πολωνίας|ζλότι Πολωνίας
        cCZK=CZK|Kč|Κορόνα Τσεχίας|one~κορόνα Τσεχίας;other~κορόνες Τσεχίας
        cHUF=HUF|Ft|Φιορίνι Ουγγαρίας|one~φιορίνι Ουγγαρίας;other~φιορίνια Ουγγαρίας
        cTRY=TRY|₺|Λίρα Τουρκίας|one~λίρα Τουρκίας;other~λίρες Τουρκίας
        cRUB=RUB|₽|Ρούβλι Ρωσίας|one~ρούβλι Ρωσίας;other~ρούβλια Ρωσίας
        cUAH=UAH|₴|Γρίβνα Ουκρανίας|γρίβνα Ουκρανίας
        cILS=₪|₪|Νέο Σέκελ Ισραήλ|one~νέο σέκελ Ισραήλ;other~νέα σέκελ Ισραήλ
        cZAR=ZAR|R|Ραντ Νότιας Αφρικής|ραντ Νότιας Αφρικής
        cARS=ARS|$|Πέσο Αργεντινής|πέσο Αργεντινής
        cCLP=CLP|$|Πέσο Χιλής|πέσο Χιλής
        cCOP=COP|$|Πέσο Κολομβίας|πέσο Κολομβίας
        cPEN=PEN||Σολ Περού|σολ Περού
        cNZD=NZ$|$|Δολάριο Νέας Ζηλανδίας|one~δολάριο Νέας Ζηλανδίας;other~δολάρια Νέας Ζηλανδίας
        cHKD=HK$|$|Δολάριο Χονγκ Κονγκ|one~δολάριο Χονγκ Κονγκ;other~δολάρια Χονγκ Κονγκ
        cSGD=SGD|$|Δολάριο Σιγκαπούρης|one~δολάριο Σιγκαπούρης;other~δολάρια Σιγκαπούρης
        cTWD=NT$|$|Νέο δολάριο Ταϊβάν|one~νέο δολάριο Ταϊβάν;other~νέα δολάρια Ταϊβάν
        cTHB=฿|฿|Μπατ Ταϊλάνδης|μπατ Ταϊλάνδης
        cIDR=IDR|Rp|Ρουπία Ινδονησίας|ρουπία Ινδονησίας
        cMYR=MYR|RM|Ρινγκίτ Μαλαισίας|ρινγκίτ Μαλαισίας
        cPHP=PHP|₱|Πέσο Φιλιππίνων|πέσο Φιλιππίνων
        cVND=₫|₫|Ντονγκ Βιετνάμ|ντονγκ Βιετνάμ
        cSAR=SAR||Ριάλ Σαουδικής Αραβίας|ριάλ Σαουδικής Αραβίας
        cAED=AED||Ντιράμ Ηνωμένων Αραβικών Εμιράτων|ντιράμ Ηνωμένων Αραβικών Εμιράτων
        cEGP=EGP|E£|Λίρα Αιγύπτου|one~λίρα Αιγύπτου;other~λίρες Αιγύπτου
        cNGN=NGN|₦|Νάιρα Νιγηρίας|νάιρα Νιγηρίας
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Ώρα ({0})|Χειμερινή ώρα ({0})|Θερινή ώρα ({0})
        zAmerica_Eastern=Ανατολική ώρα Βόρειας Αμερικής|Ανατολική χειμερινή ώρα Βόρειας Αμερικής|Ανατολική θερινή ώρα Βόρειας Αμερικής|||
        zAmerica_Central=Κεντρική ώρα Βόρειας Αμερικής|Κεντρική χειμερινή ώρα Βόρειας Αμερικής|Κεντρική θερινή ώρα Βόρειας Αμερικής|||
        zAmerica_Mountain=Ορεινή ώρα Βόρειας Αμερικής|Ορεινή χειμερινή ώρα Βόρειας Αμερικής|Ορεινή θερινή ώρα Βόρειας Αμερικής|||
        zAmerica_Pacific=Ώρα Ειρηνικού|Χειμερινή ώρα Ειρηνικού|Θερινή ώρα Ειρηνικού|||
        zAlaska=Ώρα Αλάσκας|Χειμερινή ώρα Αλάσκας|Θερινή ώρα Αλάσκας|||
        zHawaii_Aleutian=Ώρα Χαβάης-Αλεούτιων Νήσων|Χειμερινή ώρα Χαβάης-Αλεούτιων Νήσων|Θερινή ώρα Χαβάης-Αλεούτιων Νήσων|||
        zAtlantic=Ώρα Ατλαντικού|Χειμερινή ώρα Ατλαντικού|Θερινή ώρα Ατλαντικού|||
        zBrasilia=Ώρα Μπραζίλιας|Χειμερινή ώρα Μπραζίλιας|Θερινή ώρα Μπραζίλιας|||
        zArgentina=Ώρα Αργεντινής|Χειμερινή ώρα Αργεντινής|Θερινή ώρα Αργεντινής|||
        zChile=Ώρα Χιλής|Χειμερινή ώρα Χιλής|Θερινή ώρα Χιλής|||
        zColombia=Ώρα Κολομβίας|Χειμερινή ώρα Κολομβίας|Θερινή ώρα Κολομβίας|||
        zGMT=|Μέση ώρα Γκρίνουιτς||||
        zEurope_Western=Ώρα Δυτικής Ευρώπης|Χειμερινή ώρα Δυτικής Ευρώπης|Θερινή ώρα Δυτικής Ευρώπης|WET|WET|WEST
        zEurope_Central=Ώρα Κεντρικής Ευρώπης|Χειμερινή ώρα Κεντρικής Ευρώπης|Θερινή ώρα Κεντρικής Ευρώπης|CET|CET|CEST
        zEurope_Eastern=Ώρα Ανατολικής Ευρώπης|Χειμερινή ώρα Ανατολικής Ευρώπης|Θερινή ώρα Ανατολικής Ευρώπης|EET|EET|EEST
        zMoscow=Ώρα Μόσχας|Χειμερινή ώρα Μόσχας|Θερινή ώρα Μόσχας|||
        zIsrael=Ώρα Ισραήλ|Χειμερινή ώρα Ισραήλ|Θερινή ώρα Ισραήλ|||
        zGulf=|Ώρα Κόλπου||||
        zIndia=|Ώρα Ινδίας||||
        zPakistan=Ώρα Πακιστάν|Χειμερινή ώρα Πακιστάν|Θερινή ώρα Πακιστάν|||
        zIndochina=|Ώρα Ινδοκίνας||||
        zChina=Ώρα Κίνας|Χειμερινή ώρα Κίνας|Θερινή ώρα Κίνας|||
        zHong_Kong=Ώρα Χονγκ Κονγκ|Χειμερινή ώρα Χονγκ Κονγκ|Θερινή ώρα Χονγκ Κονγκ|||
        zSingapore=|Ώρα Σιγκαπούρης||||
        zJapan=Ώρα Ιαπωνίας|Χειμερινή ώρα Ιαπωνίας|Θερινή ώρα Ιαπωνίας|||
        zKorea=Ώρα Κορέας|Χειμερινή ώρα Κορέας|Θερινή ώρα Κορέας|||
        zAustralia_Western=Ώρα Δυτικής Αυστραλίας|Χειμερινή ώρα Δυτικής Αυστραλίας|Θερινή ώρα Δυτικής Αυστραλίας|||
        zAustralia_Central=Ώρα Κεντρικής Αυστραλίας|Χειμερινή ώρα Κεντρικής Αυστραλίας|Θερινή ώρα Κεντρικής Αυστραλίας|||
        zAustralia_Eastern=Ώρα Ανατολικής Αυστραλίας|Χειμερινή ώρα Ανατολικής Αυστραλίας|Θερινή ώρα Ανατολικής Αυστραλίας|||
        zLord_Howe=Ώρα Λορντ Χάου|Χειμερινή ώρα Λορντ Χάου|Θερινή ώρα Λορντ Χάου|||
        zNew_Zealand=Ώρα Νέας Ζηλανδίας|Χειμερινή ώρα Νέας Ζηλανδίας|Θερινή ώρα Νέας Ζηλανδίας|||
        zAfrica_Southern=|Χειμερινή ώρα Νότιας Αφρικής||||
        zAfrica_Western=Ώρα Δυτικής Αφρικής|Χειμερινή ώρα Δυτικής Αφρικής|Θερινή ώρα Δυτικής Αφρικής|||
        zAfrica_Eastern=|Ώρα Ανατολικής Αφρικής||||
        zOwn=Συντονισμένη Παγκόσμια Ώρα|Θερινή ώρα Βρετανίας|Χειμερινή ώρα Ιρλανδίας|
        Nl=aa~Αφάρ|af~Αφρικάανς|am~Αμχαρικά|ar~Αραβικά|as~Ασαμικά|az~Αζερμπαϊτζανικά|be~Λευκορωσικά|bg~Βουλγαρικά|bn~Βεγγαλικά|bo~Θιβετιανά|bs~Βοσνιακά|ca~Καταλανικά|cs~Τσεχικά|cy~Ουαλικά|da~Δανικά|de~Γερμανικά|el~Ελληνικά|en~Αγγλικά|eo~Εσπεράντο|es~Ισπανικά|et~Εσθονικά|eu~Βασκικά|fa~Περσικά|fi~Φινλανδικά|fil~Φιλιππινικά|fr~Γαλλικά|ga~Ιρλανδικά|gl~Γαλικιανά|gu~Γκουτζαρατικά|he~Εβραϊκά|hi~Χίντι|hr~Κροατικά|hu~Ουγγρικά|hy~Αρμενικά|id~Ινδονησιακά|is~Ισλανδικά|it~Ιταλικά|ja~Ιαπωνικά|jv~Ιαβανικά|ka~Γεωργιανά|kk~Καζακικά|km~Χμερ|kn~Κανάντα|ko~Κορεατικά|ku~Κουρδικά|ky~Κιργιζικά|la~Λατινικά|lb~Λουξεμβουργιανά|lo~Λαοτινά|lt~Λιθουανικά|lv~Λετονικά|mg~Μαλγασικά|mi~Μαορί|mk~Σλαβομακεδονικά|ml~Μαλαγιαλαμικά|mn~Μογγολικά|mr~Μαραθικά|ms~Μαλαισιανά|mt~Μαλτεζικά|my~Βιρμανικά|nb~Νορβηγικά Μποκμάλ|ne~Νεπαλικά|nl~Ολλανδικά|nn~Νορβηγικά Νινόρσκ|no~Νορβηγικά|or~Όντια|pa~Παντζαπικά|pl~Πολωνικά|ps~Πάστο|pt~Πορτογαλικά|qu~Κέτσουα|ro~Ρουμανικά|ru~Ρωσικά|rw~Κινιαρουάντα|sa~Σανσκριτικά|sd~Σίντι|si~Σινχαλεζικά|sk~Σλοβακικά|sl~Σλοβενικά|so~Σομαλικά|sq~Αλβανικά|sr~Σερβικά|su~Σουνδανικά|sv~Σουηδικά|sw~Σουαχίλι|ta~Ταμιλικά|te~Τελούγκου|tg~Τατζικικά|th~Ταϊλανδικά|tk~Τουρκμενικά|tl~Τάγκαλογκ|tr~Τουρκικά|tt~Ταταρικά|ug~Ουιγουρικά|uk~Ουκρανικά|ur~Ούρντου|uz~Ουζμπεκικά|vi~Βιετναμέζικα|wo~Γουόλοφ|xh~Κόσα|yi~Γίντις|yo~Γιορούμπα|yue~Καντονεζικά|zh~Κινεζικά|zh_Hans~Απλοποιημένα Κινεζικά|zh_Hant~Παραδοσιακά Κινεζικά|zu~Ζουλού
        cXXX=¤|¤|Άγνωστο νόμισμα
        Nv=Υπολογιστής
        Ns=Latn~Λατινικό|Cyrl~Κυριλλικό|Arab~Αραβικό|Hans~Απλοποιημένο Χαν|Hant~Παραδοσιακό Χαν|Jpan~Ιαπωνικό|Kore~Κορεατικό|Grek~Ελληνικό|Hebr~Εβραϊκό|Deva~Ντεβαναγκάρι|Thai~Ταϊλανδικό
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|“|”
        """#
    private static let hu = #"""
        n=,| |%|+|-|E|∞|NaN|2|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        ks=0 E|00 E|000 E|0 M|00 M|000 M|0 Mrd|00 Mrd|000 Mrd|0 B|00 B|000 B
        kl=0 ezer|00 ezer|000 ezer|0 millió|00 millió|000 millió|0 milliárd|00 milliárd|000 milliárd|0 billió|00 billió|000 billió
        Mw=január|február|március|április|május|június|július|augusztus|szeptember|október|november|december
        Ma=jan.|febr.|márc.|ápr.|máj.|jún.|júl.|aug.|szept.|okt.|nov.|dec.
        Mn=J|F|M|Á|M|J|J|A|Sz|O|N|D
        Ew=vasárnap|hétfő|kedd|szerda|csütörtök|péntek|szombat
        Ea=V|H|K|Sze|Cs|P|Szo
        En=V|H|K|Sz|Cs|P|Sz
        Es=V|H|K|Sze|Cs|P|Szo
        Qw=I. negyedév|II. negyedév|III. negyedév|IV. negyedév
        qw=1. negyedév|2. negyedév|3. negyedév|4. negyedév
        Qa=I. n.év|II. n.év|III. n.év|IV. n.év
        qa=1. n.év|2. n.év|3. n.év|4. n.év
        Qn=I.|II.|III.|IV.
        qn=1.|2.|3.|4.
        Gw=Krisztus előtt|időszámításunk szerint
        Ga=i. e.|i. sz.
        Gn=ie.|isz.
        Bw=afternoon1~délután|evening1~este|morning1~reggel|morning2~délelőtt|night1~éjjel|night2~hajnal|noon~dél
        Ba=afternoon1~du.|evening1~este|morning1~reggel|morning2~de.|night1~éjjel|night2~hajnal|noon~dél
        aw=de.|du.
        an=de.|du.
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|y. MMMM d., EEEE|y. MMMM d.|y. MMM d.|y. MM. dd.|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~B h|Bhm~B h:mm|Bhms~B h:mm:ss|E~ccc|EBhm~E B h:mm|EBhms~E B h:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d., E|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~G y.|GyMMM~G y. MMM|GyMMMEd~G y. MMM d., E|GyMMMd~G y. MMM d.|GyMd~GGGGG y. MM. dd.|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~M. d., E|MMM~LLL|MMMEd~MMM d., E|MMMMd~MMMM d.|MMMd~MMM d.|Md~M. d.|d~d|h~a h|hm~a h:mm|hms~a h:mm:ss|hmsv~a h:mm:ss v|hmv~a h:mm v|mmss~mm:ss|ms~mm:ss|y~y.|yM~y. M.|yMEd~y. MM. dd., E|yMMM~y. MMM|yMMMEd~y. MMM d., E|yMMMM~y. MMMM|yMMMd~y. MMM d.|yMd~y. MM. dd.|yQQQ~y. QQQ|yQQQQ~y. QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|éra|év|negyedév|hónap|hét|hét napja|nap|óra|perc|másodperc|időzóna
        rwyear=-1~előző év|0~ez az év|1~következő év|+one~{0} év múlva|+other~{0} év múlva|-one~{0} évvel ezelőtt|-other~{0} évvel ezelőtt
        rsyear=-1~előző év|0~ez az év|1~következő év|+one~{0} év múlva|+other~{0} év múlva|-one~{0} évvel ezelőtt|-other~{0} évvel ezelőtt
        rnyear=-1~előző év|0~ez az év|1~következő év|+one~{0} év múlva|+other~{0} év múlva|-one~{0} éve|-other~{0} éve
        rwmonth=-1~előző hónap|0~ez a hónap|1~következő hónap|+one~{0} hónap múlva|+other~{0} hónap múlva|-one~{0} hónappal ezelőtt|-other~{0} hónappal ezelőtt
        rsmonth=-1~előző hónap|0~ez a hónap|1~következő hónap|+one~{0} hónap múlva|+other~{0} hónap múlva|-one~{0} hónappal ezelőtt|-other~{0} hónappal ezelőtt
        rnmonth=-1~előző hónap|0~ez a hónap|1~következő hónap|+one~{0} hónap múlva|+other~{0} hónap múlva|-one~{0} hónapja|-other~{0} hónapja
        rwweek=-1~előző hét|0~ez a hét|1~következő hét|+one~{0} hét múlva|+other~{0} hét múlva|-one~{0} héttel ezelőtt|-other~{0} héttel ezelőtt
        rsweek=-1~előző hét|0~ez a hét|1~következő hét|+one~{0} hét múlva|+other~{0} hét múlva|-one~{0} héttel ezelőtt|-other~{0} héttel ezelőtt
        rnweek=-1~előző hét|0~ez a hét|1~következő hét|+one~{0} hét múlva|+other~{0} hét múlva|-one~{0} hete|-other~{0} hete
        rwday=-1~tegnap|-2~tegnapelőtt|0~ma|1~holnap|2~holnapután|+one~{0} nap múlva|+other~{0} nap múlva|-one~{0} nappal ezelőtt|-other~{0} nappal ezelőtt
        rsday=-1~tegnap|-2~tegnapelőtt|0~ma|1~holnap|2~holnapután|+one~{0} nap múlva|+other~{0} nap múlva|-one~{0} napja|-other~{0} napja
        rnday=-1~tegnap|-2~tegnapelőtt|0~ma|1~holnap|2~holnapután|+one~{0} nap múlva|+other~{0} nap múlva|-one~{0} napja|-other~{0} napja
        rwhour=0~ebben az órában|+one~{0} óra múlva|+other~{0} óra múlva|-one~{0} órával ezelőtt|-other~{0} órával ezelőtt
        rshour=0~ebben az órában|+one~{0} óra múlva|+other~{0} óra múlva|-one~{0} órával ezelőtt|-other~{0} órával ezelőtt
        rnhour=0~ebben az órában|+one~{0} óra múlva|+other~{0} óra múlva|-one~{0} órája|-other~{0} órája
        rwminute=0~ebben a percben|+one~{0} perc múlva|+other~{0} perc múlva|-one~{0} perccel ezelőtt|-other~{0} perccel ezelőtt
        rsminute=0~ebben a percben|+one~{0} perc múlva|+other~{0} perc múlva|-one~{0} perccel ezelőtt|-other~{0} perccel ezelőtt
        rnminute=0~ebben a percben|+one~{0} perc múlva|+other~{0} perc múlva|-one~{0} perce|-other~{0} perce
        rwsecond=0~most|+one~{0} másodperc múlva|+other~{0} másodperc múlva|-one~{0} másodperccel ezelőtt|-other~{0} másodperccel ezelőtt
        rssecond=0~most|+one~{0} másodperc múlva|+other~{0} másodperc múlva|-one~{0} másodperccel ezelőtt|-other~{0} másodperccel ezelőtt
        rnsecond=0~most|+one~{0} másodperc múlva|+other~{0} másodperc múlva|-one~{0} m.perce|-other~{0} m.perce
        rwquarter=-1~előző negyedév|0~ez a negyedév|1~következő negyedév|+one~{0} negyedév múlva|+other~{0} negyedév múlva|-one~{0} negyedévvel ezelőtt|-other~{0} negyedévvel ezelőtt
        rsquarter=-1~előző negyedév|0~ez a negyedév|1~következő negyedév|+one~{0} negyedév múlva|+other~{0} negyedév múlva|-one~{0} negyedévvel ezelőtt|-other~{0} negyedévvel ezelőtt
        rnquarter=-1~előző negyedév|0~ez a negyedév|1~következő negyedév|+one~{0} n.év múlva|+other~{0} n.év múlva|-one~{0} negyedévvel ezelőtt|-other~{0} negyedévvel ezelőtt
        uwyear={0} év
        usyear={0} év
        unyear={0} év
        uwmonth={0} hónap
        usmonth={0} hónap
        unmonth={0} h.
        uwweek={0} hét
        usweek={0} hét
        unweek={0} hét
        uwday={0} nap
        usday={0} nap
        unday={0} nap
        uwhour={0} óra
        ushour={0} ó
        unhour={0} ó
        uwminute={0} perc
        usminute={0} p
        unminute={0} p
        uwsecond={0} másodperc
        ussecond={0} mp
        unsecond={0} mp
        uwmillisecond={0} ezredmásodperc
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond={0} mikroszekundum
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond={0} nanoszekundum
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte={0} bájt
        usbyte={0} bájt
        unbyte={0} B
        uwkilobyte={0} kilobájt
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabájt
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabájt
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabájt
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} petabájt
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} és {1}|{0}, {1}|{0}, {1}|{0} és {1}
        las={0} és {1}|{0}, {1}|{0}, {1}|{0} és {1}
        lan={0} és {1}|{0}, {1}|{0}, {1}|{0} és {1}
        low={0} vagy {1}|{0}, {1}|{0}, {1}|{0} vagy {1}
        los={0} vagy {1}|{0}, {1}|{0}, {1}|{0} vagy {1}
        lon={0} vagy {1}|{0}, {1}|{0}, {1}|{0} vagy {1}
        luw={0} és {1}|{0}, {1}|{0}, {1}|{0} és {1}
        lus={0} és {1}|{0}, {1}|{0}, {1}|{0} és {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|USA-dollár|
        cEUR=EUR|€|euró|
        cGBP=GBP|£|angol font|
        cJPY=¥|¥|japán jen|
        cBRL=BRL|R$|brazil real|
        cCNY=CNY|¥|kínai jüan|
        cINR=INR|₹|indiai rúpia|
        cCAD=CAD|$|kanadai dollár|
        cAUD=AUD|$|ausztrál dollár|
        cMXN=MXN|$|mexikói peso|
        cKRW=KRW|₩|dél-koreai won|
        cCHF=CHF||svájci frank|
        cSEK=SEK|kr|svéd korona|
        cNOK=NOK|kr|norvég korona|
        cDKK=DKK|kr|dán korona|
        cPLN=PLN|zł|lengyel zloty|
        cCZK=CZK|Kč|cseh korona|
        cHUF=Ft|Ft|magyar forint|
        cTRY=TRY|₺|török líra|
        cRUB=RUB|₽|orosz rubel|
        cUAH=UAH|₴|ukrán hrivnya|
        cILS=ILS|₪|izraeli új sékel|
        cZAR=ZAR|R|dél-afrikai rand|
        cARS=ARS|$|argentin peso|
        cCLP=CLP|$|chilei peso|
        cCOP=COP|$|kolumbiai peso|
        cPEN=PEN||perui sol|
        cNZD=NZD|$|új-zélandi dollár|
        cHKD=HKD|$|hongkongi dollár|
        cSGD=SGD|$|szingapúri dollár|
        cTWD=TWD|NT$|tajvani új dollár|
        cTHB=THB|฿|thai baht|
        cIDR=IDR|Rp|indonéz rúpia|
        cMYR=MYR|RM|malajziai ringgit|
        cPHP=PHP|₱|fülöp-szigeteki peso|
        cVND=VND|₫|vietnámi dong|
        cSAR=SAR||szaúdi riál|szaúdi riál
        cAED=AED||EAE-dirham|
        cEGP=EGP|E£|egyiptomi font|
        cNGN=NGN|₦|nigériai naira|
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} idő|{0} zónaidő|{0} nyári idő
        zAmerica_Eastern=keleti államokbeli idő|keleti államokbeli zónaidő|keleti államokbeli nyári idő|||
        zAmerica_Central=középső államokbeli idő|középső államokbeli zónaidő|középső államokbeli nyári idő|||
        zAmerica_Mountain=hegyvidéki idő|hegyvidéki zónaidő|hegyvidéki nyári idő|||
        zAmerica_Pacific=csendes-óceáni idő|csendes-óceáni zónaidő|csendes-óceáni nyári idő|||
        zAlaska=alaszkai idő|alaszkai zónaidő|alaszkai nyári idő|||
        zHawaii_Aleutian=hawaii-aleuti időzóna|hawaii-aleuti téli idő|hawaii-aleuti nyári idő|||
        zAtlantic=atlanti-óceáni idő|atlanti-óceáni zónaidő|atlanti-óceáni nyári idő|||
        zBrasilia=brazíliai idő|brazíliai téli idő|brazíliai nyári idő|||
        zArgentina=argentínai idő|argentínai téli idő|argentínai nyári idő|||
        zChile=chilei időzóna|chilei téli idő|chilei nyári idő|||
        zColombia=kolumbiai idő|kolumbiai téli idő|kolumbiai nyári idő|||
        zGMT=|greenwichi középidő, téli idő|||GMT|
        zEurope_Western=nyugat-európai időzóna|nyugat-európai téli idő|nyugat-európai nyári idő|WET|WET|WEST
        zEurope_Central=közép-európai időzóna|közép-európai téli idő|közép-európai nyári idő|CET|CET|CEST
        zEurope_Eastern=kelet-európai időzóna|kelet-európai téli idő|kelet-európai nyári idő|EET|EET|EEST
        zMoscow=moszkvai idő|moszkvai téli idő|moszkvai nyári idő|||
        zIsrael=izraeli idő|izraeli téli idő|izraeli nyári idő|||
        zGulf=|öbölbeli téli idő||||
        zIndia=|indiai téli idő||||
        zPakistan=pakisztáni idő|pakisztáni téli idő|pakisztáni nyári idő|||
        zIndochina=|indokínai idő||||
        zChina=kínai idő|kínai téli idő|kínai nyári idő|||
        zHong_Kong=hongkongi időzóna|hongkongi téli idő|hongkongi nyári idő|||
        zSingapore=|szingapúri téli idő||||
        zJapan=japán idő|japán téli idő|japán nyári idő|||
        zKorea=koreai idő|koreai téli idő|koreai nyári idő|||
        zAustralia_Western=nyugat-ausztráliai idő|nyugat-ausztráliai téli idő|nyugat-ausztráliai nyári idő|||
        zAustralia_Central=közép-ausztráliai idő|közép-ausztráliai téli idő|közép-ausztráliai nyári idő|||
        zAustralia_Eastern=kelet-ausztráliai idő|kelet-ausztráliai téli idő|kelet-ausztráliai nyári idő|||
        zLord_Howe=Lord Howe-szigeti idő|Lord Howe-szigeti téli idő|Lord Howe-szigeti nyári idő|||
        zNew_Zealand=új-zélandi idő|új-zélandi téli idő|új-zélandi nyári idő|||
        zAfrica_Southern=|dél-afrikai téli idő||||
        zAfrica_Western=nyugat-afrikai időzóna|nyugat-afrikai téli idő|nyugat-afrikai nyári idő|||
        zAfrica_Eastern=|kelet-afrikai téli idő||||
        zOwn=koordinált világidő|brit nyári idő|ír nyári idő|
        Nl=aa~afar|af~afrikaans|am~amhara|ar~arab|as~asszámi|az~azerbajdzsáni|be~belarusz|bg~bolgár|bn~bangla|bo~tibeti|bs~bosnyák|ca~katalán|cs~cseh|cy~walesi|da~dán|de~német|el~görög|en~angol|eo~eszperantó|es~spanyol|et~észt|eu~baszk|fa~perzsa|fi~finn|fil~filippínó|fr~francia|ga~ír|gl~gallego|gu~gudzsaráti|he~héber|hi~hindi|hr~horvát|hu~magyar|hy~örmény|id~indonéz|is~izlandi|it~olasz|ja~japán|jv~jávai|ka~grúz|kk~kazah|km~khmer|kn~kannada|ko~koreai|ku~kurd|ky~kirgiz|la~latin|lb~luxemburgi|lo~lao|lt~litván|lv~lett|mg~malgas|mi~maori|mk~macedón|ml~malajálam|mn~mongol|mr~maráthi|ms~maláj|mt~máltai|my~burmai|nb~norvég (bokmål)|ne~nepáli|nl~holland|nn~norvég (nynorsk)|no~norvég|or~odia|pa~pandzsábi|pl~lengyel|ps~pastu|pt~portugál|qu~kecsua|ro~román|ru~orosz|rw~kinyarvanda|sa~szanszkrit|sd~szindhi|si~szingaléz|sk~szlovák|sl~szlovén|so~szomáli|sq~albán|sr~szerb|su~szundanéz|sv~svéd|sw~szuahéli|ta~tamil|te~telugu|tg~tadzsik|th~thai|tk~türkmén|tl~tagalog|tr~török|tt~tatár|ug~ujgur|uk~ukrán|ur~urdu|uz~üzbég|vi~vietnámi|wo~volof|xh~xhosza|yi~jiddis|yo~joruba|yue~kantoni|zh~kínai|zh_Hans~egyszerűsített kínai|zh_Hant~hagyományos kínai|zu~zulu
        cXXX=¤|¤|ismeretlen pénznem
        Nv=Számítógép
        Ns=Latn~Latin|Cyrl~Cirill|Hans~Egyszerűsített kínai|Hant~Hagyományos kínai|Jpan~Japán|Kore~Koreai|Grek~Görög|Hebr~Héber|Deva~Devanagári
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=„|”|»|«
        """#
    private static let ro = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 K|00 K|000 K|0 mil'.'|00 mil'.'|000 mil'.'|0 mld'.'|00 mld'.'|000 mld'.'|0 tril'.'|00 tril'.'|000 tril'.'
        kl=few~0 mii;one~0 mie;other~0 de mii|few~00 mii;one~00 mie;other~00 de mii|few~000 mii;one~000 mie;other~000 de mii|few~0 milioane;one~0 milion;other~0 de milioane|few~00 milioane;one~00 milion;other~00 de milioane|few~000 milioane;one~000 milion;other~000 de milioane|few~0 miliarde;one~0 miliard;other~0 de miliarde|few~00 miliarde;one~00 miliard;other~00 de miliarde|few~000 miliarde;one~000 miliard;other~000 de miliarde|few~0 trilioane;one~0 trilion;other~0 de trilioane|few~00 trilioane;one~00 trilion;other~00 de trilioane|few~000 trilioane;one~000 trilion;other~000 de trilioane
        Mw=ianuarie|februarie|martie|aprilie|mai|iunie|iulie|august|septembrie|octombrie|noiembrie|decembrie
        Ma=ian.|feb.|mar.|apr.|mai|iun.|iul.|aug.|sept.|oct.|nov.|dec.
        Mn=I|F|M|A|M|I|I|A|S|O|N|D
        Ew=duminică|luni|marți|miercuri|joi|vineri|sâmbătă
        Ea=dum.|lun.|mar.|mie.|joi|vin.|sâm.
        En=D|L|M|M|J|V|S
        Es=du.|lu.|ma.|mi.|joi|vi.|sâ.
        Qw=trimestrul I|trimestrul al II-lea|trimestrul al III-lea|trimestrul al IV-lea
        Qa=trim. I|trim. II|trim. III|trim. IV
        Qn=I|II|III|IV
        Gw=înainte de Hristos|după Hristos
        Ga=î.Hr.|d.Hr.
        Gn=î.Hr.|d.Hr.
        Bw=afternoon1~după-amiaza|evening1~seara|morning1~dimineața|night1~noaptea|noon~la amiază
        Ba=afternoon1~după-amiaza|evening1~seara|morning1~dimineața|night1~noaptea|noon~amiază
        aw=a.m.|p.m.
        an=a.m.|p.m.
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        Dt={1} 'la' {0}|{1} 'la' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~dd.MM.y G|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd.MM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, dd.MM.y|yMM~MM.y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|eră|an|trimestru|lună|săptămână|ziua din săptămână|zi|oră|minut|secundă|fus orar
        rwyear=-1~anul trecut|0~anul acesta|1~anul viitor|+few~peste {0} ani|+one~peste {0} an|+other~peste {0} de ani|-few~acum {0} ani|-one~acum {0} an|-other~acum {0} de ani
        rsyear=-1~anul trecut|0~anul acesta|1~anul viitor|+few~peste {0} ani|+one~peste {0} an|+other~peste {0} de ani|-few~acum {0} ani|-one~acum {0} an|-other~acum {0} de ani
        rnyear=-1~anul trecut|0~anul acesta|1~anul viitor|+few~+{0} ani|+one~+{0} an|+other~+{0} ani|-few~-{0} ani|-one~-{0} an|-other~-{0} ani
        rwmonth=-1~luna trecută|0~luna aceasta|1~luna viitoare|+few~peste {0} luni|+one~peste {0} lună|+other~peste {0} de luni|-few~acum {0} luni|-one~acum {0} lună|-other~acum {0} de luni
        rsmonth=-1~luna trecută|0~luna aceasta|1~luna viitoare|+few~peste {0} luni|+one~peste {0} lună|+other~peste {0} luni|-few~acum {0} luni|-one~acum {0} lună|-other~acum {0} luni
        rnmonth=-1~luna trecută|0~luna aceasta|1~luna viitoare|+few~+{0} luni|+one~+{0} lună|+other~+{0} luni|-few~-{0} luni|-one~-{0} lună|-other~-{0} luni
        rwweek=-1~săptămâna trecută|0~săptămâna aceasta|1~săptămâna viitoare|+few~peste {0} săptămâni|+one~peste {0} săptămână|+other~peste {0} de săptămâni|-few~acum {0} săptămâni|-one~acum {0} săptămână|-other~acum {0} de săptămâni
        rsweek=-1~săpt. trecută|0~săpt. aceasta|1~săpt. viitoare|+few~peste {0} săpt.|+one~peste {0} săpt.|+other~peste {0} săpt.|-few~acum {0} săpt.|-one~acum {0} săpt.|-other~acum {0} săpt.
        rnweek=-1~săpt. trecută|0~săpt. aceasta|1~săpt. viitoare|+few~+{0} săpt.|+one~+{0} săpt.|+other~+{0} săpt.|-few~-{0} săpt.|-one~-{0} săpt.|-other~-{0} săpt.
        rwday=-1~ieri|-2~alaltăieri|0~azi|1~mâine|2~poimâine|+few~peste {0} zile|+one~peste {0} zi|+other~peste {0} de zile|-few~acum {0} zile|-one~acum {0} zi|-other~acum {0} de zile
        rsday=-1~ieri|-2~alaltăieri|0~azi|1~mâine|2~poimâine|+few~peste {0} zile|+one~peste {0} zi|+other~peste {0} de zile|-few~acum {0} zile|-one~acum {0} zi|-other~acum {0} de zile
        rnday=-1~ieri|-2~alaltăieri|0~azi|1~mâine|2~poimâine|+few~+{0} zile|+one~+{0} zi|+other~+{0} zile|-few~-{0} zile|-one~-{0} zi|-other~-{0} zile
        rwhour=0~ora aceasta|+few~peste {0} ore|+one~peste {0} oră|+other~peste {0} de ore|-few~acum {0} ore|-one~acum {0} oră|-other~acum {0} de ore
        rshour=0~ora aceasta|+few~peste {0} h|+one~peste {0} h|+other~peste {0} h|-few~acum {0} h|-one~acum {0} h|-other~acum {0} h
        rnhour=0~ora aceasta|+few~+{0} h|+one~+{0} h|+other~+{0} h|-few~-{0} h|-one~-{0} h|-other~-{0} h
        rwminute=0~minutul acesta|+few~peste {0} minute|+one~peste {0} minut|+other~peste {0} de minute|-few~acum {0} minute|-one~acum {0} minut|-other~acum {0} de minute
        rsminute=0~minutul acesta|+few~peste {0} min.|+one~peste {0} min.|+other~peste {0} min.|-few~acum {0} min.|-one~acum {0} min.|-other~acum {0} min.
        rnminute=0~minutul acesta|+few~+{0} m|+one~+{0} m|+other~+{0} m|-few~-{0} m|-one~-{0} m|-other~-{0} m
        rwsecond=0~acum|+few~peste {0} secunde|+one~peste {0} secundă|+other~peste {0} de secunde|-few~acum {0} secunde|-one~acum {0} secundă|-other~acum {0} de secunde
        rssecond=0~acum|+few~peste {0} sec.|+one~peste {0} sec.|+other~peste {0} sec.|-few~acum {0} sec.|-one~acum {0} sec.|-other~acum {0} sec.
        rnsecond=0~acum|+few~+{0} s|+one~+{0} s|+other~+{0} s|-few~-{0} s|-one~-{0} s|-other~-{0} s
        rwquarter=-1~trimestrul trecut|0~trimestrul acesta|1~trimestrul viitor|+few~peste {0} trimestre|+one~peste {0} trimestru|+other~peste {0} de trimestre|-few~acum {0} trimestre|-one~acum {0} trimestru|-other~acum {0} de trimestre
        rsquarter=-1~trim. trecut|0~trim. acesta|1~trim. viitor|+few~peste {0} trim.|+one~peste {0} trim.|+other~peste {0} trim.|-few~acum {0} trim.|-one~acum {0} trim.|-other~acum {0} trim.
        rnquarter=-1~trim. trecut|0~trim. acesta|1~trim. viitor|+few~+{0} trim.|+one~+{0} trim.|+other~+{0} trim.|-few~-{0} trim.|-one~-{0} trim.|-other~-{0} trim.
        uwyear=few~{0} ani|one~{0} an|other~{0} de ani
        usyear=few~{0} ani|one~{0} an|other~{0} ani
        unyear={0} a
        uwmonth=few~{0} luni|one~{0} lună|other~{0} de luni
        usmonth=few~{0} luni|one~{0} lună|other~{0} luni
        unmonth={0} l
        uwweek=few~{0} săptămâni|one~{0} săptămână|other~{0} de săptămâni
        usweek={0} săpt.
        unweek={0}săpt
        uwday=few~{0} zile|one~{0} zi|other~{0} de zile
        usday=few~{0} zile|one~{0} zi|other~{0} zile
        unday={0} z
        uwhour=few~{0} ore|one~{0} oră|other~{0} de ore
        ushour=few~{0} ore|one~{0} oră|other~{0} ore
        unhour={0} h
        uwminute=few~{0} minute|one~{0} minut|other~{0} de minute
        usminute={0} min.
        unminute={0} m
        uwsecond=few~{0} secunde|one~{0} secundă|other~{0} de secunde
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=few~{0} milisecunde|one~{0} milisecundă|other~{0} de milisecunde
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=few~{0} microsecunde|one~{0} microsecundă|other~{0} de microsecunde
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=few~{0} nanosecunde|one~{0} nanosecundă|other~{0} de nanosecunde
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=few~{0} byți|one~{0} byte|other~{0} de byți
        usbyte={0} B
        unbyte={0} B
        uwkilobyte=few~{0} kilobyți|one~{0} kilobyte|other~{0} de kilobyți
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=few~{0} megabyți|one~{0} megabyte|other~{0} de megabyți
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=few~{0} gigabyți|one~{0} gigabyte|other~{0} de gigabyți
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=few~{0} terabyți|one~{0} terabyte|other~{0} de terabyți
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=few~{0} petabyți|one~{0} petabyte|other~{0} de petabyți
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} și {1}|{0}, {1}|{0}, {1}|{0} și {1}
        las={0} și {1}|{0}, {1}|{0}, {1}|{0} și {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} sau {1}|{0}, {1}|{0}, {1}|{0} sau {1}
        los={0} sau {1}|{0}, {1}|{0}, {1}|{0} sau {1}
        lon={0} sau {1}|{0}, {1}|{0}, {1}|{0} sau {1}
        luw={0} și {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|dolar american|few~dolari americani;one~dolar american;other~dolari americani
        cEUR=EUR|€|euro|
        cGBP=GBP|£|liră sterlină|few~lire sterline;one~liră sterlină;other~lire sterline
        cJPY=JPY|¥|yen japonez|few~yeni japonezi;one~yen japonez;other~yeni japonezi
        cBRL=BRL|R$|real|few~reali;one~real;other~reali
        cCNY=CNY|¥|yuan chinezesc|few~yuani chinezești;one~yuan chinezesc;other~yuani chinezești
        cINR=INR|₹|rupie indiană|few~rupii indiene;one~rupie indiană;other~rupii indiene
        cCAD=CAD|$|dolar canadian|few~dolari canadieni;one~dolar canadian;other~dolari canadieni
        cAUD=AUD|$|dolar australian|few~dolari australieni;one~dolar australian;other~dolari australieni
        cMXN=MXN|$|peso mexican|few~pesos mexicani;one~peso mexican;other~pesos mexicani
        cKRW=KRW|₩|won sud-coreean|few~woni sud-coreeni;one~won sud-coreean;other~woni sud-coreeni
        cCHF=CHF||franc elvețian|few~franci elvețieni;one~franc elvețian;other~franci elvețieni
        cSEK=SEK|kr|coroană suedeză|few~coroane suedeze;one~coroană suedeză;other~coroane suedeze
        cNOK=NOK|kr|coroană norvegiană|few~coroane norvegiene;one~coroană norvegiană;other~coroane norvegiene
        cDKK=DKK|kr|coroană daneză|few~coroane daneze;one~coroană daneză;other~coroane daneze
        cPLN=PLN|zł|zlot|few~zloți;one~zlot;other~zloți
        cCZK=CZK|Kč|coroană cehă|few~coroane cehe;one~coroană cehă;other~coroane cehe
        cHUF=HUF|Ft|forint|few~forinți;one~forint;other~forinți
        cTRY=TRY|₺|liră turcească|few~lire turcești;one~liră turcească;other~lire turcești
        cRUB=RUB|₽|rublă rusească|few~ruble rusești;one~rublă rusească;other~ruble rusești
        cUAH=UAH|₴|grivnă|few~grivne;one~grivnă;other~grivne
        cILS=ILS|₪|shekel israelian nou|few~shekeli israelieni noi;one~shekel israelian nou;other~shekeli israelieni noi
        cZAR=ZAR|R|rand sud-african|few~ranzi sud-africani;one~rand sud-african;other~ranzi sud-africani
        cARS=ARS|$|peso argentinian|few~pesos argentinieni;one~peso argentinian;other~pesos argentinieni
        cCLP=CLP|$|peso chilian|few~pesos chilieni;one~peso chilian;other~pesos chilieni
        cCOP=COP|$|peso columbian|few~pesos columbieni;one~peso columbian;other~pesos columbieni
        cPEN=PEN||sol|few~soli;one~sol;other~soli
        cNZD=NZD|$|dolar neozeelandez|few~dolari neozeelandezi;one~dolar neozeelandez;other~dolari neozeelandezi
        cHKD=HKD|$|dolar din Hong Kong|few~dolari din Hong Kong;one~dolar din Hong Kong;other~dolari din Hong Kong
        cSGD=SGD|$|dolar singaporez|few~dolari singaporezi;one~dolar singaporez;other~dolari singaporezi
        cTWD=TWD|NT$|dolar nou din Taiwan|few~dolari noi din Taiwan;one~dolar nou din Taiwan;other~dolari noi Taiwan
        cTHB=THB|฿|baht thailandez|few~bahți thailandezi;one~baht thailandez;other~bahți thailandezi
        cIDR=IDR|Rp|rupie indoneziană|few~rupii indoneziene;one~rupie indoneziană;other~rupii indoneziene
        cMYR=MYR|RM|ringgit malaiezian|few~ringgit malaiezieni;one~ringgit malaiezian;other~ringgit malaiezieni
        cPHP=PHP|₱|peso filipinez|few~pesos filipinezi;one~peso filipinez;other~pesos filipinezi
        cVND=VND|₫|dong vietnamez|few~dongi vietnamezi;one~dong vietnamez;other~dongi vietnamezi
        cSAR=SAR||rial saudit|few~riali saudiți;one~rial saudit;other~riali saudiți
        cAED=AED||dirham din Emiratele Arabe Unite|few~dirhami din Emiratele Arabe Unite;one~dirham din Emiratele Arabe Unite;other~dirhami din Emiratele Arabe Unite
        cEGP=EGP|E£|liră egipteană|few~lire egiptene;one~liră egipteană;other~lire egiptene
        cNGN=NGN|₦|naira nigeriană|few~naire nigeriene;one~naira nigeriană;other~naire nigeriene
        cp=few~{0} {1}|one~{0} {1}|other~{0} de {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Ora din {0}|Ora standard din {0}|Ora de vară din {0}
        zAmerica_Eastern=Ora orientală nord-americană|Ora standard orientală nord-americană|Ora de vară orientală nord-americană|||
        zAmerica_Central=Ora centrală nord-americană|Ora standard centrală nord-americană|Ora de vară centrală nord-americană|||
        zAmerica_Mountain=Ora zonei montane nord-americane|Ora standard în zona montană nord-americană|Ora de vară în zona montană nord-americană|||
        zAmerica_Pacific=Ora zonei Pacific nord-americane|Ora standard în zona Pacific nord-americană|Ora de vară în zona Pacific nord-americană|||
        zAlaska=Ora din Alaska|Ora standard din Alaska|Ora de vară din Alaska|||
        zHawaii_Aleutian=Ora din Hawaii-Aleutine|Ora standard din Hawaii-Aleutine|Ora de vară din Hawaii-Aleutine|||
        zAtlantic=Ora zonei Atlantic nord-americane|Ora standard în zona Atlantic nord-americană|Ora de vară în zona Atlantic nord-americană|||
        zBrasilia=Ora Brasiliei|Ora standard a Brasiliei|Ora de vară a Brasiliei|||
        zArgentina=Ora Argentinei|Ora standard a Argentinei|Ora de vară a Argentinei|||
        zChile=Ora din Chile|Ora standard din Chile|Ora de vară din Chile|||
        zColombia=Ora Columbiei|Ora standard a Columbiei|Ora de vară a Columbiei|||
        zGMT=|Ora de Greenwich|||GMT|
        zEurope_Western=Ora Europei de Vest|Ora standard a Europei de Vest|Ora de vară a Europei de Vest|WET|WET|WEST
        zEurope_Central=Ora Europei Centrale|Ora standard a Europei Centrale|Ora de vară a Europei Centrale|CET|CET|CEST
        zEurope_Eastern=Ora Europei de Est|Ora standard a Europei de Est|Ora de vară a Europei de Est|EET|EET|EEST
        zMoscow=Ora Moscovei|Ora standard a Moscovei|Ora de vară a Moscovei|||
        zIsrael=Ora Israelului|Ora standard a Israelului|Ora de vară a Israelului|||
        zGulf=|Ora standard a Golfului||||
        zIndia=|Ora Indiei||||
        zPakistan=Ora Pakistanului|Ora standard a Pakistanului|Ora de vară a Pakistanului|||
        zIndochina=|Ora Indochinei||||
        zChina=Ora Chinei|Ora standard a Chinei|Ora de vară a Chinei|||
        zHong_Kong=Ora din Hong Kong|Ora standard din Hong Kong|Ora de vară din Hong Kong|||
        zSingapore=|Ora din Singapore||||
        zJapan=Ora Japoniei|Ora standard a Japoniei|Ora de vară a Japoniei|||
        zKorea=Ora Coreei|Ora standard a Coreei|Ora de vară a Coreei|||
        zAustralia_Western=Ora Australiei Occidentale|Ora standard a Australiei Occidentale|Ora de vară a Australiei Occidentale|||
        zAustralia_Central=Ora Australiei Centrale|Ora standard a Australiei Centrale|Ora de vară a Australiei Centrale|||
        zAustralia_Eastern=Ora Australiei Orientale|Ora standard a Australiei Orientale|Ora de vară a Australiei Orientale|||
        zLord_Howe=Ora din Lord Howe|Ora standard din Lord Howe|Ora de vară din Lord Howe|||
        zNew_Zealand=Ora Noii Zeelande|Ora standard a Noii Zeelande|Ora de vară a Noii Zeelande|||
        zAfrica_Southern=|Ora Africii Meridionale||||
        zAfrica_Western=Ora Africii Occidentale|Ora standard a Africii Occidentale|Ora de vară a Africii Occidentale|||
        zAfrica_Eastern=|Ora Africii Orientale||||
        zOwn=Timpul universal coordonat|Ora de vară britanică|Ora de vară a Irlandei|
        Nl=aa~afar|af~afrikaans|am~amharică|ar~arabă|as~asameză|az~azeră|be~belarusă|bg~bulgară|bn~bengaleză|bo~tibetană|bs~bosniacă|ca~catalană|cs~cehă|cy~galeză|da~daneză|de~germană|el~greacă|en~engleză|eo~esperanto|es~spaniolă|et~estonă|eu~bască|fa~persană|fi~finlandeză|fil~filipineză|fr~franceză|ga~irlandeză|gl~galiciană|gu~gujarati|he~ebraică|hi~hindi|hr~croată|hu~maghiară|hy~armeană|id~indoneziană|is~islandeză|it~italiană|ja~japoneză|jv~javaneză|ka~georgiană|kk~kazahă|km~khmeră|kn~kannada|ko~coreeană|ku~kurdă|ky~kârgâză|la~latină|lb~luxemburgheză|lo~laoțiană|lt~lituaniană|lv~letonă|mg~malgașă|mi~maori|mk~macedoneană|ml~malayalam|mn~mongolă|mr~marathi|ms~malaeză|mt~malteză|my~birmană|nb~norvegiană bokmål|ne~nepaleză|nl~neerlandeză|nn~norvegiană nynorsk|no~norvegiană|or~odia|pa~punjabi|pl~poloneză|ps~paștună|pt~portugheză|qu~quechua|ro~română|ru~rusă|rw~kinyarwanda|sa~sanscrită|sd~sindhi|si~singhaleză|sk~slovacă|sl~slovenă|so~somaleză|sq~albaneză|sr~sârbă|su~sundaneză|sv~suedeză|sw~swahili|ta~tamilă|te~telugu|tg~tadjică|th~thailandeză|tk~turkmenă|tl~tagalog|tr~turcă|tt~tătară|ug~uigură|uk~ucraineană|ur~urdu|uz~uzbecă|vi~vietnameză|wo~wolof|xh~xhosa|yi~idiș|yo~yoruba|yue~cantoneză|zh~chineză|zh_Hans~chineză simplificată|zh_Hant~chineză tradițională|zu~zulu
        cXXX=¤|¤|monedă necunoscută
        Nv=informatică
        Ns=Latn~latină|Cyrl~chirilică|Arab~arabă|Hans~han simplificată|Hant~han tradițională|Jpan~japoneză|Kore~coreeană|Grek~greacă|Hebr~ebraică|Deva~devanagari|Thai~thailandeză
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=„|”|«|»
        """#
    private static let ca = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        ks=0 k|00 k|000 k|0 M|00 M|000 M|0000 M|00 kM|000 kM|0 B|00 B|000 B
        kl=one~0 miler;other~0 milers|00 milers|000 milers|one~0 milió;other~0 milions|00 milions|000 milions|one~0 miler de milions;other~0 milers de milions|00 milers de milions|000 milers de milions|one~0 bilió;other~0 bilions|00 bilions|000 bilions
        Mw=de gener|de febrer|de març|d’abril|de maig|de juny|de juliol|d’agost|de setembre|d’octubre|de novembre|de desembre
        Lw=gener|febrer|març|abril|maig|juny|juliol|agost|setembre|octubre|novembre|desembre
        Ma=gen.|febr.|març|abr.|maig|juny|jul.|ag.|set.|oct.|nov.|des.
        Mn=GN|FB|MÇ|AB|MG|JN|JL|AG|ST|OC|NV|DS
        Ew=diumenge|dilluns|dimarts|dimecres|dijous|divendres|dissabte
        Ea=dg|dl|dt|dc|dj|dv|ds
        En=dg.|dl.|dt.|dc.|dj.|dv.|ds.
        Es=dg|dl|dt|dc|dj|dv|ds
        Qw=1r trimestre|2n trimestre|3r trimestre|4t trimestre
        Qa=1T|2T|3T|4T
        Qn=1|2|3|4
        Gw=abans de Crist|després de Crist
        Ga=aC|dC
        Gn=aC|dC
        Ba=afternoon1~migdia|afternoon2~tarda|evening1~vespre|morning1~matinada|morning2~matí|night1~nit
        aw=a. m.|p. m.
        an=a.m.|p.m.
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE, d MMMM 'del' y|d MMMM 'del' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        Dt={1} 'a' 'les' {0}|{1}, {0}|{1}, {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E H:mm|EHms~E H:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~LLL y G|GyMMMEd~E, d MMM y G|GyMMMM~LLLL 'de' y G|GyMMMMEd~E, d MMMM 'de' y G|GyMMMMd~d MMMM 'de' y G|GyMMMd~d MMM y G|GyMd~dd-MM-y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmsvvvv~H:mm:ss (vvvv)|Hmv~H:mm v|Hmvvvv~H:mm (vvvv)|M~L|MEd~E d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|hmvvvv~h:mm a (vvvv)|ms~mm:ss|y~y|yM~M/y|yMEd~E, d/M/y|yMMM~LLL y|yMMMEd~E, d MMM y|yMMMM~LLLL 'del' y|yMMMMEd~E, d MMMM 'del' y|yMMMMd~d MMMM 'del' y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ 'del' y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|any|trimestre|mes|setmana|dia de la setmana|dia|hora|minut|segon|fus horari
        rwyear=-1~l’any passat|0~enguany|1~l’any que ve|+one~d’aquí a {0} any|+other~d’aquí a {0} anys|-one~fa {0} any|-other~fa {0} anys
        rsyear=-1~l’any passat|0~enguany|1~l’any que ve|+one~d’aquí a {0} any|+other~d’aquí a {0} anys|-one~fa {0} any|-other~fa {0} anys
        rnyear=-1~l’any passat|0~enguany|1~l’any que ve|+one~d’aquí a {0} any|+other~d’aquí a {0} anys|-one~fa {0} any|-other~fa {0} anys
        rwmonth=-1~el mes passat|0~aquest mes|1~el mes que ve|+one~d’aquí a {0} mes|+other~d’aquí a {0} mesos|-one~fa {0} mes|-other~fa {0} mesos
        rsmonth=-1~el mes passat|0~aquest mes|1~el mes que ve|+one~d’aquí a {0} mes|+other~d’aquí a {0} mesos|-one~fa {0} mes|-other~fa {0} mesos
        rnmonth=-1~el mes passat|0~aquest mes|1~el mes que ve|+one~d’aquí a {0} mes|+other~d’aquí a {0} mesos|-one~fa {0} mes|-other~fa {0} mesos
        rwweek=-1~la setmana passada|0~aquesta setmana|1~la setmana que ve|+one~d’aquí a {0} setmana|+other~d’aquí a {0} setmanes|-one~fa {0} setmana|-other~fa {0} setmanes
        rsweek=-1~la setm. passada|0~aquesta setm.|1~la setm. que ve|+one~d’aquí a {0} setm.|+other~d’aquí a {0} setm.|-one~fa {0} setm.|-other~fa {0} setm.
        rnweek=-1~la setm. passada|0~aquesta setm.|1~la setm. que ve|+one~d’aquí a {0} setm.|+other~d’aquí a {0} setm.|-one~fa {0} setm.|-other~fa {0} setm.
        rwday=-1~ahir|-2~abans-d’ahir|0~avui|1~demà|2~demà passat|+one~d’aquí a {0} dia|+other~d’aquí a {0} dies|-one~fa {0} dia|-other~fa {0} dies
        rsday=-1~ahir|-2~abans-d’ahir|0~avui|1~demà|2~demà passat|+one~d’aquí a {0} dia|+other~d’aquí a {0} dies|-one~fa {0} dia|-other~fa {0} dies
        rnday=-1~ahir|-2~abans-d’ahir|0~avui|1~demà|2~demà passat|+one~d’aquí a {0} dia|+other~d’aquí a {0} dies|-one~fa {0} dia|-other~fa {0} dies
        rwhour=0~aquesta hora|+one~d’aquí a {0} hora|+other~d’aquí a {0} hores|-one~fa {0} hora|-other~fa {0} hores
        rshour=0~aquesta hora|+one~d’aquí a {0} h|+other~d’aquí a {0} h|-one~fa {0} h|-other~fa {0} h
        rnhour=0~aquesta hora|+one~d‘aquí a {0} h|+other~d‘aquí a {0} h|-one~fa {0} h|-other~fa {0} h
        rwminute=0~aquest minut|+one~d’aquí a {0} minut|+other~d’aquí a {0} minuts|-one~fa {0} minut|-other~fa {0} minuts
        rsminute=0~aquest minut|+one~d’aquí a {0} min|+other~d’aquí a {0} min|-one~fa {0} min|-other~fa {0} min
        rnminute=0~aquest minut|+one~d’aquí a {0} min|+other~d’aquí a {0} min|-one~fa {0} min|-other~fa {0} min
        rwsecond=0~ara|+one~d’aquí a {0} segon|+other~d’aquí a {0} segons|-one~fa {0} segon|-other~fa {0} segons
        rssecond=0~ara|+one~d’aquí a {0} s|+other~d’aquí a {0} s|-one~fa {0} s|-other~fa {0} s
        rnsecond=0~ara|+one~d’aquí a {0} s|+other~d’aquí a {0} s|-one~fa {0} s|-other~fa {0} s
        rwquarter=-1~el trimestre passat|0~aquest trimestre|1~el trimestre que ve|+one~d’aquí a {0} trimestre|+other~d’aquí a {0} trimestres|-one~fa {0} trimestre|-other~fa {0} trimestres
        rsquarter=-1~el trim. passat|0~aquest trim.|1~el trim. que ve|+one~d’aquí a {0} trim.|+other~d’aquí a {0} trim.|-one~fa {0} trim.|-other~fa {0} trim.
        rnquarter=-1~trim. passat|0~aquest trim.|1~trim. vinent|+one~d’aquí a {0} trim.|+other~d’aquí a {0} trim.|-one~fa {0} trim.|-other~fa {0} trim.
        uwyear=one~{0} any|other~{0} anys
        usyear=one~{0} any|other~{0} anys
        unyear=one~{0}any|other~{0}anys
        uwmonth=one~{0} mes|other~{0} mesos
        usmonth=one~{0} mes|other~{0} m
        unmonth={0} m
        uwweek=one~{0} setmana|other~{0} setmanes
        usweek={0} setm.
        unweek={0}setm
        uwday=one~{0} dia|other~{0} dies
        usday=one~{0} dia|other~{0} dies
        unday={0} d
        uwhour=one~{0} hora|other~{0} hores
        ushour={0} h
        unhour={0} h
        uwminute=one~{0} minut|other~{0} minuts
        usminute={0} min
        unminute={0} min
        uwsecond=one~{0} segon|other~{0} segons
        ussecond={0} s
        unsecond={0} s
        uwmillisecond=one~{0} mil·lisegon|other~{0} mil·lisegons
        usmillisecond={0} ms
        unmillisecond={0} ms
        uwmicrosecond=one~{0} microsegon|other~{0} microsegons
        usmicrosecond={0} μs
        unmicrosecond={0} μs
        uwnanosecond=one~{0} nanosegon|other~{0} nanosegons
        usnanosecond={0} ns
        unnanosecond={0} ns
        uwbyte=one~{0} byte|other~{0} bytes
        usbyte={0} B
        unbyte={0} B
        uwkilobyte=one~{0} kilobyte|other~{0} kilobytes
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte=one~{0} megabyte|other~{0} megabytes
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte=one~{0} gigabyte|other~{0} gigabytes
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte=one~{0} terabyte|other~{0} terabytes
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte=one~{0} petabyte|other~{0} petabytes
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        las={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lan={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        low={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        los={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        lon={0} o {1}|{0}, {1}|{0}, {1}|{0} o {1}
        luw={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lus={0} i {1}|{0}, {1}|{0}, {1}|{0} i {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=USD|$|dòlar dels Estats Units|one~dòlar dels Estats Units;other~dòlars dels Estats Units
        cEUR=€|€|euro|one~euro;other~euros
        cGBP=£|£|lliura esterlina|one~lliura esterlina;other~lliures esterlines
        cJPY=¥|¥|ien|one~ien;other~iens
        cBRL=BRL|R$|real brasiler|one~real brasiler;other~reals brasilers
        cCNY=CNY|¥|iuan|one~iuan;other~iuans
        cINR=₹|₹|rupia índia|one~rupia índia;other~rupies índies
        cCAD=CAD|$|dòlar canadenc|one~dòlar canadenc;other~dòlars canadencs
        cAUD=AU$|$|dòlar australià|one~dòlar australià;other~dòlars australians
        cMXN=MXN|$|peso mexicà|one~peso mexicà;other~pesos mexicans
        cKRW=₩|₩|won sud-coreà|one~won sud-coreà;other~wons sud-coreans
        cCHF=CHF||franc suís|one~franc suís;other~francs suïssos
        cSEK=SEK|kr|corona sueca|one~corona sueca;other~corones sueques
        cNOK=NOK|kr|corona noruega|one~corona noruega;other~corones noruegues
        cDKK=DKK|kr|corona danesa|one~corona danesa;other~corones daneses
        cPLN=PLN|zł|zloty|one~zloty;other~zlote
        cCZK=CZK|Kč|corona txeca|one~corona txeca;other~corones txeques
        cHUF=HUF|Ft|fòrint|one~fòrint;other~fòrints
        cTRY=TRY|₺|lira turca|one~lira turca;other~lires turques
        cRUB=RUB|₽|ruble|one~ruble;other~rubles
        cUAH=UAH|₴|hrívnia|one~hrívnia;other~hrívnies
        cILS=₪|₪|nou xéquel israelià|one~nou xéquel israelià;other~nous xéquels israelians
        cZAR=ZAR|R|rand sud-africà|one~rand sud-africà;other~rands sud-africans
        cARS=ARS|$|peso argentí|one~peso argentí;other~pesos argentins
        cCLP=CLP|$|peso xilè|one~peso xilè;other~pesos xilens
        cCOP=COP|$|peso colombià|one~peso colombià;other~pesos colombians
        cPEN=PEN||sol|one~sol;other~sols
        cNZD=NZ$|$|dòlar neozelandès|one~dòlar neozelandès;other~dòlars neozelandesos
        cHKD=HK$|$|dòlar de Hong Kong|one~dòlar de Hong Kong;other~dòlars de Hong Kong
        cSGD=SGD|$|dòlar de Singapur|one~dòlar de Singapur;other~dòlars de Singapur
        cTWD=NT$|$|nou dòlar de Taiwan|one~nou dòlar de Taiwan;other~nous dòlars de Taiwan
        cTHB=฿|฿|baht|one~baht;other~bahts
        cIDR=IDR|Rp|rupia indonèsia|one~rupia indonèsia;other~rupies indonèsies
        cMYR=MYR|RM|ringgit|one~ringgit;other~ringgits
        cPHP=PHP|₱|peso filipí|one~peso filipí;other~pesos filipins
        cVND=₫|₫|dong vietnamita|one~dong vietnamita;other~dongs vietnamites
        cSAR=SAR||rial saudita|one~rial saudita;other~rials saudites
        cAED=AED||dírham dels Emirats Àrabs Units|one~dírham dels Emirats Àrabs Units;other~dírhams dels Emirats Àrabs Units
        cEGP=EGP|E£|lliura egípcia|one~lliura egípcia;other~lliures egípcies
        cNGN=NGN|₦|naira nigerià|one~naira nigerià;other~naires nigerians
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Hora de: {0}|Hora estàndard, {0}|Hora d’estiu, {0}
        zAmerica_Eastern=Hora oriental d’Amèrica del Nord|Hora estàndard oriental d’Amèrica del Nord|Hora d’estiu oriental d’Amèrica del Nord|||
        zAmerica_Central=Hora central d’Amèrica del Nord|Hora estàndard central d’Amèrica del Nord|Hora d’estiu central d’Amèrica del Nord|||
        zAmerica_Mountain=Hora de muntanya d’Amèrica del Nord|Hora estàndard de muntanya d’Amèrica del Nord|Hora d’estiu de muntanya d’Amèrica del Nord|||
        zAmerica_Pacific=Hora del Pacífic d’Amèrica del Nord|Hora estàndard del Pacífic d’Amèrica del Nord|Hora d’estiu del Pacífic d’Amèrica del Nord|||
        zAlaska=Hora d’Alaska|Hora estàndard d’Alaska|Hora d’estiu d’Alaska|||
        zHawaii_Aleutian=Hora de Hawaii-Aleutianes|Hora estàndard de Hawaii-Aleutianes|Hora d’estiu de Hawaii-Aleutianes|||
        zAtlantic=Hora de l’Atlàntic|Hora estàndard de l’Atlàntic|Hora d’estiu de l’Atlàntic|||
        zBrasilia=Hora de Brasília|Hora estàndard de Brasília|Hora d’estiu de Brasília|||
        zArgentina=Hora de l’Argentina|Hora estàndard de l’Argentina|Hora d’estiu de l’Argentina|||
        zChile=Hora de Xile|Hora estàndard de Xile|Hora d’estiu de Xile|||
        zColombia=Hora de Colòmbia|Hora estàndard de Colòmbia|Hora d’estiu de Colòmbia|||
        zGMT=|Hora del meridià de Greenwich|||GMT|
        zEurope_Western=Hora d’Europa occidental|Hora estàndard d’Europa occidental|Hora d’estiu d’Europa occidental|WET|WET|WEST
        zEurope_Central=Hora d’Europa central|Hora estàndard d’Europa central|Hora d’estiu d’Europa central|CET|CET|CEST
        zEurope_Eastern=Hora d’Europa oriental|Hora estàndard d’Europa oriental|Hora d’estiu d’Europa oriental|EET|EET|EEST
        zMoscow=Hora de Moscou|Hora estàndard de Moscou|Hora d’estiu de Moscou|||
        zIsrael=Hora d’Israel|Hora estàndard d’Israel|Hora d’estiu d’Israel|||
        zGulf=|Hora estàndard del Golf||||
        zIndia=|Hora de l’Índia||||
        zPakistan=Hora del Pakistan|Hora estàndard del Pakistan|Hora d’estiu del Pakistan|||
        zIndochina=|Hora de l’Indoxina||||
        zChina=Hora de la Xina|Hora estàndard de la Xina|Hora d’estiu de la Xina|||
        zHong_Kong=Hora de Hong Kong|Hora estàndard de Hong Kong|Hora d’estiu de Hong Kong|||
        zSingapore=|Hora de Singapur||||
        zJapan=Hora del Japó|Hora estàndard del Japó|Hora d’estiu del Japó|||
        zKorea=Hora de Corea|Hora estàndard de Corea|Hora d’estiu de Corea|||
        zAustralia_Western=Hora d’Austràlia occidental|Hora estàndard d’Austràlia occidental|Hora d’estiu d’Austràlia occidental|||
        zAustralia_Central=Hora d’Austràlia central|Hora estàndard d’Austràlia central|Hora d’estiu d’Austràlia central|||
        zAustralia_Eastern=Hora d’Austràlia oriental|Hora estàndard d’Austràlia oriental|Hora d’estiu d’Austràlia oriental|||
        zLord_Howe=Hora de Lord Howe|Hora estàndard de Lord Howe|Horari d’estiu de Lord Howe|||
        zNew_Zealand=Hora de Nova Zelanda|Hora estàndard de Nova Zelanda|Hora d’estiu de Nova Zelanda|||
        zAfrica_Southern=|Hora estàndard de l’Àfrica meridional||||
        zAfrica_Western=Hora de l’Àfrica occidental|Hora estàndard de l’Àfrica occidental|Hora d’estiu de l’Àfrica occidental|||
        zAfrica_Eastern=|Hora de l’Àfrica oriental||||
        zOwn=Temps universal coordinat|Hora d’estiu britànica|Hora estàndard d’Irlanda|
        Nl=aa~àfar|af~afrikaans|am~amhàric|ar~àrab|as~assamès|az~àzeri|be~belarús|bg~búlgar|bn~bengalí|bo~tibetà|bs~bosnià|ca~català|cs~txec|cy~gal·lès|da~danès|de~alemany|el~grec|en~anglès|eo~esperanto|es~espanyol|et~estonià|eu~basc|fa~persa|fi~finès|fil~filipí|fr~francès|ga~irlandès|gl~gallec|gu~gujarati|he~hebreu|hi~hindi|hr~croat|hu~hongarès|hy~armeni|id~indonesi|is~islandès|it~italià|ja~japonès|jv~javanès|ka~georgià|kk~kazakh|km~khmer|kn~kannada|ko~coreà|ku~kurd|ky~kirguís|la~llatí|lb~luxemburguès|lo~laosià|lt~lituà|lv~letó|mg~malgaix|mi~maori|mk~macedoni|ml~malaiàlam|mn~mongol|mr~marathi|ms~malai|mt~maltès|my~birmà|nb~noruec bokmål|ne~nepalès|nl~neerlandès|nn~noruec nynorsk|no~noruec|or~oriya|pa~panjabi|pl~polonès|ps~paixtu|pt~portuguès|qu~quítxua|ro~romanès|ru~rus|rw~ruandès|sa~sànscrit|sd~sindi|si~singalès|sk~eslovac|sl~eslovè|so~somali|sq~albanès|sr~serbi|su~sondanès|sv~suec|sw~suahili|ta~tàmil|te~telugu|tg~tadjik|th~tai|tk~turcman|tl~tagal|tr~turc|tt~tàtar|ug~uigur|uk~ucraïnès|ur~urdú|uz~uzbek|vi~vietnamita|wo~wòlof|xh~xosa|yi~ídix|yo~ioruba|yue~cantonès|zh~xinès|zh_Hans~xinès simplificat|zh_Hant~xinès tradicional|zu~zulu
        cXXX=¤|¤|moneda desconeguda
        Nv=ordinador
        Ns=Latn~llatí|Cyrl~ciríl·lic|Arab~àrab|Hans~han simplificat|Hant~han tradicional|Jpan~japonès|Kore~coreà|Grek~grec|Hebr~hebreu|Deva~devanagari|Thai~tailandès
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=«|»|“|”
        aa=a. m.|p. m.
        """#
    private static let id = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00
        ks=0 rb|00 rb|000 rb|0 jt|00 jt|000 jt|0 M|00 M|000 M|0 T|00 T|000 T
        kl=0 ribu|00 ribu|000 ribu|0 juta|00 juta|000 juta|0 miliar|00 miliar|000 miliar|0 triliun|00 triliun|000 triliun
        Mw=Januari|Februari|Maret|April|Mei|Juni|Juli|Agustus|September|Oktober|November|Desember
        Ma=Jan|Feb|Mar|Apr|Mei|Jun|Jul|Agu|Sep|Okt|Nov|Des
        Mn=J|F|M|A|M|J|J|A|S|O|N|D
        Ew=Minggu|Senin|Selasa|Rabu|Kamis|Jumat|Sabtu
        Ea=Min|Sen|Sel|Rab|Kam|Jum|Sab
        En=M|S|S|R|K|J|S
        Es=Min|Sen|Sel|Rab|Kam|Jum|Sab
        Qw=Kuartal ke-1|Kuartal ke-2|Kuartal ke-3|Kuartal ke-4
        Qa=K1|K2|K3|K4
        Qn=1|2|3|4
        Gw=Sebelum Masehi|Masehi
        Ga=SM|M
        Gn=SM|M
        Ba=afternoon1~siang|evening1~sore|morning1~pagi|night1~malam|noon~tengah hari
        cap=1
        aw=AM|PM
        an=AM|PM
        D=HH.mm.ss zzzz|HH.mm.ss z|HH.mm.ss|HH.mm|EEEE, dd MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        Dt={1} 'pukul' {0}|{1} 'pukul' {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~ccc|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E HH.mm|EHms~E HH.mm.ss|Ed~E, d|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH.mm|Hms~HH.mm.ss|Hmsv~HH.mm.ss v|Hmv~HH.mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|Md~d/M|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss. a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~M/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|era|tahun|kuartal|bulan|minggu|hari dalam seminggu|hari|jam|menit|detik|zona waktu
        rwyear=-1~tahun lalu|0~tahun ini|1~tahun depan|+other~dalam {0} tahun|-other~{0} tahun yang lalu
        rsyear=-1~thn lalu|0~thn ini|1~thn depan|+other~dlm {0} thn|-other~{0} thn lalu
        rnyear=-1~thn lalu|0~thn ini|1~thn depan|+other~dlm {0} thn|-other~{0} thn lalu
        rwmonth=-1~bulan lalu|0~bulan ini|1~bulan depan|+other~dalam {0} bulan|-other~{0} bulan yang lalu
        rsmonth=-1~bln lalu|0~bln ini|1~bln berikutnya|+other~dlm {0} bln|-other~{0} bln lalu
        rnmonth=-1~bln lalu|0~bln ini|1~bln berikutnya|+other~dlm {0} bln|-other~{0} bln lalu
        rwweek=-1~minggu lalu|0~minggu ini|1~minggu depan|+other~dalam {0} minggu|-other~{0} minggu yang lalu
        rsweek=-1~mgg lalu|0~mgg ini|1~mgg depan|+other~dlm {0} mgg|-other~{0} mgg lalu
        rnweek=-1~mgg lalu|0~mgg ini|1~mgg depan|+other~dlm {0} mgg|-other~{0} mgg lalu
        rwday=-1~kemarin|-2~kemarin lusa|0~hari ini|1~besok|2~lusa|+other~dalam {0} hari|-other~{0} hari yang lalu
        rsday=-1~kemarin|-2~selumbari|0~hari ini|1~besok|2~lusa|+other~dalam {0} h|-other~{0} h lalu
        rnday=-1~kemarin|-2~selumbari|0~hari ini|1~besok|2~lusa|+other~dalam {0} h|-other~{0} h lalu
        rwhour=0~jam ini|+other~dalam {0} jam|-other~{0} jam yang lalu
        rshour=0~jam ini|+other~dalam {0} jam|-other~{0} jam lalu
        rnhour=0~jam ini|+other~dlm {0} jam|-other~{0} jam lalu
        rwminute=0~menit ini|+other~dalam {0} menit|-other~{0} menit yang lalu
        rsminute=0~mnt ini|+other~dlm {0} mnt|-other~{0} mnt lalu
        rnminute=0~mnt ini|+other~dlm {0} mnt|-other~{0} mnt lalu
        rwsecond=0~sekarang|+other~dalam {0} detik|-other~{0} detik yang lalu
        rssecond=0~sekarang|+other~dlm {0} dtk|-other~{0} dtk lalu
        rnsecond=0~sekarang|+other~dlm {0} dtk|-other~{0} dtk lalu
        rwquarter=-1~Kuartal lalu|0~kuartal ini|1~kuartal berikutnya|+other~dalam {0} kuartal|-other~{0} kuartal yang lalu
        rsquarter=-1~krtl lalu|0~krtl ini|1~krtl berikutnya|+other~dlm {0} krtl.|-other~{0} krtl. lalu
        rnquarter=-1~krtl lalu|0~krtl ini|1~krtl berikutnya|+other~dlm {0} krtl.|-other~{0} krtl. lalu
        uwyear={0} tahun
        usyear={0} thn
        unyear={0} thn
        uwmonth={0} bulan
        usmonth={0} bln
        unmonth={0} bln
        uwweek={0} minggu
        usweek={0} mgg
        unweek={0} mgg
        uwday={0} hari
        usday={0} hr
        unday={0} hr
        uwhour={0} jam
        ushour={0} j
        unhour={0} j
        uwminute={0} menit
        usminute={0} mnt
        unminute={0}m
        uwsecond={0} detik
        ussecond={0} dtk
        unsecond={0} dtk
        uwmillisecond={0} milidetik
        usmillisecond={0} md
        unmillisecond={0} md
        uwmicrosecond={0} mikrodetik
        usmicrosecond={0} μd
        unmicrosecond={0} μd
        uwnanosecond={0} nanodetik
        usnanosecond={0} ndtk
        unnanosecond={0} ndtk
        uwbyte={0} bita
        usbyte={0} bita
        unbyte={0} B
        uwkilobyte={0} kilobita
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabita
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabita
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabita
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} petabita
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} dan {1}|{0}, {1}|{0}, {1}|{0}, dan {1}
        las={0} dan {1}|{0}, {1}|{0}, {1}|{0}, dan {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} atau {1}|{0}, {1}|{0}, {1}|{0}, atau {1}
        los={0} atau {1}|{0}, {1}|{0}, {1}|{0}, atau {1}
        lon={0} atau {1}|{0}, {1}|{0}, {1}|{0}, atau {1}
        luw={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|Dolar Amerika Serikat|
        cEUR=€|€|Euro|
        cGBP=£|£|Pound Inggris|
        cJPY=JP¥|¥|Yen Jepang|
        cBRL=R$|R$|Real Brasil|
        cCNY=CN¥|¥|Yuan Tiongkok|
        cINR=Rs|₹|Rupee India|
        cCAD=CA$|$|Dolar Kanada|
        cAUD=AU$|$|Dolar Australia|
        cMXN=MX$|$|Peso Meksiko|
        cKRW=₩|₩|Won Korea Selatan|
        cCHF=CHF||Franc Swiss|
        cSEK=SEK|kr|Krona Swedia|
        cNOK=NOK|kr|Krone Norwegia|
        cDKK=DKK|kr|Krone Denmark|
        cPLN=PLN|zł|Zloty Polandia|
        cCZK=CZK|Kč|Koruna Ceko|
        cHUF=HUF|Ft|Forint Hungaria|
        cTRY=TRY|₺|Lira Turki|
        cRUB=RUB|₽|Rubel Rusia|
        cUAH=UAH|₴|Hryvnia Ukraina|
        cILS=₪|₪|Shekel Baru Israel|
        cZAR=ZAR|R|Rand Afrika Selatan|
        cARS=ARS|$|Peso Argentina|
        cCLP=CLP|$|Peso Cile|
        cCOP=COP|$|Peso Kolombia|
        cPEN=PEN||Sol Peru|
        cNZD=NZ$|$|Dolar Selandia Baru|
        cHKD=HK$|$|Dolar Hong Kong|
        cSGD=SGD|$|Dolar Singapura|
        cTWD=NT$|NT$|Dolar Baru Taiwan|
        cTHB=฿|฿|Baht Thailand|
        cIDR=Rp|Rp|Rupiah Indonesia|
        cMYR=MYR|RM|Ringgit Malaysia|
        cPHP=PHP|₱|Peso Filipina|
        cVND=₫|₫|Dong Vietnam|
        cSAR=SAR||Riyal Arab Saudi|
        cAED=AED||Dirham Uni Emirat Arab|
        cEGP=EGP|E£|Pound Mesir|
        cNGN=NGN|₦|Naira Nigeria|
        cp={0} {1}
        z=GMT{0}|GMT|+HH.mm;-HH.mm|Waktu {0}|Waktu Standar {0}|Waktu Musim Panas {0}
        zAmerica_Eastern=Waktu Timur|Waktu Standar Timur|Waktu Musim Panas Timur|ET|EST|EDT
        zAmerica_Central=Waktu Tengah|Waktu Standar Tengah|Waktu Musim Panas Tengah|CT|CST|CDT
        zAmerica_Mountain=Waktu Pegunungan|Waktu Standar Pegunungan|Waktu Musim Panas Pegunungan|MT|MST|MDT
        zAmerica_Pacific=Waktu Pasifik|Waktu Standar Pasifik|Waktu Musim Panas Pasifik|PT|PST|PDT
        zAlaska=Waktu Alaska|Waktu Standar Alaska|Waktu Musim Panas Alaska|AKT|AKST|AKDT
        zHawaii_Aleutian=Waktu Hawaii-Aleutian|Waktu Standar Hawaii-Aleutian|Waktu Musim Panas Hawaii-Aleutian|HAT|HAST|HADT
        zAtlantic=Waktu Atlantik|Waktu Standar Atlantik|Waktu Musim Panas Atlantik|AT|AST|ADT
        zBrasilia=Waktu Brasil|Waktu Standar Brasil|Waktu Musim Panas Brasil|||
        zArgentina=Waktu Argentina|Waktu Standar Argentina|Waktu Musim Panas Argentina|||
        zChile=Waktu Cile|Waktu Standar Cile|Waktu Musim Panas Cile|||
        zColombia=Waktu Kolombia|Waktu Standar Kolombia|Waktu Musim Panas Kolombia|||
        zGMT=|Greenwich Mean Time||||
        zEurope_Western=Waktu Eropa Barat|Waktu Standar Eropa Barat|Waktu Musim Panas Eropa Barat|||
        zEurope_Central=Waktu Eropa Tengah|Waktu Standar Eropa Tengah|Waktu Musim Panas Eropa Tengah|||
        zEurope_Eastern=Waktu Eropa Timur|Waktu Standar Eropa Timur|Waktu Musim Panas Eropa Timur|||
        zMoscow=Waktu Moskow|Waktu Standar Moskow|Waktu Musim Panas Moskow|||
        zIsrael=Waktu Israel|Waktu Standar Israel|Waktu Musim Panas Israel|||
        zGulf=|Waktu Standar Teluk||||
        zIndia=|Waktu India||||
        zPakistan=Waktu Pakistan|Waktu Standar Pakistan|Waktu Musim Panas Pakistan|||
        zIndochina=|Waktu Indochina||||
        zChina=Waktu Tiongkok|Waktu Standar Tiongkok|Waktu Musim Panas Tiongkok|||
        zHong_Kong=Waktu Hong Kong|Waktu Standar Hong Kong|Waktu Musim Panas Hong Kong|||
        zSingapore=|Waktu Standar Singapura||||
        zJapan=Waktu Jepang|Waktu Standar Jepang|Waktu Musim Panas Jepang|||
        zKorea=Waktu Korea|Waktu Standar Korea|Waktu Musim Panas Korea|||
        zAustralia_Western=Waktu Barat Australia|Waktu Standar Barat Australia|Waktu Musim Panas Barat Australia|||
        zAustralia_Central=Waktu Tengah Australia|Waktu Standar Tengah Australia|Waktu Musim Panas Tengah Australia|||
        zAustralia_Eastern=Waktu Timur Australia|Waktu Standar Timur Australia|Waktu Musim Panas Timur Australia|||
        zLord_Howe=Waktu Lord Howe|Waktu Standar Lord Howe|Waktu Musim Panas Lord Howe|||
        zNew_Zealand=Waktu Selandia Baru|Waktu Standar Selandia Baru|Waktu Musim Panas Selandia Baru|||
        zAfrica_Southern=|Waktu Standar Afrika Selatan||||
        zAfrica_Western=Waktu Afrika Barat|Waktu Standar Afrika Barat|Waktu Musim Panas Afrika Barat|||
        zAfrica_Eastern=|Waktu Afrika Timur||||
        zOwn=Waktu Universal Terkoordinasi|Waktu Musim Panas Inggris|Waktu Standar Irlandia|
        Nl=aa~Afar|af~Afrikaans|am~Amharik|ar~Arab|as~Assam|az~Azerbaijani|be~Belarusia|bg~Bulgar|bn~Bengali|bo~Tibet|bs~Bosnia|ca~Katalan|cs~Ceko|cy~Welsh|da~Dansk|de~Jerman|el~Yunani|en~Inggris|eo~Esperanto|es~Spanyol|et~Estonia|eu~Basque|fa~Persia|fi~Suomi|fil~Filipino|fr~Prancis|ga~Irlandia|gl~Galisia|gu~Gujarat|he~Ibrani|hi~Hindi|hr~Kroasia|hu~Magyar|hy~Armenia|id~Indonesia|is~Islandia|it~Italia|ja~Jepang|jv~Jawa|ka~Georgia|kk~Kazakh|km~Khmer|kn~Kannada|ko~Korea|ku~Kurdi|ky~Kirgiz|la~Latin|lb~Luksemburg|lo~Lao|lt~Lituania|lv~Latvia|mg~Malagasi|mi~Maori|mk~Makedonia|ml~Malayalam|mn~Mongolia|mr~Marathi|ms~Melayu|mt~Malta|my~Burma|nb~Bokmål Norsk|ne~Nepali|nl~Belanda|nn~Nynorsk Norsk|no~Norsk|or~Oriya|pa~Punjabi|pl~Polski|ps~Pashto|pt~Portugis|qu~Quechua|ro~Rumania|ru~Rusia|rw~Kinyarwanda|sa~Sanskerta|sd~Sindhi|si~Sinhala|sk~Slovak|sl~Slovenia|so~Somalia|sq~Albania|sr~Serbia|su~Sunda|sv~Swedia|sw~Swahili|ta~Tamil|te~Telugu|tg~Tajik|th~Thai|tk~Turkmen|tl~Tagalog|tr~Turki|tt~Tatar|ug~Uyghur|uk~Ukraina|ur~Urdu|uz~Uzbek|vi~Vietnam|wo~Wolof|xh~Xhosa|yi~Yiddish|yo~Yoruba|yue~Kanton|zh~Tionghoa|zu~Zulu
        cXXX=¤|¤|Mata Uang Tidak Dikenal
        Nv=Komputer
        Ns=Latn~Latin|Cyrl~Sirilik|Hans~Han Sederhana|Hant~Han Tradisional|Jpan~Jepang|Kore~Korea|Grek~Yunani|Hebr~Ibrani|Deva~Dewanagari
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let vi = #"""
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        ks=0 N|00 N|000 N|0 Tr|00 Tr|000 Tr|0 T|00 T|000 T|0 NT|00 NT|000 NT
        kl=0 nghìn|00 nghìn|000 nghìn|0 triệu|00 triệu|000 triệu|0 tỷ|00 tỷ|000 tỷ|0 nghìn tỷ|00 nghìn tỷ|000 nghìn tỷ
        Mw=tháng 1|tháng 2|tháng 3|tháng 4|tháng 5|tháng 6|tháng 7|tháng 8|tháng 9|tháng 10|tháng 11|tháng 12
        Lw=Tháng 1|Tháng 2|Tháng 3|Tháng 4|Tháng 5|Tháng 6|Tháng 7|Tháng 8|Tháng 9|Tháng 10|Tháng 11|Tháng 12
        Ma=thg 1|thg 2|thg 3|thg 4|thg 5|thg 6|thg 7|thg 8|thg 9|thg 10|thg 11|thg 12
        La=Tháng 1|Tháng 2|Tháng 3|Tháng 4|Tháng 5|Tháng 6|Tháng 7|Tháng 8|Tháng 9|Tháng 10|Tháng 11|Tháng 12
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=Chủ Nhật|Thứ Hai|Thứ Ba|Thứ Tư|Thứ Năm|Thứ Sáu|Thứ Bảy
        Ea=CN|Thứ 2|Thứ 3|Thứ 4|Thứ 5|Thứ 6|Thứ 7
        En=CN|T2|T3|T4|T5|T6|T7
        Es=CN|T2|T3|T4|T5|T6|T7
        Qw=Quý 1|Quý 2|Quý 3|Quý 4
        qw=quý 1|quý 2|quý 3|quý 4
        Qa=Q1|Q2|Q3|Q4
        Qn=1|2|3|4
        Gw=Trước Chúa Giáng Sinh|Sau Công Nguyên
        Ga=TCN|SCN
        Gn=TCN|CN
        Bw=afternoon1~chiều|evening1~tối|morning1~sáng|night1~đêm|noon~trưa
        Ba=afternoon1~chiều|evening1~tối|morning1~sáng|night1~đêm|noon~TR
        Bn=afternoon1~chiều|evening1~tối|morning1~sáng|night1~đêm|noon~tr
        aw=SA|CH
        an=s|c
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, 'ngày' d MMMM, y|'ngày' d MMMM, y|'ngày' d MMM, y|d/M/yy|{0} {1}|{0} {1}|{0} {1}|{0} {1}|{0} {1}
        Dt='lúc' {0} {1}|'lúc' {0} {1}|{0} {1}|{0} {1}
        S=Bh~h 'giờ' B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~h:mm B, E|EBhms~h:mm:ss B, E|EHm~HH:mm, E|EHms~HH:mm:ss, E|Ed~E, d|Ehm~h:mm a, E|Ehms~h:mm:ss a, E|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM, y G|GyMMMd~d MMM, y G|GyMd~d/M/y G|H~HH 'giờ'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd-MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|mmss~mm:ss|ms~mm:ss|y~y|yM~M/y|yMEd~E, d/M/y|yMM~'tháng' MM, y|yMMM~MMM y|yMMMEd~E, d MMM, y|yMMMM~MMMM 'năm' y|yMMMd~d MMM, y|yMMdd~dd/MM/y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ 'năm' y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|thời đại|Năm|Quý|Tháng|Tuần|ngày trong tuần|Ngày|Giờ|Phút|Giây|Múi giờ
        rwyear=-1~năm ngoái|0~năm nay|1~năm sau|+other~sau {0} năm nữa|-other~{0} năm trước
        rsyear=-1~năm ngoái|0~năm nay|1~năm sau|+other~sau {0} năm nữa|-other~{0} năm trước
        rnyear=-1~năm ngoái|0~năm nay|1~năm sau|+other~sau {0} năm nữa|-other~{0} năm trước
        rwmonth=-1~tháng trước|0~tháng này|1~tháng sau|+other~sau {0} tháng nữa|-other~{0} tháng trước
        rsmonth=-1~tháng trước|0~tháng này|1~tháng sau|+other~sau {0} tháng nữa|-other~{0} tháng trước
        rnmonth=-1~tháng trước|0~tháng này|1~tháng sau|+other~sau {0} tháng nữa|-other~{0} tháng trước
        rwweek=-1~tuần trước|0~tuần này|1~tuần sau|+other~sau {0} tuần nữa|-other~{0} tuần trước
        rsweek=-1~tuần trước|0~tuần này|1~tuần sau|+other~sau {0} tuần nữa|-other~{0} tuần trước
        rnweek=-1~tuần trước|0~tuần này|1~tuần sau|+other~sau {0} tuần nữa|-other~{0} tuần trước
        rwday=-1~Hôm qua|-2~Hôm kia|0~Hôm nay|1~Ngày mai|2~Ngày kia|+other~sau {0} ngày nữa|-other~{0} ngày trước
        rsday=-1~hôm qua|-2~Hôm kia|0~hôm nay|1~ngày mai|2~Ngày kia|+other~sau {0} ngày nữa|-other~{0} ngày trước
        rnday=-1~hôm qua|-2~Hôm kia|0~hôm nay|1~ngày mai|2~Ngày kia|+other~sau {0} ngày nữa|-other~{0} ngày trước
        rwhour=0~giờ này|+other~sau {0} giờ nữa|-other~{0} giờ trước
        rshour=0~giờ này|+other~sau {0} giờ nữa|-other~{0} giờ trước
        rnhour=0~giờ này|+other~sau {0} giờ nữa|-other~{0} giờ trước
        rwminute=0~phút này|+other~sau {0} phút nữa|-other~{0} phút trước
        rsminute=0~phút này|+other~sau {0} phút nữa|-other~{0} phút trước
        rnminute=0~phút này|+other~sau {0} phút nữa|-other~{0} phút trước
        rwsecond=0~bây giờ|+other~sau {0} giây nữa|-other~{0} giây trước
        rssecond=0~bây giờ|+other~sau {0} giây nữa|-other~{0} giây trước
        rnsecond=0~bây giờ|+other~sau {0} giây nữa|-other~{0} giây trước
        rwquarter=-1~quý trước|0~quý này|1~quý sau|+other~sau {0} quý nữa|-other~{0} quý trước
        rsquarter=-1~quý trước|0~quý này|1~quý sau|+other~sau {0} quý nữa|-other~{0} quý trước
        rnquarter=-1~quý trước|0~quý này|1~quý sau|+other~sau {0} quý nữa|-other~{0} quý trước
        uwyear={0} năm
        usyear={0} năm
        unyear={0}năm
        uwmonth={0} tháng
        usmonth={0} tháng
        unmonth={0}tháng
        uwweek={0} tuần
        usweek={0} tuần
        unweek={0}tuần
        uwday={0} ngày
        usday={0} ngày
        unday={0}ngày
        uwhour={0} giờ
        ushour={0} giờ
        unhour={0}g
        uwminute={0} phút
        usminute={0} phút
        unminute={0}ph
        uwsecond={0} giây
        ussecond={0} giây
        unsecond={0}gi
        uwmillisecond={0} mili giây
        usmillisecond={0} mili giây
        unmillisecond={0}miligiây
        uwmicrosecond={0} micrô giây
        usmicrosecond={0} micrô giây
        unmicrosecond={0} micrô giây
        uwnanosecond={0} nano giây
        usnanosecond={0} nano giây
        unnanosecond={0} nano giây
        uwbyte={0} byte
        usbyte={0} byte
        unbyte={0} B
        uwkilobyte={0} kilobyte
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0} megabyte
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0} gigabyte
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0} terabyte
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0} PB
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0} và {1}|{0}, {1}|{0}, {1}|{0} và {1}
        las={0} và {1}|{0}, {1}|{0}, {1}|{0} và {1}
        lan={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        low={0} hoặc {1}|{0}, {1}|{0}, {1}|{0} hoặc {1}
        los={0} hoặc {1}|{0}, {1}|{0}, {1}|{0} hoặc {1}
        lon={0} hoặc {1}|{0}, {1}|{0}, {1}|{0} hoặc {1}
        luw={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lus={0}, {1}|{0}, {1}|{0}, {1}|{0}, {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|Đô la Mỹ|đô la Mỹ
        cEUR=€|€|Euro|euro
        cGBP=£|£|Bảng Anh|bảng Anh
        cJPY=¥|¥|Yên Nhật|yên Nhật
        cBRL=R$|R$|Real Braxin|real Braxin
        cCNY=CN¥|¥|Nhân dân tệ|nhân dân tệ
        cINR=₹|₹|Rupee Ấn Độ|
        cCAD=CA$|$|Đô la Canada|đô la Canada
        cAUD=AU$|$|Đô la Australia|
        cMXN=MX$|$|Peso Mexico|peso Mexico
        cKRW=₩|₩|Won Hàn Quốc|won Hàn Quốc
        cCHF=CHF||Franc Thụy sĩ|franc Thụy sĩ
        cSEK=SEK|kr|Krona Thụy Điển|krona Thụy Điển
        cNOK=NOK|kr|Krone Na Uy|krone Na Uy
        cDKK=DKK|kr|Krone Đan Mạch|krone Đan Mạch
        cPLN=PLN|zł|Zloty Ba Lan|zloty Ba Lan
        cCZK=CZK|Kč|Koruna Cộng hòa Séc|koruna Cộng hòa Séc
        cHUF=HUF|Ft|Forint Hungary|forint Hungary
        cTRY=TRY|₺|Lia Thổ Nhĩ Kỳ|
        cRUB=RUB|₽|Rúp Nga|rúp Nga
        cUAH=UAH|₴|Hryvnia Ukraina|hryvnia Ukraina
        cILS=₪|₪|Sheqel Israel mới|sheqel Israel mới
        cZAR=ZAR|R|Rand Nam Phi|rand Nam Phi
        cARS=ARS|$|Peso Argentina|peso Argentina
        cCLP=CLP|$|Peso Chile|peso Chile
        cCOP=COP|$|Peso Colombia|peso Colombia
        cPEN=PEN||Sol Peru|sol Peru
        cNZD=NZ$|$|Đô la New Zealand|đô la New Zealand
        cHKD=HK$|$|Đô la Hồng Kông|đô la Hồng Kông
        cSGD=SGD|$|Đô la Singapore|đô la Singapore
        cTWD=NT$|NT$|Đô la Đài Loan mới|đô la Đài Loan mới
        cTHB=฿|฿|Bạt Thái Lan|bạt Thái Lan
        cIDR=IDR|Rp|Rupiah Indonesia|rupiah Indonesia
        cMYR=MYR|RM|Ringgit Malaysia|ringgit Malaysia
        cPHP=PHP|₱|Peso Philipin|peso Philipin
        cVND=₫|₫|Đồng Việt Nam|đồng Việt Nam
        cSAR=SAR||Riyal Ả Rập Xê-út|riyal Ả Rập Xê-út
        cAED=AED||Dirham UAE|dirham UAE
        cEGP=EGP|E£|Bảng Ai Cập|bảng Ai Cập
        cNGN=NGN|₦|Naira Nigeria|naira Nigeria
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|Giờ {0}|Giờ chuẩn {0}|Giờ mùa hè {0}
        zAmerica_Eastern=Giờ miền Đông|Giờ chuẩn miền Đông|Giờ mùa hè miền Đông|ET|EST|EDT
        zAmerica_Central=Giờ miền Trung|Giờ chuẩn miền Trung|Giờ mùa hè miền Trung|CT|CST|CDT
        zAmerica_Mountain=Giờ miền núi|Giờ chuẩn miền núi|Giờ mùa hè miền núi|MT|MST|MDT
        zAmerica_Pacific=Giờ Thái Bình Dương|Giờ chuẩn Thái Bình Dương|Giờ mùa hè Thái Bình Dương|PT|PST|PDT
        zAlaska=Giờ Alaska|Giờ Chuẩn Alaska|Giờ Mùa Hè Alaska|AKT|AKST|AKDT
        zHawaii_Aleutian=Giờ Hawaii-Aleut|Giờ Chuẩn Hawaii-Aleut|Giờ Mùa Hè Hawaii-Aleut|HAT|HAST|HADT
        zAtlantic=Giờ Đại Tây Dương|Giờ Chuẩn Đại Tây Dương|Giờ mùa hè Đại Tây Dương|AT|AST|ADT
        zBrasilia=Giờ Brasilia|Giờ Chuẩn Brasilia|Giờ Mùa Hè Brasilia|||
        zArgentina=Giờ Argentina|Giờ Chuẩn Argentina|Giờ Mùa Hè Argentina|||
        zChile=Giờ Chile|Giờ Chuẩn Chile|Giờ Mùa Hè Chile|||
        zColombia=Giờ Colombia|Giờ Chuẩn Colombia|Giờ Mùa Hè Colombia|||
        zGMT=|Giờ Trung bình Greenwich||||
        zEurope_Western=Giờ Tây Âu|Giờ Chuẩn Tây Âu|Giờ mùa hè Tây Âu|||
        zEurope_Central=Giờ Trung Âu|Giờ chuẩn Trung Âu|Giờ mùa hè Trung Âu|||
        zEurope_Eastern=Giờ Đông Âu|Giờ chuẩn Đông Âu|Giờ mùa hè Đông Âu|||
        zMoscow=Giờ Matxcơva|Giờ Chuẩn Matxcơva|Giờ Mùa Hè Matxcơva|||
        zIsrael=Giờ Israel|Giờ Chuẩn Israel|Giờ Mùa Hè Israel|||
        zGulf=|Giờ Chuẩn Vùng Vịnh||||
        zIndia=|Giờ Chuẩn Ấn Độ||||
        zPakistan=Giờ Pakistan|Giờ Chuẩn Pakistan|Giờ Mùa Hè Pakistan|||
        zIndochina=|Giờ Đông Dương||||
        zChina=Giờ Trung Quốc|Giờ Chuẩn Trung Quốc|Giờ Mùa Hè Trung Quốc|||
        zHong_Kong=Giờ Hồng Kông|Giờ Chuẩn Hồng Kông|Giờ Mùa Hè Hồng Kông|||
        zSingapore=|Giờ Singapore||||
        zJapan=Giờ Nhật Bản|Giờ Chuẩn Nhật Bản|Giờ Mùa Hè Nhật Bản|||
        zKorea=Giờ Hàn Quốc|Giờ Chuẩn Hàn Quốc|Giờ Mùa Hè Hàn Quốc|||
        zAustralia_Western=Giờ Miền Tây Australia|Giờ Chuẩn Miền Tây Australia|Giờ Mùa Hè Miền Tây Australia|||
        zAustralia_Central=Giờ Miền Trung Australia|Giờ Chuẩn Miền Trung Australia|Giờ Mùa Hè Miền Trung Australia|||
        zAustralia_Eastern=Giờ Miền Đông Australia|Giờ Chuẩn Miền Đông Australia|Giờ Mùa Hè Miền Đông Australia|||
        zLord_Howe=Giờ Lord Howe|Giờ Chuẩn Lord Howe|Giờ Mùa Hè Lord Howe|||
        zNew_Zealand=Giờ New Zealand|Giờ Chuẩn New Zealand|Giờ Mùa Hè New Zealand|||
        zAfrica_Southern=|Giờ Chuẩn Nam Phi||||
        zAfrica_Western=Giờ Tây Phi|Giờ Chuẩn Tây Phi|Giờ Mùa Hè Tây Phi|||
        zAfrica_Eastern=|Giờ Đông Phi||||
        zOwn=Giờ Phối hợp Quốc tế|Giờ Mùa Hè Anh|Giờ chuẩn Ai-len|
        Nl=aa~Tiếng Afar|af~Tiếng Hà Lan (Nam Phi)|am~Tiếng Amharic|ar~Tiếng Ả Rập|as~Tiếng Assam|az~Tiếng Azerbaijan|be~Tiếng Belarus|bg~Tiếng Bulgaria|bn~Tiếng Bangla|bo~Tiếng Tây Tạng|bs~Tiếng Bosnia|ca~Tiếng Catalan|cs~Tiếng Séc|cy~Tiếng Wales|da~Tiếng Đan Mạch|de~Tiếng Đức|el~Tiếng Hy Lạp|en~Tiếng Anh|eo~Tiếng Quốc Tế Ngữ|es~Tiếng Tây Ban Nha|et~Tiếng Estonia|eu~Tiếng Basque|fa~Tiếng Ba Tư|fi~Tiếng Phần Lan|fil~Tiếng Philippines|fr~Tiếng Pháp|ga~Tiếng Ireland|gl~Tiếng Galician|gu~Tiếng Gujarati|he~Tiếng Do Thái|hi~Tiếng Hindi|hr~Tiếng Croatia|hu~Tiếng Hungary|hy~Tiếng Armenia|id~Tiếng Indonesia|is~Tiếng Iceland|it~Tiếng Italy|ja~Tiếng Nhật|jv~Tiếng Java|ka~Tiếng Georgia|kk~Tiếng Kazakh|km~Tiếng Khmer|kn~Tiếng Kannada|ko~Tiếng Hàn|ku~Tiếng Kurd|ky~Tiếng Kyrgyz|la~Tiếng La-tinh|lb~Tiếng Luxembourg|lo~Tiếng Lào|lt~Tiếng Litva|lv~Tiếng Latvia|mg~Tiếng Malagasy|mi~Tiếng Māori|mk~Tiếng Macedonia|ml~Tiếng Malayalam|mn~Tiếng Mông Cổ|mr~Tiếng Marathi|ms~Tiếng Mã Lai|mt~Tiếng Malta|my~Tiếng Miến Điện|nb~Tiếng Na Uy (Bokmål)|ne~Tiếng Nepal|nl~Tiếng Hà Lan|nn~Tiếng Na Uy (Nynorsk)|no~Tiếng Na Uy|or~Tiếng Odia|pa~Tiếng Punjab|pl~Tiếng Ba Lan|ps~Tiếng Pashto|pt~Tiếng Bồ Đào Nha|qu~Tiếng Quechua|ro~Tiếng Romania|ru~Tiếng Nga|rw~Tiếng Kinyarwanda|sa~Tiếng Phạn|sd~Tiếng Sindhi|si~Tiếng Sinhala|sk~Tiếng Slovak|sl~Tiếng Slovenia|so~Tiếng Somali|sq~Tiếng Albania|sr~Tiếng Serbia|su~Tiếng Sunda|sv~Tiếng Thụy Điển|sw~Tiếng Swahili|ta~Tiếng Tamil|te~Tiếng Telugu|tg~Tiếng Tajik|th~Tiếng Thái|tk~Tiếng Turkmen|tl~Tiếng Tagalog|tr~Tiếng Thổ Nhĩ Kỳ|tt~Tiếng Tatar|ug~Tiếng Uyghur|uk~Tiếng Ukraina|ur~Tiếng Urdu|uz~Tiếng Uzbek|vi~Tiếng Việt|wo~Tiếng Wolof|xh~Tiếng Xhosa|yi~Tiếng Yiddish|yo~Tiếng Yoruba|yue~Tiếng Quảng Đông|zh~Tiếng Trung|zu~Tiếng Zulu
        cXXX=¤|¤|Tiền tệ chưa biết
        Nv=Máy tính
        Ns=Latn~Chữ La tinh|Cyrl~Chữ Kirin|Arab~Chữ Ả Rập|Hans~Chữ Hán giản thể|Hant~Chữ Hán phồn thể|Jpan~Chữ Nhật Bản|Kore~Chữ Hàn Quốc|Grek~Chữ Hy Lạp|Hebr~Chữ Do Thái|Deva~Chữ Devanagari|Thai~Chữ Thái
        Np={0} ({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let ja = #"""
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0|0万|00万|000万|0000万|0億|00億|000億|0000億|0兆|00兆|000兆|0000兆|0京|00京|000京|0000京
        Mw=1月|2月|3月|4月|5月|6月|7月|8月|9月|10月|11月|12月
        Ma=1月|2月|3月|4月|5月|6月|7月|8月|9月|10月|11月|12月
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=日曜日|月曜日|火曜日|水曜日|木曜日|金曜日|土曜日
        Ea=日|月|火|水|木|金|土
        En=日|月|火|水|木|金|土
        Es=日|月|火|水|木|金|土
        Qw=第1四半期|第2四半期|第3四半期|第4四半期
        Qa=Q1|Q2|Q3|Q4
        Qn=1|2|3|4
        Gw=紀元前|西暦
        Ga=紀元前|西暦
        Gn=BC|AD
        Ba=afternoon1~昼|evening1~夕方|morning1~朝|night1~夜|night2~夜中|noon~正午
        aw=午前|午後
        an=午前|午後
        D=H時mm分ss秒 zzzz|H:mm:ss z|H:mm:ss|H:mm|y年M月d日 EEEE|y年M月d日|y/MM/dd|y/MM/dd|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~BK時|Bhm~BK:mm|Bhms~BK:mm:ss|E~ccc|EBhm~E BK:mm|EBhms~E BK:mm:ss|EEEEd~d日EEEE|EHm~E H:mm|EHms~E H:mm:ss|Ed~d日(E)|Ehm~E aK:mm|Ehms~E aK:mm:ss|Gy~Gy年|GyMMM~Gy年M月|GyMMMEEEEd~Gy年M月d日 EEEE|GyMMMEd~Gy年M月d日(E)|GyMMMd~Gy年M月d日|GyMd~Gy/M/d|H~H時|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmv~H:mm v|M~M月|MEEEEd~M/dEEEE|MEd~M/d(E)|MMM~M月|MMMEEEEd~M月d日 EEEE|MMMEd~M月d日(E)|MMMMd~M月d日|MMMd~M月d日|Md~M/d|d~d日|h~aK時|hm~aK:mm|hms~aK:mm:ss|hmsv~aK:mm:ss v|hmv~aK:mm v|ms~mm:ss|y~y年|yM~y/M|yMEEEEd~y/M/dEEEE|yMEd~y/M/d(E)|yMM~y/MM|yMMM~y年M月|yMMMEEEEd~y年M月d日 EEEE|yMMMEd~y年M月d日(E)|yMMMM~y年M月|yMMMd~y年M月d日|yMd~y/M/d|yQQQ~y/QQQ|yQQQQ~y年QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|時代|年|四半期|月|週|曜日|日|時|分|秒|タイムゾーン
        rwyear=-1~昨年|0~今年|1~来年|+other~{0} 年後|-other~{0} 年前
        rsyear=-1~昨年|0~今年|1~来年|+other~{0} 年後|-other~{0} 年前
        rnyear=-1~昨年|0~今年|1~来年|+other~{0}年後|-other~{0}年前
        rwmonth=-1~先月|0~今月|1~来月|+other~{0} か月後|-other~{0} か月前
        rsmonth=-1~先月|0~今月|1~来月|+other~{0} か月後|-other~{0} か月前
        rnmonth=-1~先月|0~今月|1~来月|+other~{0}か月後|-other~{0}か月前
        rwweek=-1~先週|0~今週|1~来週|+other~{0} 週間後|-other~{0} 週間前
        rsweek=-1~先週|0~今週|1~来週|+other~{0} 週間後|-other~{0} 週間前
        rnweek=-1~先週|0~今週|1~来週|+other~{0}週間後|-other~{0}週間前
        rwday=-1~昨日|-2~一昨日|0~今日|1~明日|2~明後日|+other~{0} 日後|-other~{0} 日前
        rsday=-1~昨日|-2~一昨日|0~今日|1~明日|2~明後日|+other~{0} 日後|-other~{0} 日前
        rnday=-1~昨日|-2~一昨日|0~今日|1~明日|2~明後日|+other~{0}日後|-other~{0}日前
        rwhour=0~1 時間以内|+other~{0} 時間後|-other~{0} 時間前
        rshour=0~1 時間以内|+other~{0} 時間後|-other~{0} 時間前
        rnhour=0~1 時間以内|+other~{0}時間後|-other~{0}時間前
        rwminute=0~1 分以内|+other~{0} 分後|-other~{0} 分前
        rsminute=0~1 分以内|+other~{0} 分後|-other~{0} 分前
        rnminute=0~1 分以内|+other~{0}分後|-other~{0}分前
        rwsecond=0~今|+other~{0} 秒後|-other~{0} 秒前
        rssecond=0~今|+other~{0} 秒後|-other~{0} 秒前
        rnsecond=0~今|+other~{0}秒後|-other~{0}秒前
        rwquarter=-1~前四半期|0~今四半期|1~翌四半期|+other~{0} 四半期後|-other~{0} 四半期前
        rsquarter=-1~前四半期|0~今四半期|1~翌四半期|+other~{0} 四半期後|-other~{0} 四半期前
        rnquarter=-1~前四半期|0~今四半期|1~翌四半期|+other~{0}四半期後|-other~{0}四半期前
        uwyear={0}年
        usyear={0}年
        unyear={0}y
        uwmonth={0}か月
        usmonth={0}か月
        unmonth={0}m
        uwweek={0}週間
        usweek={0}週間
        unweek={0}w
        uwday={0}日
        usday={0}日
        unday={0}日
        uwhour={0}時間
        ushour={0}時間
        unhour={0}時間
        uwminute={0}分
        usminute={0}分
        unminute={0}分
        uwsecond={0}秒
        ussecond={0}秒
        unsecond={0}秒
        uwmillisecond={0}ミリ秒
        usmillisecond={0} ms
        unmillisecond={0}ms
        uwmicrosecond={0}マイクロ秒
        usmicrosecond={0} μs
        unmicrosecond={0}μs
        uwnanosecond={0}ナノ秒
        usnanosecond={0} ns
        unnanosecond={0}ns
        uwbyte={0}バイト
        usbyte={0} byte
        unbyte={0}B
        uwkilobyte={0}キロバイト
        uskilobyte={0} kB
        unkilobyte={0}KB
        uwmegabyte={0}メガバイト
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte={0}ギガバイト
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte={0}テラバイト
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte={0}ペタバイト
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0}、{1}|{0}、{1}|{0}、{1}|{0}、{1}
        las={0}、{1}|{0}、{1}|{0}、{1}|{0}、{1}
        lan={0}、{1}|{0}、{1}|{0}、{1}|{0}、{1}
        low={0}または{1}|{0}、{1}|{0}、{1}|{0}、または{1}
        los={0}または{1}|{0}、{1}|{0}、{1}|{0}、または{1}
        lon={0}または{1}|{0}、{1}|{0}、{1}|{0}、または{1}
        luw={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lus={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lun={0}{1}|{0}{1}|{0}{1}|{0}{1}
        cUSD=$|$|米ドル|
        cEUR=€|€|ユーロ|
        cGBP=£|£|英国ポンド|
        cJPY=¥|￥|日本円|円
        cBRL=R$|R$|ブラジル レアル|
        cCNY=元|￥|中国人民元|
        cINR=₹|₹|インド ルピー|
        cCAD=CA$|$|カナダ ドル|
        cAUD=A$|$|オーストラリア ドル|
        cMXN=MX$|$|メキシコ ペソ|
        cKRW=₩|₩|韓国ウォン|
        cCHF=CHF||スイス フラン|
        cSEK=SEK|kr|スウェーデン クローナ|
        cNOK=NOK|kr|ノルウェー クローネ|
        cDKK=DKK|kr|デンマーク クローネ|
        cPLN=PLN|zł|ポーランド ズウォティ|
        cCZK=CZK|Kč|チェコ コルナ|
        cHUF=HUF|Ft|ハンガリー フォリント|
        cTRY=TRY|₺|トルコ リラ|
        cRUB=RUB|₽|ロシア ルーブル|
        cUAH=UAH|₴|ウクライナ フリヴニャ|ウクライナ フリヴニャ
        cILS=₪|₪|イスラエル新シェケル|
        cZAR=ZAR|R|南アフリカ ランド|
        cARS=ARS|$|アルゼンチン ペソ|
        cCLP=CLP|$|チリ ペソ|
        cCOP=COP|$|コロンビア ペソ|
        cPEN=PEN||ペルー ソル|
        cNZD=NZ$|$|ニュージーランド ドル|
        cHKD=HK$|$|香港ドル|
        cSGD=SGD|$|シンガポール ドル|
        cTWD=NT$|$|新台湾ドル|
        cTHB=THB|฿|タイ バーツ|
        cIDR=IDR|Rp|インドネシア ルピア|
        cMYR=MYR|RM|マレーシア リンギット|
        cPHP=PHP|₱|フィリピン ペソ|
        cVND=₫|₫|ベトナム ドン|
        cSAR=SAR||サウジ リヤル|
        cAED=AED||アラブ首長国連邦ディルハム|UAE ディルハム
        cEGP=EGP|E£|エジプト ポンド|
        cNGN=NGN|₦|ナイジェリア ナイラ|
        cp={0}{1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}時間|{0}標準時|{0}夏時間
        zAmerica_Eastern=米国東部時間|米国東部標準時|米国東部夏時間|||
        zAmerica_Central=米国中部時間|米国中部標準時|米国中部夏時間|||
        zAmerica_Mountain=米国山岳時間|米国山岳標準時|米国山岳夏時間|||
        zAmerica_Pacific=米国太平洋時間|米国太平洋標準時|米国太平洋夏時間|||
        zAlaska=アラスカ時間|アラスカ標準時|アラスカ夏時間|||
        zHawaii_Aleutian=ハワイ・アリューシャン時間|ハワイ・アリューシャン標準時|ハワイ・アリューシャン夏時間|||
        zAtlantic=大西洋時間|大西洋標準時|大西洋夏時間|||
        zBrasilia=ブラジリア時間|ブラジリア標準時|ブラジリア夏時間|||
        zArgentina=アルゼンチン時間|アルゼンチン標準時|アルゼンチン夏時間|||
        zChile=チリ時間|チリ標準時|チリ夏時間|||
        zColombia=コロンビア時間|コロンビア標準時|コロンビア夏時間|||
        zGMT=|グリニッジ標準時||||
        zEurope_Western=西ヨーロッパ時間|西ヨーロッパ標準時|西ヨーロッパ夏時間|||
        zEurope_Central=中央ヨーロッパ時間|中央ヨーロッパ標準時|中央ヨーロッパ夏時間|||
        zEurope_Eastern=東ヨーロッパ時間|東ヨーロッパ標準時|東ヨーロッパ夏時間|||
        zMoscow=モスクワ時間|モスクワ標準時|モスクワ夏時間|||
        zIsrael=イスラエル時間|イスラエル標準時|イスラエル夏時間|||
        zGulf=|湾岸標準時||||
        zIndia=|インド標準時||||
        zPakistan=パキスタン時間|パキスタン標準時|パキスタン夏時間|||
        zIndochina=|インドシナ時間||||
        zChina=中国時間|中国標準時|中国夏時間|||
        zHong_Kong=香港時間|香港標準時|香港夏時間|||
        zSingapore=|シンガポール標準時||||
        zJapan=日本時間|日本標準時|日本夏時間||JST|JDT
        zKorea=韓国時間|韓国標準時|韓国夏時間|||
        zAustralia_Western=オーストラリア西部時間|オーストラリア西部標準時|オーストラリア西部夏時間|||
        zAustralia_Central=オーストラリア中部時間|オーストラリア中部標準時|オーストラリア中部夏時間|||
        zAustralia_Eastern=オーストラリア東部時間|オーストラリア東部標準時|オーストラリア東部夏時間|||
        zLord_Howe=ロードハウ時間|ロードハウ標準時|ロードハウ夏時間|||
        zNew_Zealand=ニュージーランド時間|ニュージーランド標準時|ニュージーランド夏時間|||
        zAfrica_Southern=|南アフリカ標準時||||
        zAfrica_Western=西アフリカ時間|西アフリカ標準時|西アフリカ夏時間|||
        zAfrica_Eastern=|東アフリカ時間||||
        zOwn=協定世界時|英国夏時間|アイルランド標準時|
        Nl=aa~アファル語|af~アフリカーンス語|am~アムハラ語|ar~アラビア語|as~アッサム語|az~アゼルバイジャン語|be~ベラルーシ語|bg~ブルガリア語|bn~ベンガル語|bo~チベット語|bs~ボスニア語|ca~カタロニア語|cs~チェコ語|cy~ウェールズ語|da~デンマーク語|de~ドイツ語|el~ギリシャ語|en~英語|eo~エスペラント語|es~スペイン語|et~エストニア語|eu~バスク語|fa~ペルシア語|fi~フィンランド語|fil~フィリピノ語|fr~フランス語|ga~アイルランド語|gl~ガリシア語|gu~グジャラート語|he~ヘブライ語|hi~ヒンディー語|hr~クロアチア語|hu~ハンガリー語|hy~アルメニア語|id~インドネシア語|is~アイスランド語|it~イタリア語|ja~日本語|jv~ジャワ語|ka~ジョージア語|kk~カザフ語|km~クメール語|kn~カンナダ語|ko~韓国語|ku~クルド語|ky~キルギス語|la~ラテン語|lb~ルクセンブルク語|lo~ラオ語|lt~リトアニア語|lv~ラトビア語|mg~マダガスカル語|mi~マオリ語|mk~マケドニア語|ml~マラヤーラム語|mn~モンゴル語|mr~マラーティー語|ms~マレー語|mt~マルタ語|my~ミャンマー語|nb~ノルウェー語（ブークモール）|ne~ネパール語|nl~オランダ語|nn~ノルウェー語（ニーノシュク）|no~ノルウェー語|or~オディア語|pa~パンジャブ語|pl~ポーランド語|ps~パシュトゥー語|pt~ポルトガル語|qu~ケチュア語|ro~ルーマニア語|ru~ロシア語|rw~キニアルワンダ語|sa~サンスクリット語|sd~シンド語|si~シンハラ語|sk~スロバキア語|sl~スロベニア語|so~ソマリ語|sq~アルバニア語|sr~セルビア語|su~スンダ語|sv~スウェーデン語|sw~スワヒリ語|ta~タミル語|te~テルグ語|tg~タジク語|th~タイ語|tk~トルクメン語|tl~タガログ語|tr~トルコ語|tt~タタール語|ug~ウイグル語|uk~ウクライナ語|ur~ウルドゥー語|uz~ウズベク語|vi~ベトナム語|wo~ウォロフ語|xh~コサ語|yi~イディッシュ語|yo~ヨルバ語|yue~広東語|zh~中国語|zh_Hans~簡体中国語|zh_Hant~繁体中国語|zu~ズールー語
        Nr=001~世界|150~ヨーロッパ|419~ラテンアメリカ|AC~アセンション島|AD~アンドラ|AE~アラブ首長国連邦|AF~アフガニスタン|AG~アンティグア・バーブーダ|AI~アンギラ|AL~アルバニア|AM~アルメニア|AO~アンゴラ|AQ~南極|AR~アルゼンチン|AS~米領サモア|AT~オーストリア|AU~オーストラリア|AW~アルバ|AX~オーランド諸島|AZ~アゼルバイジャン|BA~ボスニア・ヘルツェゴビナ|BB~バルバドス|BD~バングラデシュ|BE~ベルギー|BF~ブルキナファソ|BG~ブルガリア|BH~バーレーン|BI~ブルンジ|BJ~ベナン|BL~サン・バルテルミー|BM~バミューダ|BN~ブルネイ|BO~ボリビア|BQ~オランダ領カリブ|BR~ブラジル|BS~バハマ|BT~ブータン|BV~ブーベ島|BW~ボツワナ|BY~ベラルーシ|BZ~ベリーズ|CA~カナダ|CC~ココス（キーリング）諸島|CD~コンゴ民主共和国（キンシャサ）|CF~中央アフリカ共和国|CG~コンゴ共和国（ブラザビル）|CH~スイス|CI~コートジボワール|CK~クック諸島|CL~チリ|CM~カメルーン|CN~中国本土|CO~コロンビア|CP~クリッパートン島|CR~コスタリカ|CU~キューバ|CV~カーボベルデ|CW~キュラソー|CX~クリスマス島|CY~キプロス|CZ~チェコ|DE~ドイツ|DG~ディエゴガルシア島|DJ~ジブチ|DK~デンマーク|DM~ドミニカ国|DO~ドミニカ共和国|DZ~アルジェリア|EA~セウタ・メリリャ|EC~エクアドル|EE~エストニア|EG~エジプト|EH~西サハラ|ER~エリトリア|ES~スペイン|ET~エチオピア|EU~欧州連合|EZ~ユーロ圏|FI~フィンランド|FJ~フィジー|FK~フォークランド諸島|FM~ミクロネシア連邦|FO~フェロー諸島|FR~フランス|GA~ガボン|GB~イギリス|GD~グレナダ|GE~ジョージア|GF~仏領ギアナ|GG~ガーンジー|GH~ガーナ|GI~ジブラルタル|GL~グリーンランド|GM~ガンビア|GN~ギニア|GP~グアドループ|GQ~赤道ギニア|GR~ギリシャ|GS~サウスジョージア・サウスサンドウィッチ諸島|GT~グアテマラ|GU~グアム|GW~ギニアビサウ|GY~ガイアナ|HK~香港|HM~ハード島・マクドナルド諸島|HN~ホンジュラス|HR~クロアチア|HT~ハイチ|HU~ハンガリー|IC~カナリア諸島|ID~インドネシア|IE~アイルランド|IL~イスラエル|IM~マン島|IN~インド|IO~チャゴス諸島|IQ~イラク|IR~イラン|IS~アイスランド|IT~イタリア|JE~ジャージー|JM~ジャマイカ|JO~ヨルダン|JP~日本|KE~ケニア|KG~キルギス|KH~カンボジア|KI~キリバス|KM~コモロ|KN~セントクリストファー・ネーヴィス|KP~北朝鮮|KR~韓国|KW~クウェート|KY~ケイマン諸島|KZ~カザフスタン|LA~ラオス|LB~レバノン|LC~セントルシア|LI~リヒテンシュタイン|LK~スリランカ|LR~リベリア|LS~レソト|LT~リトアニア|LU~ルクセンブルク|LV~ラトビア|LY~リビア|MA~モロッコ|MC~モナコ|MD~モルドバ|ME~モンテネグロ|MF~サン・マルタン|MG~マダガスカル|MH~マーシャル諸島|MK~北マケドニア|ML~マリ|MM~ミャンマー (ビルマ)|MN~モンゴル|MO~マカオ|MP~北マリアナ諸島|MQ~マルティニーク|MR~モーリタニア|MS~モントセラト|MT~マルタ|MU~モーリシャス|MV~モルディブ|MW~マラウイ|MX~メキシコ|MY~マレーシア|MZ~モザンビーク|NA~ナミビア|NC~ニューカレドニア|NE~ニジェール|NF~ノーフォーク島|NG~ナイジェリア|NI~ニカラグア|NL~オランダ|NO~ノルウェー|NP~ネパール|NR~ナウル|NU~ニウエ|NZ~ニュージーランド|OM~オマーン|PA~パナマ|PE~ペルー|PF~仏領ポリネシア|PG~パプアニューギニア|PH~フィリピン|PK~パキスタン|PL~ポーランド|PM~サンピエール島・ミクロン島|PN~ピトケアン諸島|PR~プエルトリコ|PS~パレスチナ自治区|PT~ポルトガル|PW~パラオ|PY~パラグアイ|QA~カタール|QO~オセアニア周辺地域|RE~レユニオン|RO~ルーマニア|RS~セルビア|RU~ロシア|RW~ルワンダ|SA~サウジアラビア|SB~ソロモン諸島|SC~セーシェル|SD~スーダン|SE~スウェーデン|SG~シンガポール|SH~セントヘレナ|SI~スロベニア|SJ~スバールバル諸島・ヤンマイエン島|SK~スロバキア|SL~シエラレオネ|SM~サンマリノ|SN~セネガル|SO~ソマリア|SR~スリナム|SS~南スーダン|ST~サントメ・プリンシペ|SV~エルサルバドル|SX~シント・マールテン|SY~シリア|SZ~エスワティニ|TA~トリスタン・ダ・クーニャ|TC~タークス・カイコス諸島|TD~チャド|TF~仏領極南諸島|TG~トーゴ|TH~タイ|TJ~タジキスタン|TK~トケラウ|TL~東ティモール|TM~トルクメニスタン|TN~チュニジア|TO~トンガ|TR~トルコ|TT~トリニダード・トバゴ|TV~ツバル|TW~台湾|TZ~タンザニア|UA~ウクライナ|UG~ウガンダ|UM~合衆国領有小離島|UN~国際連合|US~アメリカ合衆国|UY~ウルグアイ|UZ~ウズベキスタン|VA~バチカン市国|VC~セントビンセント及びグレナディーン諸島|VE~ベネズエラ|VG~英領ヴァージン諸島|VI~米領ヴァージン諸島|VN~ベトナム|VU~バヌアツ|WF~ウォリス・フツナ|WS~サモア|XA~疑似アクセント|XB~疑似 BIDI|XK~コソボ|YE~イエメン|YT~マヨット|ZA~南アフリカ|ZM~ザンビア|ZW~ジンバブエ|ZZ~不明な地域
        cXXX=¤|¤|不明または無効な通貨
        Nv=コンピュータ
        Ns=Latn~ラテン文字|Cyrl~キリル文字|Arab~アラビア文字|Hans~漢字（簡体字）|Hant~漢字（繁体字）|Jpan~日本語の文字|Kore~韓国語の文字|Grek~ギリシャ文字|Hebr~ヘブライ文字|Deva~デーバナーガリー文字|Thai~タイ文字
        Np={0}（{1}）|{0}、{1}|{0}: {1}
        q=「|」|『|』
        """#
    private static let ko = #"""
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0천|0만|00만|000만|0000만|0억|00억|000억|0000억|0조|00조|000조
        Mw=1월|2월|3월|4월|5월|6월|7월|8월|9월|10월|11월|12월
        Ma=1월|2월|3월|4월|5월|6월|7월|8월|9월|10월|11월|12월
        Mn=1월|2월|3월|4월|5월|6월|7월|8월|9월|10월|11월|12월
        Ew=일요일|월요일|화요일|수요일|목요일|금요일|토요일
        Ea=일|월|화|수|목|금|토
        En=일|월|화|수|목|금|토
        Es=일|월|화|수|목|금|토
        Qw=제 1/4분기|제 2/4분기|제 3/4분기|제 4/4분기
        Qa=1분기|2분기|3분기|4분기
        Qn=1|2|3|4
        Gw=기원전|서기
        Ga=BC|AD
        Gn=BC|AD
        Bw=afternoon1~오후|evening1~저녁|morning1~아침|morning2~오전|night1~밤|noon~정오
        Ba=afternoon1~오후|evening1~저녁|morning1~아침|morning2~오전|night1~밤|noon~정오
        Bn=afternoon1~오후|evening1~저녁|morning1~아침|morning2~오전|night1~밤|noon~정오
        aw=오전|오후
        an=오전|오후
        D=a h시 m분 s초 zzzz|a h시 m분 s초 z|a h:mm:ss|a h:mm|y년 MMMM d일 EEEE|y년 MMMM d일|y. M. d.|y. M. d.|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~B h시|Bhm~B h:mm|Bhms~B h:mm:ss|E~ccc|EBhm~(E) B h:mm|EBhms~(E) B h:mm:ss|EEEEd~d일 EEEE|EHm~(E) HH:mm|EHms~(E) HH:mm:ss|Ed~d일 (E)|Ehm~(E) a h:mm|Ehms~(E) a h:mm:ss|Gy~G y년|GyMMM~G y년 MMM|GyMMMEEEEd~G y년 MMM d일 EEEE|GyMMMEd~G y년 MMM d일 (E)|GyMMMd~G y년 MMM d일|GyMd~GGGGG y/M/d|H~H시|HHmmss~HH:mm:ss|Hm~HH:mm|Hms~H시 m분 s초|Hmsv~H시 m분 s초 v|Hmv~HH:mm v|M~M월|MEEEEd~M. d. EEEE|MEd~M. d. (E)|MMM~LLL|MMMEEEEd~MMM d일 EEEE|MMMEd~MMM d일 (E)|MMMMd~MMMM d일|MMMd~MMM d일|Md~M. d.|d~d일|h~a h시|hm~a h:mm|hms~a h:mm:ss|hmsv~a h:mm:ss v|hmv~a h:mm v|mmss~mm:ss|ms~mm:ss|y~y년|yM~y. M.|yMEEEEd~y. M. d. EEEE|yMEd~y. M. d. (E)|yMM~y. M.|yMMM~y년 MMM|yMMMEEEEd~y년 MMM d일 EEEE|yMMMEd~y년 MMM d일 (E)|yMMMM~y년 MMMM|yMMMd~y년 MMM d일|yMd~y. M. d.|yQQQ~y년 QQQ|yQQQQ~y년 QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|연호|년|분기|월|주|요일|일|시|분|초|시간대
        rwyear=-1~작년|0~올해|1~내년|+other~{0}년 후|-other~{0}년 전
        rsyear=-1~작년|0~올해|1~내년|+other~{0}년 후|-other~{0}년 전
        rnyear=-1~작년|0~올해|1~내년|+other~{0}년 후|-other~{0}년 전
        rwmonth=-1~지난달|0~이번 달|1~다음 달|+other~{0}개월 후|-other~{0}개월 전
        rsmonth=-1~지난달|0~이번 달|1~다음 달|+other~{0}개월 후|-other~{0}개월 전
        rnmonth=-1~지난달|0~이번 달|1~다음 달|+other~{0}개월 후|-other~{0}개월 전
        rwweek=-1~지난주|0~이번 주|1~다음 주|+other~{0}주 후|-other~{0}주 전
        rsweek=-1~지난주|0~이번 주|1~다음 주|+other~{0}주 후|-other~{0}주 전
        rnweek=-1~지난주|0~이번 주|1~다음 주|+other~{0}주 후|-other~{0}주 전
        rwday=-1~어제|-2~그저께|0~오늘|1~내일|2~모레|+other~{0}일 후|-other~{0}일 전
        rsday=-1~어제|-2~그저께|0~오늘|1~내일|2~모레|+other~{0}일 후|-other~{0}일 전
        rnday=-1~어제|-2~그저께|0~오늘|1~내일|2~모레|+other~{0}일 후|-other~{0}일 전
        rwhour=0~현재 시간|+other~{0}시간 후|-other~{0}시간 전
        rshour=0~현재 시간|+other~{0}시간 후|-other~{0}시간 전
        rnhour=0~현재 시간|+other~{0}시간 후|-other~{0}시간 전
        rwminute=0~현재 분|+other~{0}분 후|-other~{0}분 전
        rsminute=0~현재 분|+other~{0}분 후|-other~{0}분 전
        rnminute=0~현재 분|+other~{0}분 후|-other~{0}분 전
        rwsecond=0~지금|+other~{0}초 후|-other~{0}초 전
        rssecond=0~지금|+other~{0}초 후|-other~{0}초 전
        rnsecond=0~지금|+other~{0}초 후|-other~{0}초 전
        rwquarter=-1~지난 분기|0~이번 분기|1~다음 분기|+other~{0}분기 후|-other~{0}분기 전
        rsquarter=-1~지난 분기|0~이번 분기|1~다음 분기|+other~{0}분기 후|-other~{0}분기 전
        rnquarter=-1~지난 분기|0~이번 분기|1~다음 분기|+other~{0}분기 후|-other~{0}분기 전
        uwyear={0}년
        usyear={0}년
        unyear={0}년
        uwmonth={0}개월
        usmonth={0}개월
        unmonth={0}개월
        uwweek={0}주
        usweek={0}주
        unweek={0}주
        uwday={0}일
        usday={0}일
        unday={0}일
        uwhour={0}시간
        ushour={0}시간
        unhour={0}시간
        uwminute={0}분
        usminute={0}분
        unminute={0}분
        uwsecond={0}초
        ussecond={0}초
        unsecond={0}초
        uwmillisecond={0}밀리초
        usmillisecond={0}ms
        unmillisecond={0}ms
        uwmicrosecond={0}마이크로초
        usmicrosecond={0}μs
        unmicrosecond={0}μs
        uwnanosecond={0}나노초
        usnanosecond={0}ns
        unnanosecond={0}ns
        uwbyte={0}바이트
        usbyte={0}byte
        unbyte={0}byte
        uwkilobyte={0}킬로바이트
        uskilobyte={0}kB
        unkilobyte={0}kB
        uwmegabyte={0}메가바이트
        usmegabyte={0}MB
        unmegabyte={0}MB
        uwgigabyte={0}기가바이트
        usgigabyte={0}GB
        ungigabyte={0}GB
        uwterabyte={0}테라바이트
        usterabyte={0}TB
        unterabyte={0}TB
        uwpetabyte={0}페타바이트
        uspetabyte={0}PB
        unpetabyte={0}PB
        law={0} 및 {1}|{0}, {1}|{0}, {1}|{0} 및 {1}
        las={0} 및 {1}|{0}, {1}|{0}, {1}|{0} 및 {1}
        lan={0} 및 {1}|{0}, {1}|{0}, {1}|{0} 및 {1}
        low={0} 또는 {1}|{0}, {1}|{0}, {1}|{0} 또는 {1}
        los={0} 또는 {1}|{0}, {1}|{0}, {1}|{0} 또는 {1}
        lon={0} 또는 {1}|{0}, {1}|{0}, {1}|{0} 또는 {1}
        luw={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lus={0} {1}|{0} {1}|{0} {1}|{0} {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} {1}
        cUSD=US$|$|미국 달러|
        cEUR=€|€|유로|
        cGBP=£|£|영국 파운드|
        cJPY=JP¥|¥|일본 엔화|
        cBRL=R$|R$|브라질 레알|
        cCNY=CN¥|¥|중국 위안화|
        cINR=₹|₹|인도 루피|
        cCAD=CA$|$|캐나다 달러|
        cAUD=AU$|$|호주 달러|
        cMXN=MX$|$|멕시코 페소|
        cKRW=₩|₩|대한민국 원|
        cCHF=CHF||스위스 프랑|
        cSEK=SEK|kr|스웨덴 크로나|
        cNOK=NOK|kr|노르웨이 크로네|
        cDKK=DKK|kr|덴마크 크로네|
        cPLN=PLN|zł|폴란드 즈워티|
        cCZK=CZK|Kč|체코 코루나|
        cHUF=HUF|Ft|헝가리 포린트|
        cTRY=TRY|₺|튀르키예 리라|튀르키예 리라
        cRUB=RUB|₽|러시아 루블|
        cUAH=UAH|₴|우크라이나 그리브나|
        cILS=₪|₪|이스라엘 신권 세켈|
        cZAR=ZAR|R|남아프리카 랜드|
        cARS=ARS|$|아르헨티나 페소|
        cCLP=CLP|$|칠레 페소|
        cCOP=COP|$|콜롬비아 페소|
        cPEN=PEN||페루 솔|
        cNZD=NZ$|$|뉴질랜드 달러|
        cHKD=HK$|$|홍콩 달러|
        cSGD=SGD|$|싱가포르 달러|
        cTWD=NT$|NT$|신 타이완 달러|
        cTHB=THB|฿|태국 바트|
        cIDR=IDR|Rp|인도네시아 루피아|
        cMYR=MYR|RM|말레이시아 링깃|
        cPHP=PHP|₱|필리핀 페소|
        cVND=₫|₫|베트남 동|
        cSAR=SAR||사우디아라비아 리얄|
        cAED=AED||아랍에미리트 디르함|
        cEGP=EGP|E£|이집트 파운드|
        cNGN=NGN|₦|나이지리아 나이라|
        cp={0} {1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0} 시간|{0} 표준시|{0} 하계 표준시
        zAmerica_Eastern=미 동부 시간|미 동부 표준시|미 동부 하계 표준시|||
        zAmerica_Central=미 중부 시간|미 중부 표준시|미 중부 하계 표준시|||
        zAmerica_Mountain=미 산지 시간|미 산악 표준시|미 산지 하계 표준시|||
        zAmerica_Pacific=미 태평양 시간|미 태평양 표준시|미 태평양 하계 표준시|||
        zAlaska=알래스카 시간|알래스카 표준시|알래스카 하계 표준시|||
        zHawaii_Aleutian=하와이 알류샨 시간|하와이 알류샨 표준시|하와이 알류샨 하계 표준시|||
        zAtlantic=대서양 시간|대서양 표준시|대서양 하계 표준시|||
        zBrasilia=브라질리아 시간|브라질리아 표준시|브라질리아 하계 표준시|||
        zArgentina=아르헨티나 시간|아르헨티나 표준시|아르헨티나 하계 표준시|||
        zChile=칠레 시간|칠레 표준시|칠레 하계 표준시|||
        zColombia=콜롬비아 시간|콜롬비아 표준시|콜롬비아 하계 표준시|||
        zGMT=|그리니치 표준시||||
        zEurope_Western=서유럽 시간|서유럽 표준시|서유럽 하계 표준시|||
        zEurope_Central=중부유럽 시간|중부유럽 표준시|중부유럽 하계 표준시|||
        zEurope_Eastern=동유럽 시간|동유럽 표준시|동유럽 하계 표준시|||
        zMoscow=모스크바 시간|모스크바 표준시|모스크바 하계 표준시|||
        zIsrael=이스라엘 시간|이스라엘 표준시|이스라엘 하계 표준시|||
        zGulf=|걸프만 표준시||||
        zIndia=|인도 표준시||||
        zPakistan=파키스탄 시간|파키스탄 표준시|파키스탄 하계 표준시|||
        zIndochina=|인도차이나 시간||||
        zChina=중국 시간|중국 표준시|중국 하계 표준시|||
        zHong_Kong=홍콩 시간|홍콩 표준시|홍콩 하계 표준시|||
        zSingapore=|싱가포르 표준시||||
        zJapan=일본 시간|일본 표준시|일본 하계 표준시|||
        zKorea=대한민국 시간|대한민국 표준시|대한민국 하계 표준시|||
        zAustralia_Western=오스트레일리아 서부 시간|오스트레일리아 서부 표준시|오스트레일리아 서부 하계 표준시|||
        zAustralia_Central=오스트레일리아 중부 시간|오스트레일리아 중부 표준시|오스트레일리아 중부 하계 표준시|||
        zAustralia_Eastern=오스트레일리아 동부 시간|오스트레일리아 동부 표준시|오스트레일리아 동부 하계 표준시|||
        zLord_Howe=로드 하우 시간|로드 하우 표준시|로드 하우 하계 표준시|||
        zNew_Zealand=뉴질랜드 시간|뉴질랜드 표준시|뉴질랜드 하계 표준시|||
        zAfrica_Southern=|남아프리카 시간||||
        zAfrica_Western=서아프리카 시간|서아프리카 표준시|서아프리카 하계 표준시|||
        zAfrica_Eastern=|동아프리카 시간||||
        zOwn=협정 세계시|영국 하계 표준시|아일랜드 표준시|
        Nl=aa~아파르어|af~아프리칸스어|am~암하라어|ar~아랍어|as~아삼어|az~아제르바이잔어|be~벨라루스어|bg~불가리아어|bn~벵골어|bo~티베트어|bs~보스니아어|ca~카탈로니아어|cs~체코어|cy~웨일스어|da~덴마크어|de~독일어|el~그리스어|en~영어|eo~에스페란토어|es~스페인어|et~에스토니아어|eu~바스크어|fa~페르시아어|fi~핀란드어|fil~필리핀어|fr~프랑스어|ga~아일랜드어|gl~갈리시아어|gu~구자라트어|he~히브리어|hi~힌디어|hr~크로아티아어|hu~헝가리어|hy~아르메니아어|id~인도네시아어|is~아이슬란드어|it~이탈리아어|ja~일본어|jv~자바어|ka~조지아어|kk~카자흐어|km~크메르어|kn~칸나다어|ko~한국어|ku~쿠르드어|ky~키르기스어|la~라틴어|lb~룩셈부르크어|lo~라오어|lt~리투아니아어|lv~라트비아어|mg~말라가시어|mi~마오리어|mk~마케도니아어|ml~말라얄람어|mn~몽골어|mr~마라티어|ms~말레이어|mt~몰타어|my~버마어|nb~노르웨이어(보크말)|ne~네팔어|nl~네덜란드어|nn~노르웨이어(니노르스크)|no~노르웨이어|or~오리야어|pa~펀잡어|pl~폴란드어|ps~파슈토어|pt~포르투갈어|qu~케추아어|ro~루마니아어|ru~러시아어|rw~르완다어|sa~산스크리트어|sd~신디어|si~싱할라어|sk~슬로바키아어|sl~슬로베니아어|so~소말리아어|sq~알바니아어|sr~세르비아어|su~순다어|sv~스웨덴어|sw~스와힐리어|ta~타밀어|te~텔루구어|tg~타지크어|th~태국어|tk~투르크멘어|tl~타갈로그어|tr~튀르키예어|tt~타타르어|ug~위구르어|uk~우크라이나어|ur~우르두어|uz~우즈베크어|vi~베트남어|wo~월로프어|xh~코사어|yi~이디시어|yo~요루바어|yue~광둥어|zh~중국어|zu~줄루어
        cXXX=¤|¤|알 수 없는 통화 단위
        Nv=Computer
        Ns=Latn~로마자|Cyrl~키릴 문자|Arab~아랍 문자|Hans~한자 간체|Hant~한자 번체|Jpan~일본 문자|Kore~한국 문자|Grek~그리스 문자|Hebr~히브리 문자|Deva~데바나가리 문자|Thai~타이 문자
        Np={0}({1})|{0}, {1}|{0}: {1}
        q=“|”|‘|’
        """#
    private static let zh = #"""
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0|0万|00万|000万|0000万|0亿|00亿|000亿|0000亿|0万亿|00万亿|000万亿
        Mw=一月|二月|三月|四月|五月|六月|七月|八月|九月|十月|十一月|十二月
        Ma=1月|2月|3月|4月|5月|6月|7月|8月|9月|10月|11月|12月
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=星期日|星期一|星期二|星期三|星期四|星期五|星期六
        Ea=周日|周一|周二|周三|周四|周五|周六
        En=日|一|二|三|四|五|六
        Es=周日|周一|周二|周三|周四|周五|周六
        Qw=第一季度|第二季度|第三季度|第四季度
        Qa=1季度|2季度|3季度|4季度
        Qn=1|2|3|4
        Gw=公元前|公元
        Ga=公元前|公元
        Gn=公元前|公元
        Bw=afternoon1~中午|afternoon2~下午|evening1~晚上|morning1~清晨|morning2~上午|night1~凌晨
        Ba=afternoon1~中午|afternoon2~下午|evening1~晚上|morning1~早上|morning2~上午|night1~凌晨
        aw=上午|下午
        an=上午|下午
        D=zzzz HH:mm:ss|z HH:mm:ss|HH:mm:ss|HH:mm|y年M月d日 EEEE|y年M月d日|y年M月d日|y/M/d|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~Bh时|Bhm~Bh:mm|Bhms~Bh:mm:ss|E~ccc|EBhm~E Bh:mm|EBhms~E Bh:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d E|Ehm~E ah:mm|Ehms~E ah:mm:ss|Gy~Gy年|GyMMM~Gy年M月|GyMMMEd~Gy年M月d日 E|GyMMMd~Gy年M月d日|GyMd~GGGGG y-MM-dd|H~H时|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~v HH:mm:ss|Hmv~v HH:mm|M~M月|MEd~M/dE|MMM~LLL|MMMEd~M月d日 E|MMMMd~M月d日|MMMd~M月d日|MMdd~MM/dd|Md~M/d|d~d日|h~Bh时|hm~Bh:mm|hms~ah:mm:ss|hmsv~v ah:mm:ss|hmv~v ah:mm|ms~mm:ss|y~y年|yM~y/M|yMEEEEd~y年M月d日EEEE|yMEd~y/M/dE|yMM~y年M月|yMMM~y年M月|yMMMEd~y年M月d日 E|yMMMM~y年M月|yMMMd~y年M月d日|yMd~y/M/d|yQQQ~y年第Q季度|yQQQQ~y年第Q季度
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{1}{0}|纪元|年|季度|月|周|星期|日|小时|分钟|秒|时区
        rwyear=-1~去年|0~今年|1~明年|+other~{0}年后|-other~{0}年前
        rsyear=-1~去年|0~今年|1~明年|+other~{0}年后|-other~{0}年前
        rnyear=-1~去年|0~今年|1~明年|+other~{0}年后|-other~{0}年前
        rwmonth=-1~上个月|0~本月|1~下个月|+other~{0}个月后|-other~{0}个月前
        rsmonth=-1~上个月|0~本月|1~下个月|+other~{0}个月后|-other~{0}个月前
        rnmonth=-1~上个月|0~本月|1~下个月|+other~{0}个月后|-other~{0}个月前
        rwweek=-1~上周|0~本周|1~下周|+other~{0}周后|-other~{0}周前
        rsweek=-1~上周|0~本周|1~下周|+other~{0}周后|-other~{0}周前
        rnweek=-1~上周|0~本周|1~下周|+other~{0}周后|-other~{0}周前
        rwday=-1~昨天|-2~前天|0~今天|1~明天|2~后天|+other~{0}天后|-other~{0}天前
        rsday=-1~昨天|-2~前天|0~今天|1~明天|2~后天|+other~{0}天后|-other~{0}天前
        rnday=-1~昨天|-2~前天|0~今天|1~明天|2~后天|+other~{0}天后|-other~{0}天前
        rwhour=0~这一时间 / 此时|+other~{0}小时后|-other~{0}小时前
        rshour=0~这一时间 / 此时|+other~{0}小时后|-other~{0}小时前
        rnhour=0~这一时间 / 此时|+other~{0}小时后|-other~{0}小时前
        rwminute=0~此刻|+other~{0}分钟后|-other~{0}分钟前
        rsminute=0~此刻|+other~{0}分钟后|-other~{0}分钟前
        rnminute=0~此刻|+other~{0}分钟后|-other~{0}分钟前
        rwsecond=0~现在|+other~{0}秒钟后|-other~{0}秒钟前
        rssecond=0~现在|+other~{0}秒后|-other~{0}秒前
        rnsecond=0~现在|+other~{0}秒后|-other~{0}秒前
        rwquarter=-1~上季度|0~本季度|1~下季度|+other~{0}个季度后|-other~{0}个季度前
        rsquarter=-1~上季度|0~本季度|1~下季度|+other~{0}个季度后|-other~{0}个季度前
        rnquarter=-1~上季度|0~本季度|1~下季度|+other~{0}个季度后|-other~{0}个季度前
        uwyear={0}年
        usyear={0}年
        unyear={0}年
        uwmonth={0}个月
        usmonth={0}个月
        unmonth={0}个月
        uwweek={0}周
        usweek={0}周
        unweek={0}周
        uwday={0}天
        usday={0}天
        unday={0}天
        uwhour={0}小时
        ushour={0}小时
        unhour={0}小时
        uwminute={0}分钟
        usminute={0}分钟
        unminute={0}分钟
        uwsecond={0}秒钟
        ussecond={0}秒
        unsecond={0}秒
        uwmillisecond={0}毫秒
        usmillisecond={0}毫秒
        unmillisecond={0}ms
        uwmicrosecond={0}微秒
        usmicrosecond={0}微秒
        unmicrosecond={0}μs
        uwnanosecond={0}纳秒
        usnanosecond={0}纳秒
        unnanosecond={0}ns
        uwbyte={0}字节
        usbyte={0} B
        unbyte={0} B
        uwkilobyte={0}千字节
        uskilobyte={0} kB
        unkilobyte={0} kB
        uwmegabyte={0}兆字节
        usmegabyte={0} MB
        unmegabyte={0} MB
        uwgigabyte={0}吉字节
        usgigabyte={0} GB
        ungigabyte={0} GB
        uwterabyte={0}太字节
        usterabyte={0} TB
        unterabyte={0} TB
        uwpetabyte={0}拍字节
        uspetabyte={0} PB
        unpetabyte={0} PB
        law={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        las={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        lan={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        low={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        los={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        lon={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        luw={0}{1}|{0}{1}|{0}{1}|{0}{1}
        lus={0}{1}|{0}{1}|{0}{1}|{0}{1}
        lun={0}{1}|{0}{1}|{0}{1}|{0}{1}
        cUSD=US$|$|美元|
        cEUR=€|€|欧元|
        cGBP=£|£|英镑|
        cJPY=JP¥|¥|日元|
        cBRL=R$|R$|巴西雷亚尔|
        cCNY=¥|¥|人民币|
        cINR=₹|₹|印度卢比|
        cCAD=CA$|$|加拿大元|
        cAUD=AU$|$|澳大利亚元|
        cMXN=MX$|$|墨西哥比索|
        cKRW=₩|₩|韩元|
        cCHF=CHF||瑞士法郎|
        cSEK=SEK|kr|瑞典克朗|
        cNOK=NOK|kr|挪威克朗|
        cDKK=DKK|kr|丹麦克朗|
        cPLN=PLN|zł|波兰兹罗提|
        cCZK=CZK|Kč|捷克克朗|
        cHUF=HUF|Ft|匈牙利福林|
        cTRY=TRY|₺|土耳其里拉|
        cRUB=RUB|₽|俄罗斯卢布|
        cUAH=UAH|₴|乌克兰格里夫纳|
        cILS=₪|₪|以色列新谢克尔|
        cZAR=ZAR|R|南非兰特|
        cARS=ARS|$|阿根廷比索|
        cCLP=CLP|$|智利比索|
        cCOP=COP|$|哥伦比亚比索|
        cPEN=PEN||秘鲁索尔|
        cNZD=NZ$|$|新西兰元|
        cHKD=HK$|$|港元|
        cSGD=SGD|$|新加坡元|
        cTWD=NT$|NT$|新台币|
        cTHB=THB|฿|泰铢|
        cIDR=IDR|Rp|印度尼西亚卢比|
        cMYR=MYR|RM|马来西亚林吉特|
        cPHP=PHP|₱|菲律宾比索|
        cVND=₫|₫|越南盾|
        cSAR=SAR||沙特里亚尔|
        cAED=AED||阿联酋迪拉姆|
        cEGP=EGP|E£|埃及镑|
        cNGN=NGN|₦|尼日利亚奈拉|
        cp={0}{1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}时间|{0}标准时间|{0}夏令时间
        zAmerica_Eastern=北美东部时间|北美东部标准时间|北美东部夏令时间|||
        zAmerica_Central=北美中部时间|北美中部标准时间|北美中部夏令时间|||
        zAmerica_Mountain=北美山区时间|北美山区标准时间|北美山区夏令时间|||
        zAmerica_Pacific=北美太平洋时间|北美太平洋标准时间|北美太平洋夏令时间|||
        zAlaska=阿拉斯加时间|阿拉斯加标准时间|阿拉斯加夏令时间|||
        zHawaii_Aleutian=夏威夷-阿留申时间|夏威夷-阿留申标准时间|夏威夷-阿留申夏令时间|||
        zAtlantic=大西洋时间|大西洋标准时间|大西洋夏令时间|||
        zBrasilia=巴西利亚时间|巴西利亚标准时间|巴西利亚夏令时间|||
        zArgentina=阿根廷时间|阿根廷标准时间|阿根廷夏令时间|||
        zChile=智利时间|智利标准时间|智利夏令时间|||
        zColombia=哥伦比亚时间|哥伦比亚标准时间|哥伦比亚夏令时间|||
        zGMT=|格林尼治标准时间||||
        zEurope_Western=西欧时间|西欧标准时间|西欧夏令时间|||
        zEurope_Central=中欧时间|中欧标准时间|中欧夏令时间|||
        zEurope_Eastern=东欧时间|东欧标准时间|东欧夏令时间|||
        zMoscow=莫斯科时间|莫斯科标准时间|莫斯科夏令时间|||
        zIsrael=以色列时间|以色列标准时间|以色列夏令时间|||
        zGulf=|海湾标准时间||||
        zIndia=|印度时间||||
        zPakistan=巴基斯坦时间|巴基斯坦标准时间|巴基斯坦夏令时间|||
        zIndochina=|中南半岛时间||||
        zChina=中国时间|中国标准时间|中国夏令时间|||
        zHong_Kong=香港时间|香港标准时间|香港夏令时间|||
        zSingapore=|新加坡标准时间||||
        zJapan=日本时间|日本标准时间|日本夏令时间|||
        zKorea=韩国时间|韩国标准时间|韩国夏令时间|||
        zAustralia_Western=澳大利亚西部时间|澳大利亚西部标准时间|澳大利亚西部夏令时间|||
        zAustralia_Central=澳大利亚中部时间|澳大利亚中部标准时间|澳大利亚中部夏令时间|||
        zAustralia_Eastern=澳大利亚东部时间|澳大利亚东部标准时间|澳大利亚东部夏令时间|||
        zLord_Howe=豪勋爵岛时间|豪勋爵岛标准时间|豪勋爵岛夏令时间|||
        zNew_Zealand=新西兰时间|新西兰标准时间|新西兰夏令时间|||
        zAfrica_Southern=|南非标准时间||||
        zAfrica_Western=西部非洲时间|西部非洲标准时间|西部非洲夏令时间|||
        zAfrica_Eastern=|东部非洲时间||||
        zOwn=协调世界时|英国夏令时间|爱尔兰标准时间|
        Nl=aa~阿法尔语|af~南非荷兰语|am~阿姆哈拉语|ar~阿拉伯语|as~阿萨姆语|az~阿塞拜疆语|be~白俄罗斯语|bg~保加利亚语|bn~孟加拉语|bo~藏语|bs~波斯尼亚语|ca~加泰罗尼亚语|cs~捷克语|cy~威尔士语|da~丹麦语|de~德语|el~希腊语|en~英语|eo~世界语|es~西班牙语|et~爱沙尼亚语|eu~巴斯克语|fa~波斯语|fi~芬兰语|fil~菲律宾语|fr~法语|ga~爱尔兰语|gl~加利西亚语|gu~古吉拉特语|he~希伯来语|hi~印地语|hr~克罗地亚语|hu~匈牙利语|hy~亚美尼亚语|id~印度尼西亚语|is~冰岛语|it~意大利语|ja~日语|jv~爪哇语|ka~格鲁吉亚语|kk~哈萨克语|km~高棉语|kn~卡纳达语|ko~韩语|ku~库尔德语|ky~柯尔克孜语|la~拉丁语|lb~卢森堡语|lo~老挝语|lt~立陶宛语|lv~拉脱维亚语|mg~马拉加斯语|mi~毛利语|mk~马其顿语|ml~马拉雅拉姆语|mn~蒙古语|mr~马拉地语|ms~马来语|mt~马耳他语|my~缅甸语|nb~书面挪威语|ne~尼泊尔语|nl~荷兰语|nn~新挪威语|no~挪威语|or~奥里亚语|pa~旁遮普语|pl~波兰语|ps~普什图语|pt~葡萄牙语|qu~克丘亚语|ro~罗马尼亚语|ru~俄语|rw~卢旺达语|sa~梵语|sd~信德语|si~僧伽罗语|sk~斯洛伐克语|sl~斯洛文尼亚语|so~索马里语|sq~阿尔巴尼亚语|sr~塞尔维亚语|su~巽他语|sv~瑞典语|sw~斯瓦希里语|ta~泰米尔语|te~泰卢固语|tg~塔吉克语|th~泰语|tk~土库曼语|tl~他加禄语|tr~土耳其语|tt~鞑靼语|ug~维吾尔语|uk~乌克兰语|ur~乌尔都语|uz~乌兹别克语|vi~越南语|wo~沃洛夫语|xh~科萨语|yi~意第绪语|yo~约鲁巴语|yue~粤语|zh~中文|zh_Hans~简体中文|zh_Hant~繁体中文|zu~祖鲁语
        Nr=001~世界|150~欧洲|419~拉丁美洲|AC~阿森松岛|AD~安道尔|AE~阿拉伯联合酋长国|AF~阿富汗|AG~安提瓜和巴布达|AI~安圭拉|AL~阿尔巴尼亚|AM~亚美尼亚|AO~安哥拉|AQ~南极洲|AR~阿根廷|AS~美属萨摩亚|AT~奥地利|AU~澳大利亚|AW~阿鲁巴|AX~奥兰群岛|AZ~阿塞拜疆|BA~波斯尼亚和黑塞哥维那|BB~巴巴多斯|BD~孟加拉国|BE~比利时|BF~布基纳法索|BG~保加利亚|BH~巴林|BI~布隆迪|BJ~贝宁|BL~圣巴泰勒米|BM~百慕大|BN~文莱|BO~玻利维亚|BQ~荷属加勒比区|BR~巴西|BS~巴哈马|BT~不丹|BV~布韦岛|BW~博茨瓦纳|BY~白俄罗斯|BZ~伯利兹|CA~加拿大|CC~科科斯（基林）群岛|CD~刚果（金）|CF~中非共和国|CG~刚果（布）|CH~瑞士|CI~科特迪瓦|CK~库克群岛|CL~智利|CM~喀麦隆|CN~中国大陆|CO~哥伦比亚|CP~克利珀顿岛|CR~哥斯达黎加|CU~古巴|CV~佛得角|CW~库拉索|CX~圣诞岛|CY~塞浦路斯|CZ~捷克|DE~德国|DG~迪戈加西亚岛|DJ~吉布提|DK~丹麦|DM~多米尼克|DO~多米尼加共和国|DZ~阿尔及利亚|EA~休达及梅利利亚|EC~厄瓜多尔|EE~爱沙尼亚|EG~埃及|EH~西撒哈拉|ER~厄立特里亚|ES~西班牙|ET~埃塞俄比亚|EU~欧盟|EZ~欧元区|FI~芬兰|FJ~斐济|FK~福克兰群岛|FM~密克罗尼西亚|FO~法罗群岛|FR~法国|GA~加蓬|GB~英国|GD~格林纳达|GE~格鲁吉亚|GF~法属圭亚那|GG~根西岛|GH~加纳|GI~直布罗陀|GL~格陵兰|GM~冈比亚|GN~几内亚|GP~瓜德罗普|GQ~赤道几内亚|GR~希腊|GS~南乔治亚和南桑威奇群岛|GT~危地马拉|GU~关岛|GW~几内亚比绍|GY~圭亚那|HK~香港|HM~赫德岛和麦克唐纳群岛|HN~洪都拉斯|HR~克罗地亚|HT~海地|HU~匈牙利|IC~加纳利群岛|ID~印度尼西亚|IE~爱尔兰|IL~以色列|IM~马恩岛|IN~印度|IO~查戈斯群岛|IQ~伊拉克|IR~伊朗|IS~冰岛|IT~意大利|JE~泽西岛|JM~牙买加|JO~约旦|JP~日本|KE~肯尼亚|KG~吉尔吉斯斯坦|KH~柬埔寨|KI~基里巴斯|KM~科摩罗|KN~圣基茨和尼维斯|KP~朝鲜|KR~韩国|KW~科威特|KY~开曼群岛|KZ~哈萨克斯坦|LA~老挝|LB~黎巴嫩|LC~圣卢西亚|LI~列支敦士登|LK~斯里兰卡|LR~利比里亚|LS~莱索托|LT~立陶宛|LU~卢森堡|LV~拉脱维亚|LY~利比亚|MA~摩洛哥|MC~摩纳哥|MD~摩尔多瓦|ME~黑山|MF~法属圣马丁|MG~马达加斯加|MH~马绍尔群岛|MK~北马其顿|ML~马里|MM~缅甸|MN~蒙古|MO~澳门|MP~北马里亚纳群岛|MQ~马提尼克|MR~毛里塔尼亚|MS~蒙特塞拉特|MT~马耳他|MU~毛里求斯|MV~马尔代夫|MW~马拉维|MX~墨西哥|MY~马来西亚|MZ~莫桑比克|NA~纳米比亚|NC~新喀里多尼亚|NE~尼日尔|NF~诺福克岛|NG~尼日利亚|NI~尼加拉瓜|NL~荷兰|NO~挪威|NP~尼泊尔|NR~瑙鲁|NU~纽埃|NZ~新西兰|OM~阿曼|PA~巴拿马|PE~秘鲁|PF~法属波利尼西亚|PG~巴布亚新几内亚|PH~菲律宾|PK~巴基斯坦|PL~波兰|PM~圣皮埃尔和密克隆群岛|PN~皮特凯恩群岛|PR~波多黎各|PS~巴勒斯坦领土|PT~葡萄牙|PW~帕劳|PY~巴拉圭|QA~卡塔尔|QO~大洋洲边远群岛|RE~留尼汪|RO~罗马尼亚|RS~塞尔维亚|RU~俄罗斯|RW~卢旺达|SA~沙特阿拉伯|SB~所罗门群岛|SC~塞舌尔|SD~苏丹|SE~瑞典|SG~新加坡|SH~圣赫勒拿|SI~斯洛文尼亚|SJ~斯瓦尔巴和扬马延|SK~斯洛伐克|SL~塞拉利昂|SM~圣马力诺|SN~塞内加尔|SO~索马里|SR~苏里南|SS~南苏丹|ST~圣多美和普林西比|SV~萨尔瓦多|SX~荷属圣马丁|SY~叙利亚|SZ~斯威士兰|TA~特里斯坦-达库尼亚群岛|TC~特克斯和凯科斯群岛|TD~乍得|TF~法属南部领地|TG~多哥|TH~泰国|TJ~塔吉克斯坦|TK~托克劳|TL~东帝汶|TM~土库曼斯坦|TN~突尼斯|TO~汤加|TR~土耳其|TT~特立尼达和多巴哥|TV~图瓦卢|TW~台湾|TZ~坦桑尼亚|UA~乌克兰|UG~乌干达|UM~美国本土外小岛屿|UN~联合国|US~美国|UY~乌拉圭|UZ~乌兹别克斯坦|VA~梵蒂冈|VC~圣文森特和格林纳丁斯|VE~委内瑞拉|VG~英属维尔京群岛|VI~美属维尔京群岛|VN~越南|VU~瓦努阿图|WF~瓦利斯和富图纳|WS~萨摩亚|XA~伪地区|XB~伪双向语言地区|XK~科索沃|YE~也门|YT~马约特|ZA~南非|ZM~赞比亚|ZW~津巴布韦|ZZ~未知地区
        cXXX=¤|¤|未知货币
        Nv=电脑
        Ns=Latn~拉丁文|Cyrl~西里尔文|Arab~阿拉伯文|Hans~简体中文|Hant~繁体中文|Jpan~日文|Kore~韩文|Grek~希腊文|Hebr~希伯来文|Deva~天城文|Thai~泰文
        Np={0}（{1}）|{0}，{1}|{0}：{1}
        q=“|”|‘|’
        Da=zzzzHH:mm:ss|zHH:mm:ss|HH:mm:ss|HH:mm|y年M月d日 EEEE|y年M月d日|y年M月d日|y/M/d|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#
    private static let zh_Hant = #"""
        n=.|,|%|+|-|E|∞|非數值|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        ks=0|0萬|00萬|000萬|0000萬|0億|00億|000億|0000億|0兆|00兆|000兆
        Mw=1月|2月|3月|4月|5月|6月|7月|8月|9月|10月|11月|12月
        Ma=1月|2月|3月|4月|5月|6月|7月|8月|9月|10月|11月|12月
        Mn=1|2|3|4|5|6|7|8|9|10|11|12
        Ew=星期日|星期一|星期二|星期三|星期四|星期五|星期六
        Ea=週日|週一|週二|週三|週四|週五|週六
        En=日|一|二|三|四|五|六
        Es=日|一|二|三|四|五|六
        Qw=第1季|第2季|第3季|第4季
        Qa=1季|2季|3季|4季
        Qn=1|2|3|4
        Gw=西元前|西元
        Ga=西元前|西元
        Gn=西元前|西元
        Ba=afternoon1~中午|afternoon2~下午|evening1~晚上|morning1~清晨|morning2~上午|night1~凌晨
        aw=上午|下午
        an=上午|下午
        D=zzzz Bh:mm:ss|z Bh:mm:ss|Bh:mm:ss|Bh:mm|y年M月d日 EEEE|y年M月d日|y年M月d日|y/M/d|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~Bh時|Bhm~Bh:mm|Bhms~Bh:mm:ss|E~ccc|EBhm~E Bh:mm|EBhms~E Bh:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d E|Ehm~E Bh:mm|Ehms~E Bh:mm:ss|Gy~Gy年|GyMMM~Gy年M月|GyMMMEd~Gy年M月d日 E|GyMMMd~Gy年M月d日|GyMd~G y/M/d|H~H時|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~v HH:mm:ss|Hmv~v HH:mm|M~M月|MEd~M/d（E）|MMM~LLL|MMMEd~M月d日 E|MMMMd~M月d日|MMMd~M月d日|MMdd~MM/dd|Md~M/d|d~d日|h~Bh時|hm~Bh:mm|hms~Bh:mm:ss|hmsv~v Bh:mm:ss|hmv~v Bh:mm|ms~mm:ss|y~y年|yM~y/M|yMEEEEd~y年M月d日 EEEE|yMEd~y/M/d（E）|yMM~y/MM|yMMM~y年M月|yMMMEd~y年M月d日 E|yMMMM~y年M月|yMMMd~y年M月d日|yMd~y/M/d|yQQQ~y年QQQ|yQQQQ~y年QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|紀元|年|季度|月|週|星期|日|小時|分鐘|秒|時區
        rwyear=-1~去年|0~今年|1~明年|+other~{0}年後|-other~{0}年前
        rsyear=-1~去年|0~今年|1~明年|+other~{0}年後|-other~{0}年前
        rnyear=-1~去年|0~今年|1~明年|+other~{0}年後|-other~{0}年前
        rwmonth=-1~上個月|0~本月|1~下個月|+other~{0}個月後|-other~{0}個月前
        rsmonth=-1~上個月|0~本月|1~下個月|+other~{0}個月後|-other~{0}個月前
        rnmonth=-1~上個月|0~本月|1~下個月|+other~{0}個月後|-other~{0}個月前
        rwweek=-1~上週|0~本週|1~下週|+other~{0}週後|-other~{0}週前
        rsweek=-1~上週|0~本週|1~下週|+other~{0}週後|-other~{0}週前
        rnweek=-1~上週|0~本週|1~下週|+other~{0}週後|-other~{0}週前
        rwday=-1~昨天|-2~前天|0~今天|1~明天|2~後天|+other~{0}天後|-other~{0}天前
        rsday=-1~昨天|-2~前天|0~今天|1~明天|2~後天|+other~{0}天後|-other~{0}天前
        rnday=-1~昨天|-2~前天|0~今天|1~明天|2~後天|+other~{0}天後|-other~{0}天前
        rwhour=0~這一小時|+other~{0}小時後|-other~{0}小時前
        rshour=0~這一小時|+other~{0}小時後|-other~{0}小時前
        rnhour=0~這一小時|+other~{0}小時後|-other~{0}小時前
        rwminute=0~這一分鐘|+other~{0}分鐘後|-other~{0}分鐘前
        rsminute=0~這一分鐘|+other~{0}分鐘後|-other~{0}分鐘前
        rnminute=0~這一分鐘|+other~{0}分鐘後|-other~{0}分鐘前
        rwsecond=0~現在|+other~{0}秒後|-other~{0}秒前
        rssecond=0~現在|+other~{0}秒後|-other~{0}秒前
        rnsecond=0~現在|+other~{0}秒後|-other~{0}秒前
        rwquarter=-1~上一季|0~這一季|1~下一季|+other~{0}季後|-other~{0}季前
        rsquarter=-1~上一季|0~這一季|1~下一季|+other~{0}季後|-other~{0}季前
        rnquarter=-1~上一季|0~這一季|1~下一季|+other~{0}季後|-other~{0}季前
        uwyear={0}年
        usyear={0}年
        unyear={0}年
        uwmonth={0}個月
        usmonth={0}個月
        unmonth={0}月
        uwweek={0}週
        usweek={0}週
        unweek={0}週
        uwday={0}天
        usday={0}天
        unday={0}天
        uwhour={0}小時
        ushour={0}小時
        unhour={0}時
        uwminute={0}分鐘
        usminute={0}分鐘
        unminute={0}分
        uwsecond={0}秒
        ussecond={0}秒
        unsecond={0}秒
        uwmillisecond={0}毫秒
        usmillisecond={0}毫秒
        unmillisecond={0}毫秒
        uwmicrosecond={0}微秒
        usmicrosecond={0}微秒
        unmicrosecond={0}μs
        uwnanosecond={0}奈秒
        usnanosecond={0}奈秒
        unnanosecond={0}ns
        uwbyte={0} byte
        usbyte={0} byte
        unbyte={0}byte
        uwkilobyte={0} kB
        uskilobyte={0} kB
        unkilobyte={0}kB
        uwmegabyte={0} MB
        usmegabyte={0} MB
        unmegabyte={0}MB
        uwgigabyte={0} GB
        usgigabyte={0} GB
        ungigabyte={0}GB
        uwterabyte={0} TB
        usterabyte={0} TB
        unterabyte={0}TB
        uwpetabyte={0} PB
        uspetabyte={0} PB
        unpetabyte={0}PB
        law={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        las={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        lan={0}和{1}|{0}、{1}|{0}、{1}|{0}和{1}
        low={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        los={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        lon={0}或{1}|{0}、{1}|{0}、{1}|{0}或{1}
        luw={0}{1}|{0}{1}|{0}{1}|{0}{1}
        lus={0}{1}|{0}{1}|{0}{1}|{0}{1}
        lun={0}{1}|{0}{1}|{0}{1}|{0}{1}
        cUSD=US$|$|美元|
        cEUR=€|€|歐元|
        cGBP=£|£|英鎊|
        cJPY=¥|¥|日圓|
        cBRL=R$|R$|巴西雷亞爾|
        cCNY=CN¥|¥|人民幣|
        cINR=₹|₹|印度盧比|
        cCAD=CA$|$|加幣|
        cAUD=AU$|$|澳幣|
        cMXN=MX$|$|墨西哥披索|
        cKRW=￦|₩|韓元|
        cCHF=CHF||瑞士法郎|
        cSEK=SEK|kr|瑞典克朗|
        cNOK=NOK|kr|挪威克朗|
        cDKK=DKK|kr|丹麥克朗|
        cPLN=PLN|zł|波蘭茲羅提|
        cCZK=CZK|Kč|捷克克朗|
        cHUF=HUF|Ft|匈牙利福林|
        cTRY=TRY|₺|土耳其里拉|
        cRUB=RUB|₽|俄羅斯盧布|
        cUAH=UAH|₴|烏克蘭格里夫納|
        cILS=₪|₪|以色列新謝克爾|
        cZAR=ZAR|R|南非蘭特|
        cARS=ARS|$|阿根廷披索|
        cCLP=CLP|$|智利披索|
        cCOP=COP|$|哥倫比亞披索|
        cPEN=PEN||秘魯太陽幣|
        cNZD=NZ$|$|紐西蘭幣|
        cHKD=HK$|$|港幣|
        cSGD=SGD|$|新加坡幣|
        cTWD=$|$|新台幣|元
        cTHB=THB|฿|泰銖|
        cIDR=IDR|Rp|印尼盾|
        cMYR=MYR|RM|馬來西亞令吉|
        cPHP=PHP|₱|菲律賓披索|
        cVND=₫|₫|越南盾|
        cSAR=SAR||沙烏地里亞爾|
        cAED=AED||阿拉伯聯合大公國迪爾汗|
        cEGP=EGP|E£|埃及鎊|
        cNGN=NGN|₦|奈及利亞奈拉|
        cp={0}{1}
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}時間|{0} (+0)|{0} (+1)
        zAmerica_Eastern=東部時間|東部標準時間|東部夏令時間|ET|EST|EDT
        zAmerica_Central=中部時間|中部標準時間|中部夏令時間|CT|CST|CDT
        zAmerica_Mountain=山區時間|山區標準時間|山區夏令時間|MT|MST|MDT
        zAmerica_Pacific=太平洋時間|太平洋標準時間|太平洋夏令時間|PT|PST|PDT
        zAlaska=阿拉斯加時間|阿拉斯加標準時間|阿拉斯加夏令時間|AKT|AKST|AKDT
        zHawaii_Aleutian=夏威夷-阿留申時間|夏威夷-阿留申標準時間|夏威夷-阿留申夏令時間|HAT|HAST|HADT
        zAtlantic=大西洋時間|大西洋標準時間|大西洋夏令時間|AT|AST|ADT
        zBrasilia=巴西利亞時間|巴西利亞標準時間|巴西利亞夏令時間|||
        zArgentina=阿根廷時間|阿根廷標準時間|阿根廷夏令時間|||
        zChile=智利時間|智利標準時間|智利夏令時間|||
        zColombia=哥倫比亞時間|哥倫比亞標準時間|哥倫比亞夏令時間|||
        zGMT=|格林威治標準時間|||GMT|
        zEurope_Western=西歐時間|西歐標準時間|西歐夏令時間|||
        zEurope_Central=中歐時間|中歐標準時間|中歐夏令時間|||
        zEurope_Eastern=東歐時間|東歐標準時間|東歐夏令時間|||
        zMoscow=莫斯科時間|莫斯科標準時間|莫斯科夏令時間|||
        zIsrael=以色列時間|以色列標準時間|以色列夏令時間|||
        zGulf=|波斯灣海域標準時間||||
        zIndia=|印度標準時間||||
        zPakistan=巴基斯坦時間|巴基斯坦標準時間|巴基斯坦夏令時間|||
        zIndochina=|中南半島時間||||
        zChina=中國時間|中國標準時間|中國夏令時間|||
        zHong_Kong=香港時間|香港標準時間|香港夏令時間|||
        zSingapore=|新加坡標準時間||||
        zJapan=日本時間|日本標準時間|日本夏令時間|||
        zKorea=韓國時間|韓國標準時間|韓國夏令時間|||
        zAustralia_Western=澳洲西部時間|澳洲西部標準時間|澳洲西部夏令時間|||
        zAustralia_Central=澳洲中部時間|澳洲中部標準時間|澳洲中部夏令時間|||
        zAustralia_Eastern=澳洲東部時間|澳洲東部標準時間|澳洲東部夏令時間|||
        zLord_Howe=豪勳爵島時間|豪勳爵島標準時間|豪勳爵島夏令時間|||
        zNew_Zealand=紐西蘭時間|紐西蘭標準時間|紐西蘭夏令時間|||
        zAfrica_Southern=|南非標準時間||||
        zAfrica_Western=西非時間|西非標準時間|西非夏令時間|||
        zAfrica_Eastern=|東非時間||||
        zOwn=世界標準時間|英國夏令時間|愛爾蘭標準時間|
        Nl=aa~阿法文|af~南非荷蘭文|am~阿姆哈拉文|ar~阿拉伯文|as~阿薩姆文|az~亞塞拜然文|be~白俄羅斯文|bg~保加利亞文|bn~孟加拉文|bo~藏文|bs~波士尼亞文|ca~加泰蘭文|cs~捷克文|cy~威爾斯文|da~丹麥文|de~德文|el~希臘文|en~英文|eo~世界文|es~西班牙文|et~愛沙尼亞文|eu~巴斯克文|fa~波斯文|fi~芬蘭文|fil~菲律賓文|fr~法文|ga~愛爾蘭文|gl~加利西亞文|gu~古吉拉特文|he~希伯來文|hi~印地文|hr~克羅埃西亞文|hu~匈牙利文|hy~亞美尼亞文|id~印尼文|is~冰島文|it~義大利文|ja~日文|jv~爪哇文|ka~喬治亞文|kk~哈薩克文|km~高棉文|kn~坎那達文|ko~韓文|ku~庫德文|ky~吉爾吉斯文|la~拉丁文|lb~盧森堡文|lo~寮文|lt~立陶宛文|lv~拉脫維亞文|mg~馬達加斯加文|mi~毛利文|mk~馬其頓文|ml~馬來亞拉姆文|mn~蒙古文|mr~馬拉地文|ms~馬來文|mt~馬爾他文|my~緬甸文|nb~書面挪威文|ne~尼泊爾文|nl~荷蘭文|nn~新挪威文|no~挪威文|or~歐迪亞文|pa~旁遮普文|pl~波蘭文|ps~普什圖文|pt~葡萄牙文|qu~蓋楚瓦文|ro~羅馬尼亞文|ru~俄文|rw~盧安達文|sa~梵文|sd~信德文|si~僧伽羅文|sk~斯洛伐克文|sl~斯洛維尼亞文|so~索馬利文|sq~阿爾巴尼亞文|sr~塞爾維亞文|su~巽他文|sv~瑞典文|sw~史瓦希里文|ta~坦米爾文|te~泰盧固文|tg~塔吉克文|th~泰文|tk~土庫曼文|tl~塔加路族文|tr~土耳其文|tt~韃靼文|ug~維吾爾文|uk~烏克蘭文|ur~烏都文|uz~烏茲別克文|vi~越南文|wo~沃洛夫文|xh~科薩文|yi~意第緒文|yo~約魯巴文|yue~粵語|zh~中文|zh_Hans~簡體中文|zh_Hant~繁體中文|zu~祖魯文
        Nr=001~世界|150~歐洲|419~拉丁美洲|AC~阿森松島|AD~安道爾|AE~阿拉伯聯合大公國|AF~阿富汗|AG~安地卡及巴布達|AI~安奎拉|AL~阿爾巴尼亞|AM~亞美尼亞|AO~安哥拉|AQ~南極洲|AR~阿根廷|AS~美屬薩摩亞|AT~奧地利|AU~澳洲|AW~荷屬阿魯巴|AX~奧蘭群島|AZ~亞塞拜然|BA~波士尼亞與赫塞哥維納|BB~巴貝多|BD~孟加拉|BE~比利時|BF~布吉納法索|BG~保加利亞|BH~巴林|BI~蒲隆地|BJ~貝南|BL~聖巴瑟米|BM~百慕達|BN~汶萊|BO~玻利維亞|BQ~荷蘭加勒比區|BR~巴西|BS~巴哈馬|BT~不丹|BV~布威島|BW~波札那|BY~白俄羅斯|BZ~貝里斯|CA~加拿大|CC~科克斯（基靈）群島|CD~剛果（金夏沙）|CF~中非共和國|CG~剛果（布拉薩）|CH~瑞士|CI~象牙海岸|CK~庫克群島|CL~智利|CM~喀麥隆|CN~中國大陸|CO~哥倫比亞|CP~克里派頓島|CR~哥斯大黎加|CU~古巴|CV~維德角|CW~庫拉索|CX~聖誕島|CY~賽普勒斯|CZ~捷克|DE~德國|DG~迪亞哥加西亞島|DJ~吉布地|DK~丹麥|DM~多米尼克|DO~多明尼加共和國|DZ~阿爾及利亞|EA~休達與梅利利亞|EC~厄瓜多|EE~愛沙尼亞|EG~埃及|EH~西撒哈拉|ER~厄利垂亞|ES~西班牙|ET~衣索比亞|EU~歐盟|EZ~歐元區|FI~芬蘭|FJ~斐濟|FK~福克蘭群島|FM~密克羅尼西亞|FO~法羅群島|FR~法國|GA~加彭|GB~英國|GD~格瑞那達|GE~喬治亞|GF~法屬圭亞那|GG~根息|GH~迦納|GI~直布羅陀|GL~格陵蘭|GM~甘比亞|GN~幾內亞|GP~瓜地洛普|GQ~赤道幾內亞|GR~希臘|GS~南喬治亞與南三明治群島|GT~瓜地馬拉|GU~關島|GW~幾內亞比索|GY~蓋亞那|HK~香港|HM~赫德島及麥唐納群島|HN~宏都拉斯|HR~克羅埃西亞|HT~海地|HU~匈牙利|IC~加那利群島|ID~印尼|IE~愛爾蘭|IL~以色列|IM~曼島|IN~印度|IO~查戈斯群島|IQ~伊拉克|IR~伊朗|IS~冰島|IT~義大利|JE~澤西島|JM~牙買加|JO~約旦|JP~日本|KE~肯亞|KG~吉爾吉斯|KH~柬埔寨|KI~吉里巴斯|KM~葛摩|KN~聖克里斯多福及尼維斯|KP~北韓|KR~南韓|KW~科威特|KY~開曼群島|KZ~哈薩克|LA~寮國|LB~黎巴嫩|LC~聖露西亞|LI~列支敦斯登|LK~斯里蘭卡|LR~賴比瑞亞|LS~賴索托|LT~立陶宛|LU~盧森堡|LV~拉脫維亞|LY~利比亞|MA~摩洛哥|MC~摩納哥|MD~摩爾多瓦|ME~蒙特內哥羅|MF~法屬聖馬丁|MG~馬達加斯加|MH~馬紹爾群島|MK~北馬其頓|ML~馬利|MM~緬甸|MN~蒙古|MO~澳門|MP~北馬利安納群島|MQ~馬丁尼克|MR~茅利塔尼亞|MS~蒙哲臘|MT~馬爾他|MU~模里西斯|MV~馬爾地夫|MW~馬拉威|MX~墨西哥|MY~馬來西亞|MZ~莫三比克|NA~納米比亞|NC~新喀里多尼亞|NE~尼日|NF~諾福克島|NG~奈及利亞|NI~尼加拉瓜|NL~荷蘭|NO~挪威|NP~尼泊爾|NR~諾魯|NU~紐埃島|NZ~紐西蘭|OM~阿曼|PA~巴拿馬|PE~秘魯|PF~法屬玻里尼西亞|PG~巴布亞紐幾內亞|PH~菲律賓|PK~巴基斯坦|PL~波蘭|PM~聖皮埃與密克隆群島|PN~皮特肯群島|PR~波多黎各|PS~巴勒斯坦自治區|PT~葡萄牙|PW~帛琉|PY~巴拉圭|QA~卡達|QO~大洋洲邊疆群島|RE~留尼旺|RO~羅馬尼亞|RS~塞爾維亞|RU~俄羅斯|RW~盧安達|SA~沙烏地阿拉伯|SB~索羅門群島|SC~塞席爾|SD~蘇丹|SE~瑞典|SG~新加坡|SH~聖赫勒拿島|SI~斯洛維尼亞|SJ~挪威屬斯瓦巴及尖棉|SK~斯洛伐克|SL~獅子山共和國|SM~聖馬利諾|SN~塞內加爾|SO~索馬利亞|SR~蘇利南|SS~南蘇丹|ST~聖多美普林西比|SV~薩爾瓦多|SX~荷屬聖馬丁|SY~敘利亞|SZ~史瓦帝尼|TA~特里斯坦達庫尼亞群島|TC~土克斯及開科斯群島|TD~查德|TF~法屬南部屬地|TG~多哥|TH~泰國|TJ~塔吉克|TK~托克勞群島|TL~東帝汶|TM~土庫曼|TN~突尼西亞|TO~東加|TR~土耳其|TT~千里達及托巴哥|TV~吐瓦魯|TW~台灣|TZ~坦尚尼亞|UA~烏克蘭|UG~烏干達|UM~美國本土外小島嶼|UN~聯合國|US~美國|UY~烏拉圭|UZ~烏茲別克|VA~梵蒂岡|VC~聖文森及格瑞那丁|VE~委內瑞拉|VG~英屬維京群島|VI~美屬維京群島|VN~越南|VU~萬那杜|WF~瓦利斯群島和富圖那群島|WS~薩摩亞|XA~偽區域|XB~偽比迪|XK~科索沃|YE~葉門|YT~馬約特島|ZA~南非|ZM~尚比亞|ZW~辛巴威|ZZ~未知區域
        cXXX=¤|¤|未知貨幣
        Nv=電腦
        Ns=Latn~拉丁字母|Cyrl~西里爾文字|Arab~阿拉伯字母|Hans~簡體中文|Hant~繁體中文|Jpan~日文|Kore~韓文|Grek~希臘字母|Hebr~希伯來文|Deva~天城文|Thai~泰文
        Np={0}（{1}）|{0}，{1}|{0}：{1}
        q=「|」|『|』
        """#
    private static let zh_HK = #"""
        <zh_Hant
        ks=0K|00K|000K|0M|00M|000M|0B|00B|000B|0T|00T|000T
        Qa=Q1|Q2|Q3|Q4
        qa=1季|2季|3季|4季
        Gw=公元前|公元
        Ga=公元前|公元
        Gn=公元前|公元
        Ba=afternoon1~中午|afternoon2~下午|evening1~晚上|morning1~早上|morning2~上午|night1~凌晨
        D=zzzz ah:mm:ss|z ah:mm:ss|ah:mm:ss|ah:mm|y年M月d日 EEEE|y年M月d日|y年M月d日|d/M/y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~Bh時|Bhm~Bh:mm|Bhms~Bh:mm:ss|E~ccc|EBhm~E Bh:mm|EBhms~E Bh:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d E|Ehm~E ah:mm|Ehms~E ah:mm:ss|Gy~Gy年|GyMMM~Gy年M月|GyMMMEd~Gy年M月d日 E|GyMMMd~Gy年M月d日|GyMd~G y/M/d|H~H時|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~v HH:mm:ss|Hmv~v HH:mm|M~M月|MEd~d/M（E）|MMM~LLL|MMMEd~M月d日 E|MMMMd~M月d日|MMMd~M月d日|MMdd~dd/MM|Md~d/M|d~d日|h~ah時|hm~ah:mm|hms~ah:mm:ss|hmsv~ah:mm:ss [v]|hmv~ah:mm [v]|ms~mm:ss|y~y年|yM~M/y|yMEEEEd~y年M月d日 EEEE|yMEd~d/M/y（E）|yMM~MM/y|yMMM~y年M月|yMMMEd~y年M月d日 E|yMMMM~y年M月|yMMMd~y年M月d日|yMd~d/M/y|yQQQ~y年QQQ|yQQQQ~y年QQQQ
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|紀元|年|季度|月|星期|星期幾|日|小時|分鐘|秒|時區
        rwyear=-1~上年|0~今年|1~下年|+other~{0}年後|-other~{0}年前
        rsyear=-1~上年|0~今年|1~下年|+other~{0}年後|-other~{0}年前
        rnyear=-1~上年|0~今年|1~下年|+other~{0}年後|-other~{0}年前
        rwweek=-1~上星期|0~本星期|1~下星期|+other~{0}星期後|-other~{0}星期前
        rsweek=-1~上星期|0~本星期|1~下星期|+other~{0}星期後|-other~{0}星期前
        rnweek=-1~上星期|0~本星期|1~下星期|+other~{0}星期後|-other~{0}星期前
        rwday=-1~昨日|-2~前日|0~今日|1~明日|2~後日|+other~{0}日後|-other~{0}日前
        rsday=-1~昨日|-2~前日|0~今日|1~明日|2~後日|+other~{0}日後|-other~{0}日前
        rnday=-1~昨日|-2~前日|0~今日|1~明日|2~後日|+other~{0}日後|-other~{0}日前
        rwhour=0~這個小時|+other~{0}小時後|-other~{0}小時前
        rshour=0~這個小時|+other~{0}小時後|-other~{0}小時前
        rnhour=0~這個小時|+other~{0}小時後|-other~{0}小時前
        rwminute=0~這分鐘|+other~{0}分鐘後|-other~{0}分鐘前
        rsminute=0~這分鐘|+other~{0}分鐘後|-other~{0}分鐘前
        rnminute=0~這分鐘|+other~{0}分後|-other~{0}分前
        rwquarter=-1~上一季|0~今季|1~下一季|+other~{0}季後|-other~{0}季前
        rsquarter=-1~上季|0~今季|1~下季|+other~{0}季後|-other~{0}季前
        rnquarter=-1~上季|0~今季|1~下季|+other~+{0}Q|-other~-{0}Q
        unmonth={0}個月
        uwweek={0}星期
        usweek={0}星期
        uwday={0}日
        usday={0}日
        unday={0}日
        unhour={0}小時
        uwnanosecond={0}納秒
        usnanosecond={0}納秒
        uwbyte={0}位元組
        law={0}及{1}|{0}、{1}|{0}、{1}|{0}及{1}
        las={0}及{1}|{0}、{1}|{0}、{1}|{0}及{1}
        lan={0}及{1}|{0}、{1}|{0}、{1}|{0}和{1}
        cCAD=CA$|$|加拿大元|
        cAUD=AU$|$|澳元|
        cKRW=₩|₩|韓元|
        cNZD=NZ$|$|紐西蘭元|
        cHKD=HK$|$|港元|
        cSGD=SGD|$|新加坡元|
        cTWD=NT$|$|新台幣|元
        cSAR=SAR||沙特阿拉伯里亞爾|
        cAED=AED||阿拉伯聯合酋長國迪爾汗|
        cNGN=NGN|₦|尼日利亞奈拉|
        z=GMT{0}|GMT|+HH:mm;-HH:mm|{0}時間|{0}標準時間|{0}夏令時間
        zAmerica_Eastern=北美東部時間|北美東部標準時間|北美東部夏令時間|ET|EST|EDT
        zAmerica_Central=北美中部時間|北美中部標準時間|北美中部夏令時間|CT|CST|CDT
        zAmerica_Mountain=北美山區時間|北美山區標準時間|北美山區夏令時間|MT|MST|MDT
        zAmerica_Pacific=北美太平洋時間|北美太平洋標準時間|北美太平洋夏令時間|PT|PST|PDT
        zGulf=|波斯灣海域時間||||
        zIndia=|印度時間||||
        zSingapore=|新加坡時間||||
        zAfrica_Southern=|南非時間||||
        Nl=aa~阿法爾文|af~南非荷蘭文|am~岩哈拉語|ar~阿拉伯文|as~阿薩姆文|az~阿塞拜疆文|be~白俄羅斯文|bg~保加利亞文|bn~孟加拉文|bo~藏文|bs~波斯尼亞文|ca~加泰隆尼亞文|cs~捷克文|cy~威爾斯文|da~丹麥文|de~德文|el~希臘文|en~英文|eo~世界語|es~西班牙文|et~愛沙尼亞文|eu~巴斯克文|fa~波斯文|fi~芬蘭文|fil~菲律賓文|fr~法文|ga~愛爾蘭文|gl~加里西亞文|gu~古吉拉特文|he~希伯來文|hi~印地文|hr~克羅地亞文|hu~匈牙利文|hy~亞美尼亞文|id~印尼文|is~冰島文|it~意大利文|ja~日文|jv~爪哇文|ka~格魯吉亞文|kk~哈薩克文|km~高棉文|kn~坎納達文|ko~韓文|ku~庫德文|ky~吉爾吉斯文|la~拉丁文|lb~盧森堡文|lo~老撾文|lt~立陶宛文|lv~拉脫維亞文|mg~馬拉加斯文|mi~毛利文|mk~馬其頓文|ml~馬拉雅拉姆文|mn~蒙古文|mr~馬拉地文|ms~馬來文|mt~馬耳他文|my~緬甸文|nb~書面挪威文|ne~尼泊爾文|nl~荷蘭文|nn~新挪威文|no~挪威文|or~奧里雅文|pa~旁遮普文|pl~波蘭文|ps~普什圖文|pt~葡萄牙文|qu~蓋楚瓦文|ro~羅馬尼亞文|ru~俄文|rw~盧旺達文|sa~梵文|sd~信德文|si~僧伽羅文|sk~斯洛伐克文|sl~斯洛文尼亞文|so~索馬里文|sq~阿爾巴尼亞文|sr~塞爾維亞文|su~巽他文|sv~瑞典文|sw~史瓦希里文|ta~泰米爾文|te~泰盧固文|tg~塔吉克文|th~泰文|tk~土庫曼文|tl~塔加路族文|tr~土耳其文|tt~韃靼文|ug~維吾爾文|uk~烏克蘭文|ur~烏爾都文|uz~烏茲別克文|vi~越南文|wo~沃洛夫文|xh~科薩文|yi~意第緒文|yo~約魯巴文|yue~廣東話|zh~中文|zh_Hans~簡體中文|zh_Hant~繁體中文|zu~祖魯文
        Nr=001~世界|150~歐洲|419~拉丁美洲|AC~阿森松島|AD~安道爾|AE~阿拉伯聯合酋長國|AF~阿富汗|AG~安提瓜和巴布達|AI~安奎拉|AL~阿爾巴尼亞|AM~亞美尼亞|AO~安哥拉|AQ~南極洲|AR~阿根廷|AS~美屬薩摩亞|AT~奧地利|AU~澳洲|AW~阿魯巴|AX~奧蘭群島|AZ~亞塞拜疆|BA~波斯尼亞和黑塞哥維那|BB~巴巴多斯|BD~孟加拉|BE~比利時|BF~布基納法索|BG~保加利亞|BH~巴林|BI~布隆迪|BJ~貝寧|BL~聖巴泰勒米|BM~百慕達|BN~汶萊|BO~玻利維亞|BQ~荷蘭加勒比區|BR~巴西|BS~巴哈馬|BT~不丹|BV~鮑威特島|BW~博茨瓦納|BY~白俄羅斯|BZ~伯利茲|CA~加拿大|CC~科科斯（基林）群島|CD~剛果（金夏沙）|CF~中非共和國|CG~剛果（布拉薩）|CH~瑞士|CI~科特迪瓦|CK~庫克群島|CL~智利|CM~喀麥隆|CN~中國大陸|CO~哥倫比亞|CP~克里珀頓島|CR~哥斯達黎加|CU~古巴|CV~佛得角|CW~庫拉索|CX~聖誕島|CY~塞浦路斯|CZ~捷克|DE~德國|DG~迪亞哥加西亞島|DJ~吉布提|DK~丹麥|DM~多米尼克|DO~多米尼加共和國|DZ~阿爾及利亞|EA~休達與梅利利亞|EC~厄瓜多爾|EE~愛沙尼亞|EG~埃及|EH~西撒哈拉|ER~厄立特里亞|ES~西班牙|ET~埃塞俄比亞|EU~歐盟|EZ~歐元區|FI~芬蘭|FJ~斐濟|FK~福克蘭群島|FM~密克羅尼西亞|FO~法羅群島|FR~法國|GA~加蓬|GB~英國|GD~格林納達|GE~格魯吉亞|GF~法屬圭亞那|GG~根息|GH~加納|GI~直布羅陀|GL~格陵蘭|GM~岡比亞|GN~幾內亞|GP~瓜地洛普|GQ~赤道幾內亞|GR~希臘|GS~南佐治亞島與南桑威奇群島|GT~危地馬拉|GU~關島|GW~幾內亞比紹|GY~圭亞那|HK~香港|HM~赫德島及麥唐納群島|HN~洪都拉斯|HR~克羅地亞|HT~海地|HU~匈牙利|IC~加那利群島|ID~印尼|IE~愛爾蘭|IL~以色列|IM~馬恩島|IN~印度|IO~查戈斯群島|IQ~伊拉克|IR~伊朗|IS~冰島|IT~意大利|JE~澤西島|JM~牙買加|JO~約旦|JP~日本|KE~肯尼亞|KG~吉爾吉斯|KH~柬埔寨|KI~吉里巴斯|KM~科摩羅|KN~聖基茨和尼維斯|KP~北韓|KR~南韓|KW~科威特|KY~開曼群島|KZ~哈薩克|LA~老撾|LB~黎巴嫩|LC~聖盧西亞|LI~列支敦士登|LK~斯里蘭卡|LR~利比里亞|LS~萊索托|LT~立陶宛|LU~盧森堡|LV~拉脫維亞|LY~利比亞|MA~摩洛哥|MC~摩納哥|MD~摩爾多瓦|ME~黑山|MF~法屬聖馬丁|MG~馬達加斯加|MH~馬紹爾群島|MK~北馬其頓|ML~馬里|MM~緬甸|MN~蒙古|MO~澳門|MP~北馬利安納群島|MQ~馬丁尼克|MR~毛里塔尼亞|MS~蒙特塞拉特|MT~馬耳他|MU~毛里裘斯|MV~馬爾代夫|MW~馬拉維|MX~墨西哥|MY~馬來西亞|MZ~莫桑比克|NA~納米比亞|NC~新喀里多尼亞|NE~尼日爾|NF~諾福克島|NG~尼日利亞|NI~尼加拉瓜|NL~荷蘭|NO~挪威|NP~尼泊爾|NR~瑙魯|NU~紐埃島|NZ~紐西蘭|OM~阿曼|PA~巴拿馬|PE~秘魯|PF~法屬波利尼西亞|PG~巴布亞新畿內亞|PH~菲律賓|PK~巴基斯坦|PL~波蘭|PM~聖皮埃與密克隆群島|PN~皮特凱恩島|PR~波多黎各|PS~巴勒斯坦領土|PT~葡萄牙|PW~帛琉|PY~巴拉圭|QA~卡塔爾|QO~大洋洲邊疆群島|RE~留尼旺|RO~羅馬尼亞|RS~塞爾維亞|RU~俄羅斯|RW~盧旺達|SA~沙地阿拉伯|SB~所羅門群島|SC~塞舌爾|SD~蘇丹|SE~瑞典|SG~新加坡|SH~聖赫勒拿島|SI~斯洛文尼亞|SJ~斯瓦爾巴特群島及揚馬延島|SK~斯洛伐克|SL~塞拉利昂|SM~聖馬力諾|SN~塞內加爾|SO~索馬里|SR~蘇里南|SS~南蘇丹|ST~聖多美和普林西比|SV~薩爾瓦多|SX~荷屬聖馬丁|SY~敘利亞|SZ~斯威士蘭|TA~特里斯坦達庫尼亞群島|TC~特克斯和凱科斯群島|TD~乍得|TF~法屬南部領地|TG~多哥|TH~泰國|TJ~塔吉克|TK~托克勞群島|TL~東帝汶|TM~土庫曼|TN~突尼西亞|TO~湯加|TR~土耳其|TT~千里達和多巴哥|TV~圖瓦盧|TW~台灣|TZ~坦桑尼亞|UA~烏克蘭|UG~烏干達|UM~美國本土外小島嶼|UN~聯合國|US~美國|UY~烏拉圭|UZ~烏茲別克|VA~梵蒂岡|VC~聖文森特和格林納丁斯|VE~委內瑞拉|VG~英屬維爾京群島|VI~美屬維爾京群島|VN~越南|VU~瓦努阿圖|WF~瓦利斯群島和富圖那群島|WS~薩摩亞|XA~偽區域|XB~偽比迪|XK~科索沃|YE~也門|YT~馬約特|ZA~南非|ZM~贊比亞|ZW~津巴布韋|ZZ~未知區域
        """#
    private static let en_150 = #"""
        <en_001
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E d/M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zEurope_Western=Western European Time|Western European Standard Time|Western European Summer Time|WET|WET|WEST
        zEurope_Central=Central European Time|Central European Standard Time|Central European Summer Time|CET|CET|CEST
        zEurope_Eastern=Eastern European Time|Eastern European Standard Time|Eastern European Summer Time|EET|EET|EEST
        """#
    private static let de_AT = #"""
        <de
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤ #,##0.00|¤ #,##0.00|,|.
        Mw=Jänner|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember
        Ma=Jän.|Feb.|März|Apr.|Mai|Juni|Juli|Aug.|Sep.|Okt.|Nov.|Dez.
        La=Jän|Feb|Mär|Apr|Mai|Jun|Jul|Aug|Sep|Okt|Nov|Dez
        """#
    private static let de_IT = #"""
        <de
        Mw=Jänner|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember
        Ma=Jän.|Feb.|März|Apr.|Mai|Juni|Juli|Aug.|Sep.|Okt.|Nov.|Dez.
        La=Jän|Feb|Mär|Apr|Mai|Jun|Jul|Aug|Sep|Okt|Nov|Dez
        """#
    private static let de_LI = #"""
        <de
        n=.|'|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        cEUR=EUR|€|Euro|
        """#
    private static let de_LU = #"""
        <de
        an=vorm.|nachm.
        """#
    private static let en_AE = #"""
        <en
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E, h:mm B|EBhms~E, h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        zGulf=|Gulf Standard Time|||GST|
        """#
    private static let en_AI = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_AL = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        D=h:mm:ss a, zzzz|h:mm:ss a, z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d.M.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_AR = #"""
        <en_001
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤ #,##0.00|¤ #,##0.00;(¤ #,##0.00)
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1} {0}|{1}, {0}|{1}, {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss (vvvv)|Hmv~H:mm v|M~L|MEd~E dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cARS=$|$|Argentine Peso|one~Argentine peso;other~Argentine pesos
        """#
    private static let en_AT = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤ #,##0.00|¤ #,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d. MMMM y|d. MMMM y|dd.MM.y|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d. MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEEEEd~EEEE, d.M.|MEd~E d.M.|MMM~LLL|MMMEEEEd~EEEE, d. MMM|MMMEd~E d. MMM|MMMMEEEEd~EEEE, d. MMMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~dd/MM|Md~d.M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEEEEd~EEEE, d.M.y|yMEd~E d.M.y|yMMM~MMM y|yMMMEEEEd~EEEE, d. MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_BD = #"""
        <en_001
        n=.|,|%|+|-|E|∞|NaN|1|#,##,##0.###|#,##,##0%|#,##,##0.00¤|#,##,##0.00¤;(#,##,##0.00¤)
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM, y|d MMMM, y|d MMM, y|d/M/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d E|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM, y G|GyMMMd~d MMM, y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM, y|yMMMM~MMMM y|yMMMd~d MMM, y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zIndia=|India Standard Time|||IST|
        """#
    private static let en_BE = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_BG = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|0.00 ¤|0.00 ¤;(0.00 ¤)
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE, d MMMM y|d MMMM y|d MMM y|d.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d.MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, d.MM.y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_BI = #"""
        <en
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, MMMM d, y|MMMM d, y|MMM d, y|M/d/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_BN = #"""
        <en_001
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        rsmonth=-1~last mth|0~this mth|1~next mth|+one~in {0} mth|+other~in {0} mth|-one~{0} mth ago|-other~{0} mth ago
        rsquarter=-1~last qtr|0~this qtr|1~next qtr|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        rnquarter=-1~last qtr|0~this qtr|1~next qtr|+one~in {0} qtr|+other~in {0} qtr|-one~{0} qtr ago|-other~{0} qtr ago
        """#
    private static let en_BR = #"""
        <en_001
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E, d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~y QQQ|yQQQQ~y QQQQ
        """#
    private static let en_BW = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, dd MMMM y|dd MMMM y|dd MMM y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, dd MMM y G|GyMMMd~dd MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, dd MMM|MMMMd~d MMMM|MMMd~dd MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, dd MMM y|yMMMM~MMMM y|yMMMd~dd MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_BZ = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, dd MMMM y|dd MMMM y|dd-MMM-y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, dd MMM|MMMMd~d MMMM|MMMd~dd MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, dd MMM y|yMMMM~MMMM y|yMMMd~dd MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_CC = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_CH = #"""
        <en_150
        n=.|'|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤-#,##0.00|¤ #,##0.00;¤-#,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d.M.y G|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d.M.|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd.MM|Md~d.M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEd~E d.M.y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_CK = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cNZD=$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        """#
    private static let en_CL = #"""
        <en
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤#,##0.00;¤-#,##0.00|¤#,##0.00
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|dd-MM-y|dd-MM-yy|{1} {0}|{1}, {0}|{1}, {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~H:mm:ss (vvvv)|Hmv~H:mm v|M~L|MEd~E, dd-MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~MMMM d|MMMd~d MMM|Md~dd-MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM-y|yMEd~E dd-MM-y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd-MM-y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cCLP=$|$|Chilean Peso|one~Chilean peso;other~Chilean pesos
        """#
    private static let en_CM = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_CN = #"""
        <en
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, MMMM d, y|MMMM d, y|MMM d, y|y/M/d|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, MMM d, y G|GyMMMd~MMM d, y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, M/d|MMM~LLL|MMMEd~E, MMM d|MMMMd~MMMM d|MMMd~MMM d|Md~M/d|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y/M|yMEd~y/M/d, E|yMMM~MMM y|yMMMEd~E, MMM d, y|yMMMM~MMMM y|yMMMd~MMM d, y|yMd~y/M/d|yQQQ~QQQ y|yQQQQ~QQQQ y
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cJPY=JP¥|¥|Japanese Yen|Japanese yen
        cCNY=¥|¥|Chinese Yuan|Chinese yuan
        cKRW=￦|₩|South Korean Won|South Korean won
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        """#
    private static let en_CO = #"""
        <en
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤ #,##0.00|¤#,##0.00
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d/MM/y|d/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, H:mm|EHms~E, H:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~MMMM d|MMMd~d MMM|Md~d/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, d/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cCOP=$|$|Colombian Peso|one~Colombian peso;other~Colombian pesos
        """#
    private static let en_CV = #"""
        <en_001
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_CX = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_CZ = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE d MMMM y|d MMMM y|d. M. y|dd.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d.|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d. M. y G|GyMMMMEd~E d MMMM y G|GyMMMMd~d MMMM y G|GyMMMd~d. M. y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d. M.|MMM~LLL|MMMEd~E d. M.|MMMMEd~E d MMMM|MMMMd~d MMMM|MMMd~d. M.|MMdd~dd/MM|Md~d. M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E d. M. y|yMMM~MMM y|yMMMEd~E d. M. y|yMMMM~MMMM y|yMMMMEd~E d MMMM y|yMMMMd~d MMMM y|yMMMd~d. M. y|yMd~d. M. y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_DE = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d. MMMM y|d. MMMM y|d. MMM y|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEEEEd~EEEE, d. MMM y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEEEEd~EEEE, d.M.|MEd~E d.M.|MMM~LLL|MMMEEEEd~EEEE, d. MMM|MMMEd~E d. MMM|MMMMEEEEd~EEEE, d. MMMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~dd/MM|Md~d.M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M.y|yMEEEEd~EEEE, d.M.y|yMEd~E d.M.y|yMMM~MMM y|yMMMEEEEd~EEEE, d. MMM y|yMMMEd~E d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_DG = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_DK = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=HH.mm.ss zzzz|HH.mm.ss z|HH.mm.ss|HH.mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH.mm|EHms~E HH.mm.ss|Ed~E d|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH.mm|Hms~HH.mm.ss|Hmsv~HH.mm.ss v|Hmv~HH.mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~MM/y|yMEd~E d/M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cDKK=kr.|kr.|Danish Krone|one~Danish krone;other~Danish kroner
        """#
    private static let en_EE = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d. MMMM y|d. MMMM y|d. MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d. MMM y G|GyMMMd~d. MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM|MMM~LLL|MMMEd~E, d. MMM|MMMMEd~E, d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~dd/MM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, dd.MM.y|yMMM~MMM y|yMMMEd~E, d. MMM y|yMMMM~MMMM y|yMMMd~d. MMM y|yMd~dd.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_ER = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_FI = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=H.mm.ss zzzz|H.mm.ss z|H.mm.ss|H.mm|EEEE d. MMMM y|d. MMMM y|d. MMM y|d.M.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~ccc|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E H.mm|EHms~E H.mm.ss|Ed~E d.|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~LLL y G|GyMMMEd~E d. MMM y G|GyMMMd~d. MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~H.mm|Hms~H.mm.ss|Hmsv~H.mm.ss v|Hmv~H.mm v|M~L|MEd~E d.M.|MMM~LLL|MMMEd~E d. MMM|MMMMEd~E d. MMMM|MMMMd~d. MMMM|MMMd~d. MMM|MMdd~dd/MM|Md~d.M.|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~L.y|yMEd~E d.M.y|yMMM~LLL y|yMMMEd~E d. MMM y|yMMMM~LLLL y|yMMMMEd~E d. MMMM y|yMMMMd~d. MMMM y|yMMMd~d. MMM y|yMd~d.M.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_FK = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=GB£|£|British Pound|one~British pound;other~British pounds
        """#
    private static let en_FR = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E dd/MM|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E dd/MM/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_GG = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=£|£|UK Pound|one~UK pound;other~UK pounds
        """#
    private static let en_GH = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_GI = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=GB£|£|British Pound|one~British pound;other~British pounds
        """#
    private static let en_GM = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_GR = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~LLL y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E, d/M/y|yMMM~LLL y|yMMMEd~E, d MMM y|yMMMM~LLLL y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~y QQQ|yQQQQ~y QQQQ
        """#
    private static let en_HK = #"""
        <en_001
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d/M/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zHong_Kong=Hong Kong Time|Hong Kong Standard Time|Hong Kong Summer Time|HKT|HKT|HKST
        """#
    private static let en_HU = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|y. MMMM d., EEEE|y. MMMM d.|y. MMM d.|y. MM. dd.|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~B h|Bhm~B h:mm|Bhms~B h:mm:ss|E~ccc|EBhm~E B h:mm|EBhms~E B h:mm:ss|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~d., E|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~G y.|GyMMM~G y. MMM|GyMMMEd~G y. MMM d., E|GyMMMd~G y. MMM d.|GyMd~GGGGG y. MM. dd.|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~M. d., E|MMM~LLL|MMMEd~MMM d., E|MMMMd~MMMM d.|MMMd~MMM d.|MMdd~dd/MM|Md~M. d.|d~d|h~a h|hm~a h:mm|hms~a h:mm:ss|hmsv~a h:mm:ss v|hmv~a h:mm v|mmss~mm:ss|ms~mm:ss|y~y.|yM~y. M.|yMEd~y. MM. dd., E|yMMM~y. MMM|yMMMEd~y. MMM d., E|yMMMM~y. MMMM|yMMMd~y. MMM d.|yMd~y. MM. dd.|yQQQ~y. QQQ|yQQQQ~y. QQQQ
        """#
    private static let en_ID = #"""
        <en_001
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        D=HH.mm.ss zzzz|HH.mm.ss z|HH.mm.ss|HH.mm|EEEE, dd MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~ccc|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E HH.mm|EHms~E HH.mm.ss|Ed~E d|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH.mm|Hms~HH.mm.ss|Hmsv~HH.mm.ss v|Hmv~HH.mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss. a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cIDR=Rp|Rp|Indonesian Rupiah|other~Indonesian Rupiah;one~Indonesian rupiah
        """#
    private static let en_IE = #"""
        <en_001
        aw=a.m.|p.m.
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_IL = #"""
        <en_001
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E H:mm|EHms~E H:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~H:mm:ss v|Hmv~H:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_IM = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=£|£|UK Pound|one~UK pound;other~UK pounds
        """#
    private static let en_IO = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_JE = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=£|£|UK Pound|one~UK pound;other~UK pounds
        """#
    private static let en_JP = #"""
        <en
        D=H:mm:ss zzzz|H:mm:ss z|H:mm:ss|H:mm|EEEE, MMMM d, y|MMMM d, y|MMM d, y|y/MM/dd|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E K:mm a|Ehms~E K:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, MMM d, y G|GyMMMd~MMM d, y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~MM/dd E|MMM~LLL|MMMEd~E, MMM d|MMMMd~MMMM d|MMMd~MMM d|Md~MM/dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y/MM|yMEd~y/MM/dd E|yMMM~MMM y|yMMMEd~E, MMM d, y|yMMMM~MMMM y|yMMMd~MMM d, y|yMd~y/MM/dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        zJapan=Japan Time|Japan Standard Time|Japan Daylight Time||JST|JDT
        """#
    private static let en_KE = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_KI = #"""
        <en_001
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_KR = #"""
        <en
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, MMMM d, y|MMMM d, y|MMM d, y|M/d/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#
    private static let en_LR = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_LS = #"""
        <en_001
        cZAR=R|R|South African Rand|South African rand
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_LT = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        """#
    private static let en_LV = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#0.00|¤#0.00
        """#
    private static let en_MG = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_MH = #"""
        <en
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        """#
    private static let en_MM = #"""
        <en_001
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|¤ #,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_MO = #"""
        <en_001
        zHong_Kong=Hong Kong Time|Hong Kong Standard Time|Hong Kong Summer Time|HKT|HKT|HKST
        """#
    private static let en_MP = #"""
        <en
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        """#
    private static let en_MS = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_MT = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|dd MMMM y|dd MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~dd MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, dd MMM y|yMMMM~MMMM y|yMMMd~dd MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cGBP=GB£|£|British Pound|one~British pound;other~British pounds
        """#
    private static let en_MU = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_MV = #"""
        <en_001
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|dd-MM-y|d-M-yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#
    private static let en_MW = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_MX = #"""
        <en
        aw=a.m.|p.m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/yy|{1} {0}|{1}, {0}|{1}, {0}|{1} {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMMEd~E, d MMMM y G|GyMMMd~d MMM y G|GyMd~M/d/y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss (vvvv)|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E d MMM|MMMMEd~E, d MMMM|MMMMd~MMMM d|MMMd~d MMM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm:ss a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMMEd~E, d MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cMXN=$|$|Mexican Peso|one~Mexican peso;other~Mexican pesos
        """#
    private static let en_MY = #"""
        <en_001
        cMYR=RM|RM|Malaysian Ringgit|Malaysian ringgit
        """#
    private static let en_NA = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_NF = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_NG = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cNGN=₦|₦|Nigerian Naira|one~Nigerian naira;other~Nigerian nairas
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_NL = #"""
        <en_150
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;(¤ #,##0.00)
        """#
    private static let en_NO = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|¤ #,##0.00|¤ #,##0.00
        """#
    private static let en_NR = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_NU = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cNZD=$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        """#
    private static let en_NZ = #"""
        <en_001
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cNZD=$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        zAustralia_Western=Western Australia Time|Australian Western Standard Time|Australian Western Daylight Time|AWT|AWST|AWDT
        zAustralia_Central=Central Australia Time|Australian Central Standard Time|Australian Central Daylight Time|ACT|ACST|ACDT
        zAustralia_Eastern=Eastern Australia Time|Australian Eastern Standard Time|Australian Eastern Daylight Time|AET|AEST|AEDT
        zLord_Howe=Lord Howe Time|Lord Howe Standard Time|Lord Howe Daylight Time|LHT|LHST|LHDT
        zNew_Zealand=New Zealand Time|New Zealand Standard Time|New Zealand Daylight Time|NZT|NZST|NZDT
        """#
    private static let en_PH = #"""
        <en
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cJPY=JP¥|¥|Japanese Yen|Japanese yen
        """#
    private static let en_PK = #"""
        <en_001
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|dd-MMM-y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_PL = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        """#
    private static let en_PN = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cNZD=$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        """#
    private static let en_PT = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        """#
    private static let en_RU = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd.MM.y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_RW = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_SA = #"""
        <en
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E, h:mm B|EBhms~E, h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~M/d/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd/MM|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~dd/MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, dd/MM/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd/MM/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_SC = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_SD = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_SE = #"""
        <en_150
        n=,| |%|+|-|×10^|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|y-MM-dd|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~y-MM|yMEd~E, y-MM-dd|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~y-MM-dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        cSEK=kr|kr|Swedish Krona|one~Swedish krona;other~Swedish kronor
        """#
    private static let en_SG = #"""
        <en_001
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d MMMM y|d MMMM y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        rsmonth=-1~last mth|0~this mth|1~next mth|+one~in {0} mth|+other~in {0} mth|-one~{0} mth ago|-other~{0} mth ago
        rsquarter=-1~last qtr|0~this qtr|1~next qtr|+one~in {0} qtr|+other~in {0} qtrs|-one~{0} qtr ago|-other~{0} qtrs ago
        rnquarter=-1~last qtr|0~this qtr|1~next qtr|+one~in {0} qtr|+other~in {0} qtr|-one~{0} qtr ago|-other~{0} qtr ago
        cSGD=$|$|Singapore Dollar|one~Singapore dollar;other~Singapore dollars
        zSingapore=|Singapore Standard Time|||SGT|
        """#
    private static let en_SH = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cGBP=GB£|£|British Pound|one~British pound;other~British pounds
        """#
    private static let en_SI = #"""
        <en_150
        n=,|.|%|+|-|e|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|d. M. yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyM~MMM y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d. M. y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d. M.|MMM~LLL|MMMEd~E, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd/MM|Md~d. M.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E, d. M. y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d. M. y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let en_SK = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        """#
    private static let en_SL = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_SS = #"""
        <en_001
        cGBP=GB£|£|British Pound|one~British pound;other~British pounds
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_SX = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_SZ = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_TH = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM G y|d MMMM G y|d MMM y|d/M/yy|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#
    private static let en_TK = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cNZD=$|$|New Zealand Dollar|one~New Zealand dollar;other~New Zealand dollars
        """#
    private static let en_TR = #"""
        <en
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|%#,##0|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|d MMMM y EEEE|d MMMM y|d MMM y|d.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        cTRY=₺|₺|Turkish Lira|one~Turkish lira;other~Turkish Lira
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        zEurope_Western=Western European Time|Western European Standard Time|Western European Summer Time|WET|WET|WEST
        zEurope_Central=Central European Time|Central European Standard Time|Central European Summer Time|CET|CET|CEST
        zEurope_Eastern=Eastern European Time|Eastern European Standard Time|Eastern European Summer Time|EET|EET|EEST
        """#
    private static let en_TV = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cAUD=$|$|Australian Dollar|one~Australian dollar;other~Australian dollars
        """#
    private static let en_TW = #"""
        <en
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, MMMM d, y|MMMM d, y|MMM d, y|y/M/d|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cUSD=US$|$|US Dollar|one~US dollar;other~US dollars
        cKRW=￦|₩|South Korean Won|South Korean won
        cTWD=$|$|New Taiwan Dollar|one~New Taiwan dollar;other~New Taiwan dollars
        zAmerica_Eastern=Eastern Time|Eastern Standard Time|Eastern Daylight Time|||
        zAmerica_Central=Central Time|Central Standard Time|Central Daylight Time|||
        zAmerica_Mountain=Mountain Time|Mountain Standard Time|Mountain Daylight Time|||
        zAmerica_Pacific=Pacific Time|Pacific Standard Time|Pacific Daylight Time|||
        zAlaska=Alaska Time|Alaska Standard Time|Alaska Daylight Time|||
        zHawaii_Aleutian=Hawaii-Aleutian Time|Hawaii-Aleutian Standard Time|Hawaii-Aleutian Daylight Time|||
        zAtlantic=Atlantic Time|Atlantic Standard Time|Atlantic Daylight Time|||
        """#
    private static let en_TZ = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_UA = #"""
        <en_150
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let en_UG = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_ZA = #"""
        <en_001
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, dd MMMM y|dd MMMM y|dd MMM y|y/MM/dd|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, MM/dd|MMM~LLL|MMMEd~E, dd MMM|MMMMd~d MMMM|MMMd~dd MMM|MMdd~dd/MM|Md~MM/dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, y/MM/dd|yMMM~MMM y|yMMMEd~E, dd MMM y|yMMMM~MMMM y|yMMMd~dd MMM y|yMd~y/MM/dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        cZAR=R|R|South African Rand|South African rand
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_ZM = #"""
        <en_001
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let en_ZW = #"""
        <en_001
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, dd MMMM y|dd MMMM y|dd MMM,y|d/M/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, dd MMM|MMMMd~d MMMM|MMMd~dd MMM|MMdd~dd/MM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E, d/M/y|yMMM~MMM y|yMMMEd~E, dd MMM, y|yMMMM~MMMM y|yMMMd~dd MMM, y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        zAfrica_Southern=|South Africa Standard Time|||SAST|
        zAfrica_Western=West Africa Time|West Africa Standard Time|West Africa Summer Time|WAT|WAT|WAST
        zAfrica_Eastern=|East Africa Time|||EAT|
        """#
    private static let es_AG = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_AR = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00;(¤ #,##0.00)
        Qw=1.er trimestre|2.º trimestre|3.er trimestre|4.º trimestre
        Bw=afternoon1~tarde|morning1~madrugada|morning2~mañana|night1~noche|noon~del mediodía
        Ba=afternoon1~tarde|morning1~madrugada|morning2~mañana|night1~noche|noon~mediodía
        aw=a. m.|p. m.
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d 'de' MMM 'de' y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss (vvvv)|Hmv~HH:mm v|M~L|MEd~E d-M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M-y|yMEd~E, d/M/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d 'de' MMM 'de' y|yMd~d/M/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        rsday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} días|+other~dentro de {0} días|-one~hace {0} días|-other~hace {0} días
        rnday=-1~ayer|-2~anteayer|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} días|+other~dentro de {0} días|-one~hace {0} días|-other~hace {0} días
        rssecond=0~ahora|+one~dentro de {0} seg.|+other~dentro de {0} seg.|-one~hace {0} seg.|-other~hace {0} seg.
        rnsecond=0~ahora|+one~dentro de {0} seg.|+other~dentro de {0} seg.|-one~hace {0} seg.|-other~hace {0} seg.
        usyear=one~{0} año|other~{0} años
        unyear={0}a.
        ussecond={0} seg.
        unsecond={0}seg.
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cARS=$|$|peso argentino|one~peso argentino;other~pesos argentinos
        zArgentina=hora de Argentina|hora estándar de Argentina|hora de verano de Argentina|ART|ART|ARST
        aa=a. m.|p. m.
        """#
    private static let es_BB = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_BM = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_BO = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;(¤ #,##0.00)
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM 'de' y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        aa=a. m.|p. m.
        """#
    private static let es_BQ = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;(¤ #,##0.00)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_BR = #"""
        <es_419
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cBRL=R$|R$|real brasileño|one~real brasileño;other~reales brasileños
        """#
    private static let es_BS = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_BZ = #"""
        <es_419
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_CA = #"""
        <es_419
        ks=0|00k|000k|0 M|00 M|000 M|0k M|00k M|000k M|0 B|00 B|000 B
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cCAD=$|$|dólar canadiense|one~dólar canadiense;other~dólares canadienses
        zAmerica_Eastern=hora oriental|hora estándar oriental|hora de verano oriental|ET|EST|EDT
        zAmerica_Central=hora central|hora estándar central|hora de verano central|CT|CST|CDT
        zAmerica_Mountain=hora de la montaña|hora estándar de la montaña|hora de verano de la montaña|MT|MST|MDT
        zAmerica_Pacific=hora del Pacífico|hora estándar del Pacífico|hora de verano del Pacífico|PT|PST|PDT
        zAlaska=hora de Alaska|hora estándar de Alaska|hora de verano de Alaska|AKT|AKST|AKDT
        zAtlantic=hora del Atlántico|hora estándar del Atlántico|hora de verano del Atlántico|AT|AST|ADT
        """#
    private static let es_CL = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00;¤-#,##0.00|¤#,##0.00;¤-#,##0.00
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sep.|oct.|nov.|dic.
        La=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sept.|oct.|nov.|dic.
        Es=do|lu|ma|mi|ju|vi|sá
        qw=1.° trimestre|2.° trimestre|3.° trimestre|4.º trimestre
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|dd-MM-y|dd-MM-yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, dd-MM|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~dd-MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM-y|yMEd~E dd-MM-y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~dd-MM-y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cCLP=$|$|Peso chileno|one~peso chileno;other~pesos chilenos
        zChile=hora de Chile|hora estándar de Chile|hora de verano de Chile|CLT|CLT|CLST
        """#
    private static let es_CO = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sep.|oct.|nov.|dic.
        La=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sept.|oct.|nov.|dic.
        En=d|l|m|m|j|v|s
        Ba=afternoon1~de la tarde|morning2~de la mañana|night1~de la noche|noon~m.|morning1~de la madrugada
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d/MM/y|d/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM 'de' y G|GyMMMEd~E, d MMM 'de' y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~d/M/y GGGGG|H~H|Hm~H:mm|Hms~H:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d 'de' MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d 'de' MMM|MMMdd~d 'de' MMM|MMd~d/M|MMdd~d/M|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~EEE, d/M/y|yMM~M/y|yMMM~MMM 'de' y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d 'de' MMM 'de' y|yMd~d/M/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        usyear={0} a.
        unyear={0} a.
        usmonth=one~{0} mes|other~{0} meses
        unmonth=one~{0} mes|other~{0} meses
        unweek=one~{0} sem.|other~{0} sems.
        usday=one~{0} día|other~{0} días
        unday=one~{0} día|other~{0} días
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        cCOP=$|$|peso colombiano|one~peso colombiano;other~pesos colombianos
        zColombia=hora de Colombia|hora estándar de Colombia|hora de verano de Colombia|COT|COT|COST
        """#
    private static let es_CR = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00
        aw=a. m.|p. m.
        aa=a. m.|p. m.
        """#
    private static let es_CU = #"""
        <es_419
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        """#
    private static let es_CW = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;(¤ #,##0.00)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_DM = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_DO = #"""
        <es_419
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00|¤#,##0.00;(¤#,##0.00)
        Qa=Q1|Q2|Q3|Q4
        Bn=afternoon1~tarde|morning1~día|morning2~mañana|night1~noche|noon~mediodía
        aw=a. m.|p. m.
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, d/M|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM 'de' y|yMd~d/M/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        A={1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|Era|Año|Trimestre|Mes|Semana|Día de la semana|Día|hora|Minuto|Segundo|zona horaria
        unmonth={0}m.
        unday={0}d.
        ussecond={0} seg.
        lus={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        lun={0} {1}|{0} {1}|{0} {1}|{0} y {1}
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        aa=a. m.|p. m.
        """#
    private static let es_EC = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00;¤-#,##0.00|¤#,##0.00;¤-#,##0.00
        aw=a. m.|p. m.
        cUSD=$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        aa=a. m.|p. m.
        """#
    private static let es_GD = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_GQ = #"""
        <es
        n=,|.|%|+|-|E|∞|NaN|2|#,##0.###|#,##0 %|¤#,##0.00|¤#,##0.00
        """#
    private static let es_GT = #"""
        <es_419
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d/MM/y|d/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        aa=a. m.|p. m.
        """#
    private static let es_GY = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_HN = #"""
        <es_419
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE dd 'de' MMMM 'de' y|dd 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        aa=a. m.|p. m.
        """#
    private static let es_HT = #"""
        <es_419
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_KN = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_KY = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_LC = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_NI = #"""
        <es_419
        aw=a. m.|p. m.
        aa=a. m.|p. m.
        """#
    private static let es_PA = #"""
        <es_419
        Qw=1er. trimestre|2do. trimestre|3er. trimestre|4.º trimestre
        Ba=afternoon1~de la tarde|morning1~de la madrugada|morning2~de la mañana|night1~de la noche|noon~mediodía
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|MM/dd/y|MM/dd/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E, h:mm a|Ehms~E, h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, MM/dd|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~MM/dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E MM/dd/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~MM/dd/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        aa=a. m.|p. m.
        """#
    private static let es_PE = #"""
        <es_419
        n=.|,|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00
        Mw=enero|febrero|marzo|abril|mayo|junio|julio|agosto|setiembre|octubre|noviembre|diciembre
        Lw=Enero|Febrero|Marzo|Abril|Mayo|Junio|Julio|Agosto|Setiembre|Octubre|Noviembre|Diciembre
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|set.|oct.|nov.|dic.
        La=Ene.|Feb.|Mar.|Abr.|May.|Jun.|Jul.|Ago.|Set.|Oct.|Nov.|Dic.
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cPEN=S/||sol peruano|one~sol peruano;other~soles peruanos
        aa=a. m.|p. m.
        """#
    private static let es_PH = #"""
        <es
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        cPHP=₱|₱|peso filipino|one~peso filipino;other~pesos filipinos
        """#
    private static let es_PR = #"""
        <es_419
        aw=a. m.|p. m.
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|MM/dd/y|MM/dd/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E, HH:mm|EHms~E, HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E, d MMM y G|GyMMMM~MMMM 'de' y G|GyMMMMEd~E, d 'de' MMMM 'de' y G|GyMMMMd~d 'de' MMMM 'de' y G|GyMMMd~d 'de' MMM 'de' y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmsvvvv~HH:mm:ss vvvv|Hmv~HH:mm v|M~L|MEd~E, MM/dd|MMM~LLL|MMMEd~E, d MMM|MMMMEd~E, d 'de' MMMM|MMMMd~d 'de' MMMM|MMMd~d MMM|MMMdd~dd-MMM|MMd~d/M|MMdd~d/M|Md~MM/dd|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmsvvvv~h:mm:ss a (vvvv)|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM/y|yMEd~E MM/dd/y|yMM~M/y|yMMM~MMM y|yMMMEd~E, d MMM y|yMMMM~MMMM 'de' y|yMMMMEd~EEE, d 'de' MMMM 'de' y|yMMMMd~d 'de' MMMM 'de' y|yMMMd~d MMM y|yMd~MM/dd/y|yQQQ~QQQ 'de' y|yQQQQ~QQQQ 'de' y
        cUSD=$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        aa=a. m.|p. m.
        """#
    private static let es_PY = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;¤ -#,##0.00
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sept.|oct.|nov.|dic.
        Es=do|lu|ma|mi|ju|vi|sa
        cs=Do|Lu|Ma|Mi|Ju|Vi|Sa
        aw=a. m.|p. m.
        rssecond=0~ahora|+one~dentro de {0} seg.|+other~dentro de {0} seg.|-one~hace {0} seg.|-other~hace {0} seg.
        rnsecond=0~ahora|+one~dentro de {0} seg.|+other~dentro de {0} seg.|-one~hace {0} seg.|-other~hace {0} seg.
        usyear=one~{0} año|other~{0} años
        usmonth=one~{0} mes|other~{0} meses
        usday=one~{0} día|other~{0} días
        ussecond={0} seg.
        lus={0} y {1}|{0}, {1}|{0}, {1}|{0} y {1}
        aa=a. m.|p. m.
        """#
    private static let es_SV = #"""
        <es_419
        aw=a. m.|p. m.
        rwday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        rsday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        rnday=-1~ayer|-2~antier|0~hoy|1~mañana|2~pasado mañana|+one~dentro de {0} día|+other~dentro de {0} días|-one~hace {0} día|-other~hace {0} días
        cUSD=$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        aa=a. m.|p. m.
        """#
    private static let es_TC = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_TT = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_UY = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00|¤ #,##0.00;(¤ #,##0.00)
        Mw=enero|febrero|marzo|abril|mayo|junio|julio|agosto|setiembre|octubre|noviembre|diciembre
        Lw=Enero|Febrero|Marzo|Abril|Mayo|Junio|Julio|Agosto|Setiembre|Octubre|Noviembre|Diciembre
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|set.|oct.|nov.|dic.
        La=Ene.|Feb.|Mar.|Abr.|May.|Jun.|Jul.|Ago.|Set.|Oct.|Nov.|Dic.
        aw=a. m.|p. m.
        cUSD=US$|$|dólar estadounidense|one~dólar estadounidense;other~dólares estadounidenses
        aa=a. m.|p. m.
        """#
    private static let es_VC = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let es_VE = #"""
        <es_419
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤#,##0.00;¤-#,##0.00|¤#,##0.00;¤-#,##0.00
        Ma=ene.|feb.|mar.|abr.|may.|jun.|jul.|ago.|sept.|oct.|nov.|dic.
        Es=Do|Lu|Ma|Mi|Ju|Vi|Sa
        Qw=1er trimestre|2do trimestre|3er trimestre|4to trimestre
        aw=a. m.|p. m.
        aa=a. m.|p. m.
        """#
    private static let es_VI = #"""
        <es_419
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|d MMM y|d/M/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let fr_BE = #"""
        <fr
        D=H 'h' mm 'min' ss 's' zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|d/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_CH = #"""
        <fr
        n=.|'|%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|¤ #,##0.00;¤ -#,##0.00|¤ #,##0.00;¤ -#,##0.00
        Ba=afternoon1~de l’ap.m.|evening1~du soir|morning1~du mat.|night1~du mat.|noon~midi
        Bn=afternoon1~de l’ap.m.|evening1~du soir|morning1~du mat.|night1~du mat.|noon~midi
        D=HH.mm:ss 'h' zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~E|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~dd/MM/y GGGGG|H~HH 'h'|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM.|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd.MM|Md~dd.MM.|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~E, dd.MM.y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~dd.MM.y|yQQQ~QQQ y|yQQQQ~QQQQ y
        cCHF=CHF|Fr.|franc suisse|one~franc suisse;other~francs suisses
        q=«|»|‹|›
        """#
    private static let fr_CM = #"""
        <fr
        aw=matin|soir
        an=mat.|soir
        """#
    private static let fr_DJ = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_DZ = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_GF = #"""
        <fr
        zBrasilia=heure de Brasilia|heure normale de Brasilia|heure d’été de Brasilia|BRT|BRT|BRST
        """#
    private static let fr_HT = #"""
        <fr
        Bw=afternoon1~de l’après-midi|evening1~du soir|morning1~du matin|night1~de la nuit|noon~midi
        """#
    private static let fr_LU = #"""
        <fr
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        """#
    private static let fr_MA = #"""
        <fr
        n=,|.|%|+|-|E|∞|NaN|1|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        Ma=jan.|fév.|mar.|avr.|mai|jui.|juil.|août|sept.|oct.|nov.|déc.
        aw=a.m.|p.m.
        """#
    private static let fr_ML = #"""
        <fr
        Qw=le 1er trimestre|le 2ème trimestre|le 3ème trimestre|le 4ème trimestre
        qw=1er trimestre|2ème trimestre|3ème trimestre|4ème trimestre
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let fr_MR = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_SY = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_TD = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_TN = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let fr_VU = #"""
        <fr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE d MMMM y|d MMMM y|d MMM y|dd/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1} {0}
        """#
    private static let it_CH = #"""
        <it
        n=.|'|%|+|-|E|∞|NaN|2|#,##0.###|#,##0%|¤ #,##0.00;¤-#,##0.00|¤ #,##0.00;¤-#,##0.00
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE, d MMMM y|d MMMM y|d MMM y|dd.MM.yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        """#
    private static let ko_CN = #"""
        <ko
        D=zzzz HH:mm:ss|z HH:mm:ss|HH:mm:ss|HH:mm|y년 MMMM d일 EEEE|y년 MMMM d일|y. M. d.|y. M. d.|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#
    private static let ko_KP = #"""
        <ko
        zKorea=조선 시간|조선 표준시|조선 하계 표준시|||
        """#
    private static let nl_BE = #"""
        <nl
        D=HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm|EEEE d MMMM y|d MMMM y|d MMM y|d/MM/y|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~E h:mm B|EBhms~E h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~E d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~d/M/y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E d/M|MMM~LLL|MMMEd~E d MMM|MMMMd~d MMMM|MMMd~d MMM|Md~d/M|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~M/y|yMEd~E d/M/y|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~d/M/y|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let nl_BQ = #"""
        <nl
        cUSD=$|$|Amerikaanse dollar|
        """#
    private static let pt_AO = #"""
        <pt_PT
        n=,| |%|+|-|E|∞|NaN|1|#,##0.###|#,##0%|#,##0.00 ¤|#,##0.00 ¤;(#,##0.00 ¤)
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_CV = #"""
        <pt_PT
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_GW = #"""
        <pt_PT
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_MO = #"""
        <pt_PT
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|EEEE, d 'de' MMMM 'de' y|d 'de' MMMM 'de' y|dd/MM/y|dd/MM/yy|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}|{1}, {0}
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_MZ = #"""
        <pt_PT
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_ST = #"""
        <pt_PT
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let pt_TL = #"""
        <pt_PT
        zEurope_Western=Hora da Europa Ocidental|Hora padrão da Europa Ocidental|Hora de verão da Europa Ocidental|||
        zEurope_Central=Hora da Europa Central|Hora padrão da Europa Central|Hora de verão da Europa Central|||
        zEurope_Eastern=Hora da Europa Oriental|Hora padrão da Europa Oriental|Hora de verão da Europa Oriental|||
        """#
    private static let ro_MD = #"""
        <ro
        Ea=Dum|Lun|Mar|Mie|Joi|Vin|Sâm
        En=D|L|Ma|Mi|J|V|S
        Es=Du|Lu|Ma|Mi|Jo|Vi|Sâ
        Qw=trimestrul 1|trimestrul 2|trimestrul 3|trimestrul 4
        qw=Trimestrul 1|Trimestrul 2|Trimestrul 3|Trimestrul 4
        Qa=trim. 1|trim. 2|trim. 3|trim. 4
        qa=Trim. 1|Trim. 2|Trim. 3|Trim. 4
        Bw=afternoon1~după-amiaza|evening1~seara|morning1~dimineața|night1~noaptea|noon~amiază
        Bn=afternoon1~după-amiază|evening1~seară|morning1~dimineață|night1~noapte|noon~amiază
        unyear=few~{0} ani|one~{0} an|other~{0} ani
        unmonth=few~{0} luni|one~{0} lună|other~{0} luni
        unday=few~{0} zile|one~{0} zi|other~{0} zile
        unminute={0} min.
        """#
    private static let ru_UA = #"""
        <ru
        n=,| |%|+|-|E|∞|не число|2|#,##0.###|#,##0 %|#,##0.00 ¤|#,##0.00 ¤
        S=Bh~h B|Bhm~h:mm B|Bhms~h:mm:ss B|E~ccc|EBhm~ccc, h:mm B|EBhms~ccc, h:mm:ss B|EHm~E HH:mm|EHms~E HH:mm:ss|Ed~ccc, d|Ehm~E h:mm a|Ehms~E h:mm:ss a|Gy~y 'г'. G|GyMMM~LLL y 'г'. G|GyMMMEd~E, d MMM y 'г'. G|GyMMMd~d MMM y 'г'. G|GyMd~dd.MM.y GGGGG|H~HH|Hm~HH:mm|Hms~HH:mm:ss|Hmsv~HH:mm:ss v|Hmv~HH:mm v|M~L|MEd~E, dd.MM|MMM~LLL|MMMEd~ccc, d MMM|MMMMd~d MMMM|MMMd~d MMM|MMdd~dd.MM|Md~dd.MM|d~d|h~h a|hm~h:mm a|hms~h:mm:ss a|hmsv~h:mm:ss a v|hmv~h:mm a v|ms~mm:ss|y~y|yM~MM.y|yMEd~ccc, d.MM.y|yMM~MM.y|yMMM~LLL y 'г'.|yMMMEd~E, d MMM y 'г'.|yMMMM~LLLL y 'г'.|yMMMd~d MMM y 'г'.|yMd~dd.MM.y|yQQQ~QQQ y 'г'.|yQQQQ~QQQQ y 'г'.
        """#
    private static let sv_FI = #"""
        <sv
        Qa=Q1|Q2|Q3|Q4
        S=Bh~h B|Bhm~h.mm B|Bhms~h.mm.ss B|E~ccc|EBhm~E h.mm B|EBhms~E h.mm.ss B|EHm~E HH.mm|EHms~E HH.mm.ss|Ed~E d|Ehm~E h.mm a|Ehms~E h.mm.ss a|Gy~y G|GyMMM~MMM y G|GyMMMEd~E d MMM y G|GyMMMd~d MMM y G|GyMd~y-MM-dd GGGGG|H~HH|Hm~HH.mm|Hms~HH.mm.ss|Hmsv~HH.mm.ss v|Hmv~HH.mm v|M~L|MEd~E d.M|MMM~MMM|MMMEd~E d MMM|MMMMEd~E d MMMM|MMMMd~d MMMM|MMMd~d MMM|MMd~d.M|MMdd~dd.MM|Md~d.M|d~d|h~h a|hm~h.mm a|hms~h.mm.ss a|hmsv~h.mm.ss a v|hmv~h.mm a v|ms~mm.ss|y~y|yM~y-MM|yMEd~E, y-MM-dd|yMM~y-MM|yMMM~MMM y|yMMMEd~E d MMM y|yMMMM~MMMM y|yMMMd~d MMM y|yMd~y-MM-dd|yQQQ~QQQ y|yQQQQ~QQQQ y
        """#
    private static let tr_CY = #"""
        <tr
        D=h:mm:ss a zzzz|h:mm:ss a z|h:mm:ss a|h:mm a|d MMMM y EEEE|d MMMM y|d MMM y|d.MM.y|{1} {0}|{1} {0}|{1} {0}|{1} {0}|{1} {0}
        """#

    /// By region: the first day of the week, how many days its first one has, and when the weekend starts and ends. The world's goes first.
    static let weeks = "001~2,1,7,1|AD~2,4,7,1|AF~7,1,5,6|AG~1,1,7,1|AN~2,4,7,1|AS~1,1,7,1|AT~2,4,7,1|AX~2,4,7,1|BD~1,1,6,7|BE~2,4,7,1|BG~2,4,7,1|BH~7,1,6,7|BR~1,1,7,1|BS~1,1,7,1|BT~1,1,7,1|BW~1,1,7,1|BZ~1,1,7,1|CA~1,1,7,1|CH~2,4,7,1|CN~1,5,7,1|CO~1,1,7,1|CZ~2,4,7,1|DE~2,4,7,1|DJ~7,1,7,1|DK~2,4,7,1|DM~1,1,7,1|DO~1,1,7,1|EE~2,4,7,1|EG~7,1,6,7|ES~2,4,7,1|ET~1,1,7,1|FI~2,4,7,1|FJ~2,4,7,1|FO~2,4,7,1|FR~2,4,7,1|GB~2,4,7,1|GF~2,4,7,1|GG~2,4,7,1|GI~2,4,7,1|GP~2,4,7,1|GR~2,4,7,1|GT~1,1,7,1|GU~1,1,7,1|HK~1,1,7,1|HN~1,1,7,1|HU~2,4,7,1|ID~1,1,7,1|IE~2,4,7,1|IL~1,1,6,7|IM~2,4,7,1|IN~1,1,1,1|IQ~7,1,6,7|IR~7,1,6,6|IS~2,4,7,1|IT~2,4,7,1|JE~2,4,7,1|JM~1,1,7,1|JO~1,1,6,7|JP~1,1,7,1|KE~1,1,7,1|KH~1,1,7,1|KR~1,1,7,1|KW~7,1,6,7|LA~1,1,7,1|LI~2,4,7,1|LT~2,4,7,1|LU~2,4,7,1|LY~7,1,6,7|MC~2,4,7,1|MH~1,1,7,1|MM~1,1,7,1|MO~1,1,7,1|MQ~2,4,7,1|MT~1,1,7,1|MV~6,1,7,1|MX~1,1,7,1|MZ~1,1,7,1|NI~1,1,7,1|NL~2,4,7,1|NO~2,4,7,1|NP~1,1,7,1|OM~7,1,6,7|PA~1,1,7,1|PE~1,1,7,1|PH~1,1,7,1|PK~1,1,7,1|PL~2,4,7,1|PR~1,1,7,1|PT~1,4,7,1|PY~1,1,7,1|QA~7,1,6,7|RE~2,4,7,1|RU~2,4,7,1|SA~1,1,6,7|SD~7,1,6,7|SE~2,4,7,1|SG~1,1,7,1|SI~2,4,7,1|SJ~2,4,7,1|SK~2,4,7,1|SM~2,4,7,1|SV~1,1,7,1|SY~7,1,6,7|TH~1,1,7,1|TT~1,1,7,1|TW~1,1,7,1|UG~2,1,1,1|UM~1,1,7,1|US~1,1,7,1|VA~2,4,7,1|VE~1,1,7,1|VI~1,1,7,1|WS~1,1,7,1|YE~1,1,6,7|ZA~1,1,7,1|ZW~1,1,7,1"
    /// The regions where a day has twice twelve hours.
    static let twelve = "|419|AE|AG|AL|AR|AS|AU|BB|BD|BH|BM|BN|BO|BS|BT|CA|CL|CO|CR|CU|CY|DJ|DM|DO|DZ|EC|EG|EH|ER|ET|FJ|FM|GD|GH|GM|GR|GT|GU|GY|HK|HN|IN|IQ|JM|JO|KH|KI|KN|KP|KR|KW|KY|LB|LC|LR|LS|LY|MH|MO|MP|MR|MW|MX|MY|NA|NI|NZ|OM|PA|PE|PG|PH|PK|PR|PS|PW|PY|QA|SA|SB|SD|SG|SL|SO|SS|SV|SY|SZ|TC|TD|TN|TO|TT|TW|UM|US|UY|VC|VE|VG|VI|VU|WS|YE|ZM|ar_001|en_001|en_HK|en_MY|gu_IN|hi_IN|kn_IN|ml_IN|mr_IN|pa_IN|ta_IN|te_IN|"
    /// The languages that do otherwise there.
    static let cycles = "|af_ZA~24|ar_001~12|ca_ES~24|en_001~12|en_HK~12|en_IL~24|en_MY~12|es_BR~24|es_ES~24|es_GQ~24|fr_CA~24|gl_ES~24|gu_IN~12|hi_IN~12|it_CH~24|it_IT~24|kn_IN~12|ml_IN~12|mr_IN~12|pa_IN~12|ta_IN~12|te_IN~12|zu_ZA~24|"
    /// Those that there are. One that has no table is not ready, and one that isn't here has no words of its own.
    static let languages = "|af|agq|ain|ak|am|apw|ar|arn|as|asa|ast|az|ba|bas|be|bem|ber|bez|bg|bgc|bho|blo|bm|bn|bo|br|brx|bs|byn|ca|ccp|ce|ceb|cgg|cho|chr|cic|ckb|co|cs|csw|cv|cy|da|dav|de|dje|doi|dsb|dua|dv|dyo|dz|ebu|ee|el|en|eo|es|et|eu|ewo|fa|ff|fi|fil|fo|fr|fur|fy|ga|gaa|gd|gez|gl|gn|gsw|gu|guz|gv|ha|haw|he|hi|hmn|hr|hsb|hu|hy|ia|id|ie|ig|ii|inh|io|is|it|iu|ja|jbo|jgo|jmc|jv|ka|kab|kaj|kam|kcg|kde|kea|kgp|khq|ki|kk|kkj|kl|kln|km|kn|ko|kok|kpe|ks|ksb|ksf|ksh|ku|kw|kxv|ky|lag|lb|lg|lij|lkt|lmo|ln|lo|lrc|lt|lu|luo|lut|luy|lv|mai|mas|mer|mfe|mg|mgh|mgo|mi|mic|mid|mk|ml|mn|mni|moh|mr|ms|mt|mua|mus|my|myv|mzn|naq|nb|nd|nds|ne|nl|nmg|nn|nnh|nnp|no|nqo|nr|nso|nus|nv|ny|nyn|oc|om|or|os|osa|pa|pcm|pl|pqm|prg|ps|pt|qu|raj|rej|rhg|rm|rn|ro|rof|ru|rw|rwk|sa|sah|saq|sat|sbp|sc|scn|sd|se|seh|ses|sg|shi|si|sjd|sje|sju|sk|sl|sm|smn|sn|so|sq|sr|ss|st|su|sv|sw|syr|szl|ta|te|teo|tg|th|ti|tig|tk|tn|to|tok|tr|trv|ts|tt|twq|tzm|ug|uk|ur|uz|vai|ve|vec|vi|vmw|vun|wa|wae|wal|wo|xh|xnr|xog|yav|yi|yo|yrl|yue|za|zgh|zh|zu|"
    /// What a language is most often written in, and where.
    static let likely = "aa~aa_Latn_ET|af~af_Latn_ZA|am~am_Ethi_ET|ar~ar_Arab_EG|as~as_Beng_IN|az~az_Latn_AZ|az_Arab~az_Arab_IR|az_IQ~az_Arab_IQ|az_IR~az_Arab_IR|az_RU~az_Cyrl_RU|be~be_Cyrl_BY|bg~bg_Cyrl_BG|bn~bn_Beng_BD|bo~bo_Tibt_CN|bs~bs_Latn_BA|ca~ca_Latn_ES|cs~cs_Latn_CZ|cy~cy_Latn_GB|da~da_Latn_DK|de~de_Latn_DE|el~el_Grek_GR|en~en_Latn_US|en_Shaw~en_Shaw_GB|eo~eo_Latn_001|es~es_Latn_ES|et~et_Latn_EE|eu~eu_Latn_ES|fa~fa_Arab_IR|fi~fi_Latn_FI|fil~fil_Latn_PH|fr~fr_Latn_FR|ga~ga_Latn_IE|gl~gl_Latn_ES|gu~gu_Gujr_IN|he~he_Hebr_IL|hi~hi_Deva_IN|hr~hr_Latn_HR|hu~hu_Latn_HU|hy~hy_Armn_AM|id~id_Latn_ID|is~is_Latn_IS|it~it_Latn_IT|ja~ja_Jpan_JP|jv~jv_Latn_ID|ka~ka_Geor_GE|kk~kk_Cyrl_KZ|kk_AF~kk_Arab_AF|kk_Arab~kk_Arab_CN|kk_CN~kk_Arab_CN|kk_IR~kk_Arab_IR|kk_MN~kk_Arab_MN|km~km_Khmr_KH|kn~kn_Knda_IN|ko~ko_Kore_KR|ku~ku_Latn_TR|ku_Arab~ku_Arab_IQ|ku_LB~ku_Arab_LB|ku_Yezi~ku_Yezi_GE|ky~ky_Cyrl_KG|ky_Arab~ky_Arab_CN|ky_CN~ky_Arab_CN|ky_Latn~ky_Latn_TR|ky_TR~ky_Latn_TR|la~la_Latn_VA|lb~lb_Latn_LU|lo~lo_Laoo_LA|lt~lt_Latn_LT|lv~lv_Latn_LV|mg~mg_Latn_MG|mi~mi_Latn_NZ|mk~mk_Cyrl_MK|ml~ml_Mlym_IN|mn~mn_Cyrl_MN|mn_CN~mn_Mong_CN|mn_Mong~mn_Mong_CN|mr~mr_Deva_IN|ms~ms_Latn_MY|ms_CC~ms_Arab_CC|ms_ID~ms_Latn_ID|mt~mt_Latn_MT|my~my_Mymr_MM|nb~nb_Latn_NO|ne~ne_Deva_NP|nl~nl_Latn_NL|nn~nn_Latn_NO|no~no_Latn_NO|or~or_Orya_IN|pa~pa_Guru_IN|pa_Arab~pa_Arab_PK|pa_Aran~pa_Aran_PK|pa_PK~pa_Aran_PK|pl~pl_Latn_PL|ps~ps_Arab_AF|pt~pt_Latn_BR|qu~qu_Latn_PE|ro~ro_Latn_RO|ru~ru_Cyrl_RU|rw~rw_Latn_RW|sa~sa_Deva_IN|sd~sd_Arab_PK|sd_Deva~sd_Deva_IN|sd_IN~sd_Deva_IN|sd_Khoj~sd_Khoj_IN|sd_Sind~sd_Sind_IN|si~si_Sinh_LK|sk~sk_Latn_SK|sl~sl_Latn_SI|so~so_Latn_SO|sq~sq_Latn_AL|sr~sr_Cyrl_RS|sr_ME~sr_Latn_ME|sr_RO~sr_Latn_RO|sr_RU~sr_Latn_RU|sr_TR~sr_Latn_TR|su~su_Latn_ID|sv~sv_Latn_SE|sw~sw_Latn_TZ|ta~ta_Taml_IN|te~te_Telu_IN|tg~tg_Cyrl_TJ|tg_Arab~tg_Arab_PK|tg_PK~tg_Arab_PK|th~th_Thai_TH|tk~tk_Latn_TM|tl~tl_Latn_PH|tr~tr_Latn_TR|tt~tt_Cyrl_RU|ug~ug_Arab_CN|ug_Cyrl~ug_Cyrl_KZ|ug_KZ~ug_Cyrl_KZ|ug_MN~ug_Cyrl_MN|uk~uk_Cyrl_UA|ur~ur_Aran_PK|ur_Arab~ur_Arab_PK|ur_Aran~ur_Aran_PK|ur_IN~ur_Aran_IN|ur_PK~ur_Aran_PK|uz~uz_Latn_UZ|uz_AF~uz_Arab_AF|uz_Arab~uz_Arab_AF|uz_CN~uz_Cyrl_CN|vi~vi_Latn_VN|wo~wo_Latn_SN|xh~xh_Latn_ZA|yi~yi_Hebr_UA|yo~yo_Latn_NG|yue~yue_Hant_HK|yue_CN~yue_Hans_CN|zh~zh_Hans_CN|zh_AU~zh_Hant_AU|zh_BN~zh_Hant_BN|zh_Bopo~zh_Bopo_TW|zh_GB~zh_Hant_GB|zh_GF~zh_Hant_GF|zh_HK~zh_Hant_HK|zh_Hanb~zh_Hanb_TW|zh_Hant~zh_Hant_TW|zh_ID~zh_Hant_ID|zh_MO~zh_Hant_MO|zh_MY~zh_Hans_MY|zh_PA~zh_Hant_PA|zh_PF~zh_Hant_PF|zh_PH~zh_Hant_PH|zh_SR~zh_Hant_SR|zh_TH~zh_Hant_TH|zh_TW~zh_Hant_TW|zh_US~zh_Hans_US|zh_VN~zh_Hant_VN|zu~zu_Latn_ZA"
    /// The zones that go by each name.
    static let metas = """
        GMT=Africa/Abidjan|Africa/Accra|Africa/Bamako|Africa/Banjul|Africa/Bissau|Africa/Conakry|Africa/Dakar|Africa/Freetown|Africa/Lome|Africa/Monrovia|Africa/Nouakchott|Africa/Ouagadougou|Africa/Sao_Tome|America/Danmarkshavn|Antarctica/Troll|Atlantic/Reykjavik|Atlantic/St_Helena|Etc/GMT|Europe/Dublin|Europe/Guernsey|Europe/Isle_of_Man|Europe/Jersey|Europe/London
        Africa_Eastern=Africa/Addis_Ababa|Africa/Asmera|Africa/Dar_es_Salaam|Africa/Djibouti|Africa/Kampala|Africa/Mogadishu|Africa/Nairobi|Indian/Antananarivo|Indian/Comoro|Indian/Mayotte
        Europe_Central=Africa/Algiers|Africa/Ceuta|Africa/Tunis|Arctic/Longyearbyen|Europe/Amsterdam|Europe/Andorra|Europe/Belgrade|Europe/Berlin|Europe/Bratislava|Europe/Brussels|Europe/Budapest|Europe/Busingen|Europe/Copenhagen|Europe/Gibraltar|Europe/Ljubljana|Europe/Luxembourg|Europe/Madrid|Europe/Malta|Europe/Monaco|Europe/Oslo|Europe/Paris|Europe/Podgorica|Europe/Prague|Europe/Rome|Europe/San_Marino|Europe/Sarajevo|Europe/Skopje|Europe/Stockholm|Europe/Tirane|Europe/Vaduz|Europe/Vatican|Europe/Vienna|Europe/Warsaw|Europe/Zagreb|Europe/Zurich
        Africa_Western=Africa/Bangui|Africa/Brazzaville|Africa/Douala|Africa/Kinshasa|Africa/Lagos|Africa/Libreville|Africa/Luanda|Africa/Malabo|Africa/Ndjamena|Africa/Niamey|Africa/Porto-Novo
        Europe_Eastern=Africa/Cairo|Africa/Tripoli|Asia/Beirut|Asia/Gaza|Asia/Hebron|Asia/Nicosia|Europe/Athens|Europe/Bucharest|Europe/Chisinau|Europe/Helsinki|Europe/Kaliningrad|Europe/Kiev|Europe/Mariehamn|Europe/Riga|Europe/Sofia|Europe/Tallinn|Europe/Vilnius
        Africa_Southern=Africa/Johannesburg|Africa/Maseru|Africa/Mbabane
        Hawaii_Aleutian=America/Adak|Pacific/Honolulu
        Alaska=America/Anchorage|America/Juneau|America/Metlakatla|America/Nome|America/Sitka|America/Yakutat
        Atlantic=America/Anguilla|America/Antigua|America/Aruba|America/Barbados|America/Blanc-Sablon|America/Curacao|America/Dominica|America/Glace_Bay|America/Goose_Bay|America/Grenada|America/Guadeloupe|America/Halifax|America/Kralendijk|America/Lower_Princes|America/Marigot|America/Martinique|America/Moncton|America/Montserrat|America/Port_of_Spain|America/Puerto_Rico|America/Santo_Domingo|America/St_Barthelemy|America/St_Kitts|America/St_Lucia|America/St_Thomas|America/St_Vincent|America/Thule|America/Tortola|Atlantic/Bermuda
        Brasilia=America/Araguaina|America/Bahia|America/Belem|America/Fortaleza|America/Maceio|America/Recife|America/Santarem|America/Sao_Paulo
        Argentina=America/Argentina/La_Rioja|America/Argentina/Rio_Gallegos|America/Argentina/Salta|America/Argentina/San_Juan|America/Argentina/San_Luis|America/Argentina/Tucuman|America/Argentina/Ushuaia|America/Buenos_Aires|America/Catamarca|America/Cordoba|America/Jujuy|America/Mendoza
        America_Central=America/Bahia_Banderas|America/Belize|America/Chicago|America/Chihuahua|America/Costa_Rica|America/El_Salvador|America/Guatemala|America/Indiana/Knox|America/Indiana/Tell_City|America/Managua|America/Matamoros|America/Menominee|America/Merida|America/Mexico_City|America/Monterrey|America/North_Dakota/Beulah|America/North_Dakota/Center|America/North_Dakota/New_Salem|America/Ojinaga|America/Rankin_Inlet|America/Regina|America/Resolute|America/Swift_Current|America/Tegucigalpa|America/Winnipeg
        Colombia=America/Bogota
        America_Mountain=America/Boise|America/Cambridge_Bay|America/Ciudad_Juarez|America/Creston|America/Dawson_Creek|America/Denver|America/Edmonton|America/Fort_Nelson|America/Inuvik|America/Phoenix
        America_Eastern=America/Cancun|America/Cayman|America/Coral_Harbour|America/Detroit|America/Grand_Turk|America/Indiana/Marengo|America/Indiana/Petersburg|America/Indiana/Vevay|America/Indiana/Vincennes|America/Indiana/Winamac|America/Indianapolis|America/Iqaluit|America/Jamaica|America/Kentucky/Monticello|America/Louisville|America/Nassau|America/New_York|America/Panama|America/Port-au-Prince|America/Toronto
        America_Pacific=America/Los_Angeles|America/Tijuana|America/Vancouver
        Chile=America/Santiago
        Australia_Western=Antarctica/Casey|Australia/Perth
        Australia_Eastern=Antarctica/Macquarie|Australia/Brisbane|Australia/Hobart|Australia/Lindeman|Australia/Melbourne|Australia/Sydney
        New_Zealand=Antarctica/McMurdo|Pacific/Auckland
        Indochina=Asia/Bangkok|Asia/Phnom_Penh|Asia/Saigon|Asia/Vientiane
        India=Asia/Calcutta|Asia/Colombo
        Gulf=Asia/Dubai|Asia/Muscat
        Hong_Kong=Asia/Hong_Kong
        Israel=Asia/Jerusalem
        Pakistan=Asia/Karachi
        China=Asia/Macau|Asia/Shanghai
        Korea=Asia/Pyongyang|Asia/Seoul
        Singapore=Asia/Singapore
        Japan=Asia/Tokyo
        Europe_Western=Atlantic/Canary|Atlantic/Faeroe|Atlantic/Madeira|Europe/Lisbon
        Australia_Central=Australia/Adelaide|Australia/Broken_Hill|Australia/Darwin
        Lord_Howe=Australia/Lord_Howe
        Turkey=Europe/Istanbul
        Moscow=Europe/Minsk|Europe/Moscow|Europe/Simferopol
        """
    static let formers = "|Africa/Algiers~Europe_Western<4103940,Europe_Central<5162340,Europe_Western<5958720|Africa/Bissau~<2629500|Africa/Casablanca~Europe_Western<7470720,Europe_Central<8415300,Europe_Western<25678200|Africa/Ceuta~Europe_Western<7470720|Africa/El_Aaiun~<3304860,Europe_Western<25678200|Africa/Juba~<15798840,Africa_Eastern<26868780|Africa/Khartoum~<15798840,Africa_Eastern<25158060|Africa/Monrovia~<1225485|Africa/Sao_Tome~GMT<25246140,Africa_Western<25771740|Africa/Tripoli~Europe_Eastern<6311400,Europe_Central<10696260,Europe_Eastern<14067240,Europe_Central<14598600,Europe_Eastern<22541760,Europe_Central<23044320|Africa/Windhoek~Africa_Southern<10632840,<12736680,Africa_Western<25146600|America/Adak~<7272720|America/Anchorage~<7272660|America/Argentina/La_Rioja~Argentina<11129880,<11226480,Argentina<18100980,<18128400|America/Argentina/Rio_Gallegos~Argentina<18100980,<18128400|America/Argentina/Salta~Argentina<11132760|America/Argentina/San_Juan~Argentina<11129880,<11226480,Argentina<18099540,<18178800|America/Argentina/San_Luis~Argentina<10623000,<11262480,Argentina<15648660,<15867540,Argentina<18099540,<18178800,Argentina<20014680,<20920560|America/Argentina/Tucuman~Argentina<11132760,Argentina<18100980,<18118320|America/Argentina/Ushuaia~Argentina<18098100|America/Bahia_Banderas~America_Mountain<21172860|America/Cambridge_Bay~America_Mountain<15689280,America_Central<16213380,America_Eastern<16223340,America_Central<16435260|America/Cancun~America_Central<6303360,America_Eastern<6841740,America_Central<14630820,America_Eastern<15033960,America_Central<23712960|America/Catamarca~Argentina<11132760,Argentina<18100980,<18128400|America/Chihuahua~America_Central<14862780,<27785280|America/Ciudad_Juarez~America_Central<14862780,<27785280,America_Central<27829800|America/Cordoba~Argentina<11132760|America/Danmarkshavn~<13674420|America/Dawson~America_Pacific<26736900|America/Dawson_Creek~America_Pacific<1400220|America/Eirunepe~<20238060,<23067600|America/Fort_Nelson~America_Pacific<23763480|America/Godthab~<28523580|America/Goose_Bay~Atlantic<9600721,<9903001|America/Grand_Turk~America_Eastern<23763300,Atlantic<25345860|America/Indiana/Knox~America_Central<11475780,America_Eastern<19066020|America/Indiana/Marengo~America_Eastern<2111460,America_Central<2534820|America/Indiana/Petersburg~America_Central<4117380,America_Eastern<19066020,America_Central<19902660|America/Indiana/Tell_City~America_Eastern<19066020|America/Indiana/Vincennes~America_Eastern<19066020,America_Central<19902660|America/Indiana/Winamac~America_Eastern<19066020,America_Central<19560000|America/Inuvik~America_Pacific<4903800|America/Iqaluit~America_Eastern<15689160,America_Central<16213380|America/Jujuy~Argentina<10608600|America/Juneau~America_Pacific<5427960,America_Pacific<7272540|America/Kentucky/Monticello~America_Central<16213380|America/Louisville~America_Eastern<2111460,America_Central<2534820|America/Managua~America_Central<1751400,America_Eastern<2695980,America_Central<11571000,America_Eastern<11955180,America_Central<12097800,America_Eastern<14201580|America/Mendoza~Argentina<10608600,Argentina<18088020|America/Menominee~America_Eastern<1748580|America/Merida~America_Central<6303360,America_Eastern<6751140|America/Metlakatla~America_Pacific<24106200,Alaska<25688760,America_Pacific<25799640|America/Miquelon~Atlantic<5433360|America/Nome~<7272720|America/North_Dakota/Beulah~America_Mountain<21485280|America/North_Dakota/Center~America_Mountain<12000000|America/North_Dakota/New_Salem~America_Mountain<17785920|America/Ojinaga~America_Central<14862780,America_Mountain<27785280|America/Paramaribo~<3094770|America/Rankin_Inlet~America_Central<16213380,America_Eastern<16435200|America/Resolute~America_Central<16213380,America_Eastern<16435200,America_Central<19368420,America_Eastern<19560000|America/Rio_Branco~<20238060,<23067600|America/Santarem~<20238000|America/Santo_Domingo~<2534700,Atlantic<16213320,America_Eastern<16263720|America/Scoresbysund~<5911320,<28530780|America/Sitka~America_Pacific<7272540|America/Swift_Current~America_Mountain<1224540|America/Whitehorse~America_Pacific<26736900|Antarctica/Casey~Australia_Western<20930040,<21128580,Australia_Western<21995640,<22164060,Australia_Western<24617760,<25345020,Australia_Western<25647600,<25879200,Australia_Western<26168820,<26393280,Australia_Western<26695681,<26927340,Australia_Western<27219841,<27451500,Australia_Western<27744001,<27971520|Antarctica/Palmer~Argentina<6484500,Chile<24680100|Asia/Almaty~<18319440,<28487160|Asia/Anadyr~<21161640,<23570760|Asia/Aqtau~<11547060,<18319560,<28487160|Asia/Aqtobe~<11547060,<18319500,<28487160|Asia/Ashgabat~<11475120|Asia/Atyrau~<28487160|Asia/Bahrain~Gulf<1269840|Asia/Baku~<11391600|Asia/Bishkek~<11393040|Asia/Chita~<23570880,<24316920|Asia/Colombo~India<13882710,<19083990|Asia/Dhaka~<646200|Asia/Dili~<3331620,<16152000|Asia/Dushanbe~<11406060|Asia/Gaza~Israel<13674120|Asia/Hebron~Israel<13674120|Asia/Karachi~<646260|Asia/Khandyga~<17881380,<21930540|Asia/Kuala_Lumpur~<6311040|Asia/Kuching~<6311040|Asia/Macau~<15760320|Asia/Novokuznetsk~<21161940,<23571060|Asia/Oral~<11547120,<18319560,<28487160|Asia/Pontianak~<9466080|Asia/Pyongyang~Korea<23992740,<25424100|Asia/Qatar~Gulf<1269840|Asia/Qostanay~<28487160|Asia/Qyzylorda~<11547060,<18319500,<25755480,<28487160|Asia/Samarkand~<6178680,<6440760,<11394360|Asia/Tashkent~<11394360|Asia/Tbilisi~<11185680|Asia/Thimphu~India<9333750|Asia/Ust-Nera~<5914980,<21930480|Asia/Yekaterinburg~<11596200|Asia/Yerevan~<11426160|Atlantic/Azores~<12090360,Europe_Western<12337980|Australia/Lord_Howe~Australia_Eastern<5870280|Europe/Chisinau~Moscow<10699020|Europe/Dublin~<962040|Europe/Guernsey~<962040|Europe/Isle_of_Man~<962040|Europe/Istanbul~Europe_Eastern<4465260,Turkey<8046540,Europe_Eastern<24553260|Europe/Jersey~<962040|Europe/Kaliningrad~Moscow<10114500,Europe_Eastern<21686400,<23571300|Europe/Kiev~Moscow<10779720|Europe/Lisbon~Europe_Central<3542400,Europe_Western<11959260,Europe_Central<13803900|Europe/London~<962040|Europe/Minsk~Moscow<11172900,Europe_Eastern<21686400,<23572680|Europe/Moscow~Moscow<11172900,Europe_Eastern<11596320|Europe/Riga~Moscow<10114500|Europe/Samara~<10114440,Moscow<11172900,Europe_Eastern<11435040|Europe/Simferopol~Moscow<10779780,Europe_Eastern<12795660,Moscow<14328060,Europe_Eastern<23268960|Europe/Tallinn~Moscow<10114500|Europe/Vilnius~Moscow<10114500,Europe_Eastern<14852220,Europe_Central<15688860|Pacific/Galapagos~<8415660|Pacific/Guam~<16291560|Pacific/Honolulu~<7272660|Pacific/Kwajalein~<12432240|Pacific/Midway~<7272720|Pacific/Pago_Pago~<7272720|Pacific/Saipan~<16291560|"
    static let parts = """
        af:afternoon1,12,18 evening1,18,24 morning1,5,12 night1,0,5
        am:noon,12 afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        ar:afternoon1,12,13 afternoon2,13,18 evening1,18,24 morning1,3,6 morning2,6,12 night1,0,1 night2,1,3
        az:noon,12 afternoon1,12,17 evening1,17,19 morning1,4,6 morning2,6,12 night1,19,24 night2,0,4
        bg:afternoon1,14,18 evening1,18,22 morning1,4,11 morning2,11,14 night1,22,4
        bn:afternoon1,12,16 afternoon2,16,18 evening1,18,20 morning1,4,6 morning2,6,12 night1,20,4
        bs:noon,12 afternoon1,12,18 evening1,18,21 morning1,4,12 night1,21,4
        ca:afternoon1,12,13 afternoon2,13,19 evening1,19,21 morning1,0,6 morning2,6,12 night1,21,24
        cs:noon,12 afternoon1,12,18 evening1,18,22 morning1,4,9 morning2,9,12 night1,22,4
        cy:noon,12 afternoon1,12,18 evening1,18,24 morning1,0,12
        da:afternoon1,12,18 evening1,18,24 morning1,5,10 morning2,10,12 night1,0,5
        de:afternoon1,12,13 afternoon2,13,18 evening1,18,24 morning1,5,10 morning2,10,12 night1,0,5
        el:afternoon1,12,17 evening1,17,20 morning1,4,12 night1,20,4
        en:noon,12 afternoon1,12,18 evening1,18,21 morning1,0,12 night1,21,24
        es:noon,12 afternoon1,12,20 morning1,0,6 morning2,6,12 night1,20,24
        et:noon,12 afternoon1,12,18 evening1,18,23 morning1,5,12 night1,23,5
        eu:afternoon1,12,14 afternoon2,14,19 evening1,19,21 morning1,0,6 morning2,6,12 night1,21,24
        fa:afternoon1,12,13 afternoon2,13,19 morning1,1,4 morning2,4,12 night1,19,24 night2,0,1
        fi:noon,12 afternoon1,12,18 evening1,18,23 morning1,5,10 morning2,10,12 night1,23,5
        fil:noon,12 afternoon1,12,16 evening1,16,18 morning1,0,6 morning2,6,12 night1,18,24
        fr:noon,12 afternoon1,12,18 evening1,18,24 morning1,4,12 night1,0,4
        gl:afternoon1,12,13 evening1,13,21 morning1,0,6 morning2,6,12 night1,21,24
        gu:afternoon1,12,16 evening1,16,20 morning1,4,12 night1,20,4
        he:afternoon1,12,16 afternoon2,16,18 evening1,18,22 morning1,6,12 night1,22,3 night2,3,6
        hi:afternoon1,12,16 evening1,16,20 morning1,4,12 night1,20,4
        hr:noon,12 afternoon1,12,18 evening1,18,21 morning1,4,12 night1,21,4
        hu:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,9 morning2,9,12 night1,21,4 night2,4,6
        hy:noon,12 afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        id:noon,12 afternoon1,10,15 evening1,15,18 morning1,0,10 night1,18,24
        is:noon,12 afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        it:noon,12 afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        ja:noon,12 afternoon1,12,16 evening1,16,19 morning1,4,12 night1,19,23 night2,23,4
        ka:noon,12 afternoon1,12,18 evening1,18,21 morning1,5,12 night1,21,5
        kk:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        km:noon,12 afternoon1,12,18 evening1,18,21 morning1,0,12 night1,21,24
        kn:afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        ko:noon,12 afternoon1,12,18 evening1,18,21 morning1,3,6 morning2,6,12 night1,21,3
        ky:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        lo:noon,12 afternoon1,12,16 evening1,16,20 morning1,5,12 night1,20,5
        lt:noon,12 afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        lv:noon,12 afternoon1,12,18 evening1,18,23 morning1,6,12 night1,23,6
        mk:noon,12 afternoon1,12,18 evening1,18,24 morning1,4,10 morning2,10,12 night1,0,4
        ml:noon,12 afternoon1,12,14 afternoon2,14,15 evening1,15,18 evening2,18,19 morning1,3,6 morning2,6,12 night1,19,3
        mn:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        mr:noon,12 afternoon1,12,16 evening1,16,21 morning1,4,6 morning2,6,12 night1,21,4
        ms:afternoon1,12,14 evening1,14,19 morning1,0,1 morning2,1,12 night1,19,24
        my:noon,12 afternoon1,12,16 evening1,16,19 morning1,0,12 night1,19,24
        nb nn no:afternoon1,12,18 evening1,18,24 morning1,6,10 morning2,10,12 night1,0,6
        ne:noon,12 afternoon1,12,16 afternoon2,16,19 evening1,19,22 morning1,4,12 night1,22,4
        nl:afternoon1,12,18 evening1,18,24 morning1,6,12 night1,0,6
        pa:afternoon1,12,16 evening1,16,21 morning1,4,12 night1,21,4
        pl:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,10 morning2,10,12 night1,21,6
        pt:noon,12 afternoon1,12,19 evening1,19,24 morning1,6,12 night1,0,6
        ro:noon,12 afternoon1,12,18 evening1,18,22 morning1,5,12 night1,22,5
        ru:noon,12 afternoon1,12,18 evening1,18,22 morning1,4,12 night1,22,4
        si:noon,12 afternoon1,12,14 evening1,14,18 morning1,1,6 morning2,6,12 night1,18,24 night2,0,1
        sk:noon,12 afternoon1,12,18 evening1,18,22 morning1,4,9 morning2,9,12 night1,22,4
        sl:noon,12 afternoon1,12,18 evening1,18,22 morning1,6,10 morning2,10,12 night1,22,6
        sq:noon,12 afternoon1,12,18 evening1,18,24 morning1,4,9 morning2,9,12 night1,0,4
        sr:noon,12 afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        sv:afternoon1,12,18 evening1,18,24 morning1,5,10 morning2,10,12 night1,0,5
        sw:noon,12 afternoon1,12,16 evening1,16,19 morning1,4,7 morning2,7,12 night1,19,4
        ta:noon,12 afternoon1,12,14 afternoon2,14,16 evening1,16,18 evening2,18,21 morning1,3,5 morning2,5,12 night1,21,3
        te:afternoon1,12,18 evening1,18,21 morning1,6,12 night1,21,6
        th:noon,12 afternoon1,12,13 afternoon2,13,16 evening1,16,18 evening2,18,21 morning1,6,12 night1,21,6
        tr:noon,12 afternoon1,12,18 afternoon2,18,19 evening1,19,21 morning1,6,11 morning2,11,12 night1,21,6
        uk:noon,12 afternoon1,12,18 evening1,18,24 morning1,4,12 night1,0,4
        ur:afternoon1,12,16 afternoon2,16,18 evening1,18,20 morning1,4,12 night1,20,4
        uz:noon,12 afternoon1,11,18 evening1,18,22 morning1,6,11 night1,22,6
        vi:noon,12 afternoon1,12,18 evening1,18,21 morning1,4,12 night1,21,4
        yue:afternoon1,12,13 afternoon2,13,19 evening1,19,24 morning1,5,8 morning2,8,12 night1,0,5
        zh:afternoon1,12,13 afternoon2,13,19 evening1,19,24 morning1,5,8 morning2,8,12 night1,0,5
        zu:afternoon1,10,13 evening1,13,19 morning1,0,6 morning2,6,10 night1,19,24
        """
    /// The countries that go by one zone, which has their name.
    static let sole = "|Europe/Andorra~AD|Asia/Dubai~AE|Asia/Kabul~AF|Europe/Tirane~AL|Asia/Yerevan~AM|Pacific/Pago_Pago~AS|Europe/Vienna~AT|Asia/Baku~AZ|America/Barbados~BB|Asia/Dhaka~BD|Europe/Brussels~BE|Europe/Sofia~BG|Atlantic/Bermuda~BM|America/La_Paz~BO|Asia/Thimphu~BT|Europe/Minsk~BY|America/Belize~BZ|Europe/Zurich~CH|Africa/Abidjan~CI|Pacific/Rarotonga~CK|America/Santiago~CL|Asia/Shanghai~CN|America/Bogota~CO|America/Costa_Rica~CR|America/Havana~CU|Atlantic/Cape_Verde~CV|Europe/Prague~CZ|Europe/Berlin~DE|America/Santo_Domingo~DO|Africa/Algiers~DZ|America/Guayaquil~EC|Europe/Tallinn~EE|Africa/Cairo~EG|Africa/El_Aaiun~EH|Europe/Madrid~ES|Europe/Helsinki~FI|Pacific/Fiji~FJ|Atlantic/Stanley~FK|Pacific/Kosrae~FM|Atlantic/Faroe~FO|Europe/Paris~FR|Europe/London~GB|Asia/Tbilisi~GE|America/Cayenne~GF|Europe/Gibraltar~GI|Europe/Athens~GR|Atlantic/South_Georgia~GS|America/Guatemala~GT|Pacific/Guam~GU|Africa/Bissau~GW|America/Guyana~GY|Asia/Hong_Kong~HK|America/Tegucigalpa~HN|America/Port-au-Prince~HT|Europe/Budapest~HU|Europe/Dublin~IE|Asia/Jerusalem~IL|Asia/Kolkata~IN|Indian/Chagos~IO|Asia/Baghdad~IQ|Asia/Tehran~IR|Europe/Rome~IT|America/Jamaica~JM|Asia/Amman~JO|Asia/Tokyo~JP|Africa/Nairobi~KE|Asia/Bishkek~KG|Asia/Pyongyang~KP|Asia/Seoul~KR|Asia/Beirut~LB|Asia/Colombo~LK|Africa/Monrovia~LR|Europe/Vilnius~LT|Europe/Riga~LV|Africa/Tripoli~LY|Africa/Casablanca~MA|Europe/Chisinau~MD|Pacific/Majuro~MH|Asia/Yangon~MM|Asia/Macau~MO|America/Martinique~MQ|Europe/Malta~MT|Indian/Mauritius~MU|Indian/Maldives~MV|Asia/Kuala_Lumpur~MY|Africa/Maputo~MZ|Africa/Windhoek~NA|Pacific/Noumea~NC|Pacific/Norfolk~NF|Africa/Lagos~NG|America/Managua~NI|Asia/Kathmandu~NP|Pacific/Nauru~NR|Pacific/Niue~NU|Pacific/Auckland~NZ|America/Panama~PA|America/Lima~PE|Asia/Manila~PH|Asia/Karachi~PK|Europe/Warsaw~PL|America/Miquelon~PM|Pacific/Pitcairn~PN|America/Puerto_Rico~PR|Europe/Lisbon~PT|Pacific/Palau~PW|America/Asuncion~PY|Asia/Qatar~QA|Europe/Bucharest~RO|Europe/Belgrade~RS|Asia/Riyadh~SA|Pacific/Guadalcanal~SB|Africa/Khartoum~SD|Asia/Singapore~SG|America/Paramaribo~SR|Africa/Juba~SS|Africa/Sao_Tome~ST|America/El_Salvador~SV|Asia/Damascus~SY|America/Grand_Turk~TC|Africa/Ndjamena~TD|Asia/Bangkok~TH|Asia/Dushanbe~TJ|Pacific/Fakaofo~TK|Asia/Dili~TL|Asia/Ashgabat~TM|Africa/Tunis~TN|Pacific/Tongatapu~TO|Europe/Istanbul~TR|Asia/Taipei~TW|Europe/Kiev~UA|America/Montevideo~UY|Asia/Tashkent~UZ|America/Caracas~VE|Asia/Ho_Chi_Minh~VN|Pacific/Efate~VU|Pacific/Apia~WS|Africa/Johannesburg~ZA|"
    /// Where each money is used.
    static let money = "AED~AE|AFN~AF|ALL~AL|AMD~AM|AOA~AO|ARS~AR|AUD~AU,CC,CX,HM,KI,NF,NR,TV|AWG~AW|AZN~AZ|BAM~BA|BBD~BB|BDT~BD|BGN~BG|BHD~BH|BIF~BI|BMD~BM|BND~BN|BOB~BO|BRL~BR|BSD~BS|BTN~BT|BWP~BW|BYN~BY|BZD~BZ|CAD~CA|CDF~CD|CHF~CH,LI|CLP~CL|CNY~CN|COP~CO|CRC~CR|CUP~CU|CVE~CV|CZK~CZ|DJF~DJ|DKK~DK,FO,GL|DOP~DO|DZD~DZ|EGP~EG|ERN~ER|ETB~ET|EUR~AD,AT,AX,BE,BL,CY,DE,EA,EE,ES,EU,FI,FR,GF,GP,GR,HR,IC,IE,IT,LT,LU,LV,MC,ME,MF,MQ,MT,NL,PM,PT,RE,SI,SK,SM,TF,VA,XK,YT|FJD~FJ|FKP~FK|GBP~GB,GG,GS,IM,JE,TA|GEL~GE|GHS~GH|GIP~GI|GMD~GM|GNF~GN|GTQ~GT|GYD~GY|HKD~HK|HNL~HN|HTG~HT|HUF~HU|IDR~ID|ILS~IL,PS|INR~IN|IQD~IQ|IRR~IR|ISK~IS|JMD~JM|JOD~JO|JPY~JP|KES~KE|KGS~KG|KHR~KH|KMF~KM|KPW~KP|KRW~KR|KWD~KW|KYD~KY|KZT~KZ|LAK~LA|LBP~LB|LKR~LK|LRD~LR|LYD~LY|MAD~EH,MA|MDL~MD|MGA~MG|MKD~MK|MMK~MM|MNT~MN|MOP~MO|MRU~MR|MUR~MU|MVR~MV|MWK~MW|MXN~MX|MYR~MY|MZN~MZ|NAD~NA|NGN~NG|NIO~NI|NOK~BV,NO,SJ|NPR~NP|NZD~CK,NU,NZ,PN,TK|OMR~OM|PAB~PA|PEN~PE|PGK~PG|PHP~PH|PKR~PK|PLN~PL|PYG~PY|QAR~QA|RON~RO|RSD~RS|RUB~RU|RWF~RW|SAR~SA|SBD~SB|SCR~SC|SDG~SD|SEK~SE|SGD~SG|SHP~AC,SH|SLE~SL|SOS~SO|SRD~SR|SSP~SS|STN~ST|SYP~SY|SZL~SZ|THB~TH|TJS~TJ|TMT~TM|TND~TN|TOP~TO|TRY~TR|TTD~TT|TWD~TW|TZS~TZ|UAH~UA|UGX~UG|USD~AS,BQ,DG,EC,FM,GU,IO,MH,MP,PR,PW,SV,TC,TL,UM,US,VG,VI|UYU~UY|UZS~UZ|VED~VE|VND~VN|VUV~VU|WST~WS|XAF~CF,CG,CM,GA,GQ,TD|XCD~AG,AI,DM,GD,KN,LC,MS,VC|XCG~CW,SX|XOF~BF,BJ,CI,GW,ML,NE,SN,TG|XPF~NC,PF,WF|YER~YE|ZAR~LS,ZA|ZMW~ZM|ZWG~ZW"
    /// The digits after the point of those that don't have two.
    static let places = "ADP~0|AFN~0|ALL~0|BHD~3|BIF~0|BYR~0|CLF~4|CLP~0|COP~0|DJF~0|ESP~0|GNF~0|IDR~0|IQD~0|IRR~0|ISK~0|ITL~0|JOD~3|JPY~0|KMF~0|KPW~0|KRW~0|KWD~3|LAK~0|LBP~0|LUF~0|LYD~3|MGA~0|MGF~0|MMK~0|MRO~0|OMR~3|PKR~0|PYG~0|RSD~0|RWF~0|SLL~0|SOS~0|STD~0|SYP~0|TMM~0|TND~3|TRL~0|UGX~0|UYI~0|UYW~4|VND~0|VUV~0|XAF~0|XOF~0|XPF~0|YER~0|ZMK~0|ZWD~0"
}
