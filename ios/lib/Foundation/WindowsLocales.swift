// The numbers that Windows gives to languages and places, by which old files of text and tables tell theirs: as ICU has them in its locmap (Unicode License v3).

/// For each language the number of it alone, in base 16, and its name; then its places with theirs.
private let numbered = """
    36 af 436 af_ZA|5e am 45e am_ET|1 ar 3801 ar_AE 3c01 ar_BH 1401 ar_DZ c01 ar_EG 801 ar_IQ 2c01 ar_JO 3401 ar_KW 3001 ar_LB 1001 ar_LY 1801 ar_MA 1801 ar_MO 2001 ar_OM 4001 ar_QA 401 ar_SA 2801 ar_SY 1c01 ar_TN 2401 ar_YE|7a arn \
    47a arn_CL|4d as 44d as_IN|2c az 82c az_Cyrl_AZ 742c az_Cyrl 42c az_Latn_AZ 782c az_Latn 42c az_AZ|6d ba 46d ba_RU|23 be 423 be_BY|2 bg 402 bg_BG|66 bin 466 bin_NG|45 bn 845 bn_BD 445 bn_IN|51 bo 851 bo_BT 451 bo_CN c51 dz_BT|7e \
    br 47e br_FR|3 ca 403 ca_ES 803 ca_ES_VALENCIA|5c chr 7c5c chr_Cher 45c chr_Cher_US 45c chr_US|92 ckb 7c92 ckb_Arab 492 ckb_Arab_IQ|83 co 483 co_FR|5 cs 405 cs_CZ|52 cy 452 cy_GB|6 da 406 da_DK|7 de c07 de_AT 807 de_CH 407 de_DE \
    1407 de_LI 1007 de_LU 10407 de_DE@collation=phonebook 10407 de@collation=phonebook|65 dv 465 dv_MV|8 el 408 el_GR|9 en c09 en_AU 2809 en_BZ 1009 en_CA 809 en_GB 3c09 en_HK 3809 en_ID 1809 en_IE 4009 en_IN 2009 en_JM 4409 en_MY \
    1409 en_NZ 3409 en_PH 4809 en_SG 2c09 en_TT 409 en_US 7f en_US_POSIX 2409 en_029 1c09 en_ZA 3009 en_ZW 2409 en_VI 409 en_AS 409 en_GU 409 en_MH 409 en_MP 409 en_UM|7f en_US_POSIX|a es 2c0a es_AR 400a es_BO 340a es_CL 240a es_CO \
    140a es_CR 5c0a es_CU 1c0a es_DO 300a es_EC c0a es_ES 100a es_GT 480a es_HN 80a es_MX 4c0a es_NI 180a es_PA 280a es_PE 500a es_PR 3c0a es_PY 440a es_SV 540a es_US 380a es_UY 200a es_VE 580a es_419 40a es_ES@collation=traditional \
    40a es@collation=traditional|25 et 425 et_EE|2d eu 42d eu_ES|29 fa 429 fa_IR 48c fa_AF|8c fa_AF 48c fa_AF|67 ff 7c67 ff_Latn 867 ff_Latn_SN 467 ff_NG|b fi 40b fi_FI|64 fil 464 fil_PH|38 fo 438 fo_FO|c fr 80c fr_BE c0c fr_CA 240c \
    fr_CD 240c fr_CG 100c fr_CH 300c fr_CI 2c0c fr_CM 40c fr_FR 3c0c fr_HT 140c fr_LU 380c fr_MA 180c fr_MC 340c fr_ML 200c fr_RE 280c fr_SN e40c fr_015 1c0c fr_029|67 fuv 467 fuv_NG|62 fy 462 fy_NL|3c ga 83c ga_IE 43c gd_GB|91 gd \
    491 gd_GB|56 gl 456 gl_ES|74 gn 474 gn_PY|84 gsw 484 gsw_FR|47 gu 447 gu_IN|68 ha 7c68 ha_Latn 468 ha_Latn_NG|75 haw 475 haw_US|d he 40d he_IL|39 hi 439 hi_IN|1a hr 141a bs_Latn_BA 681a bs_Latn 141a bs_BA 781a bs 201a bs_Cyrl_BA \
    641a bs_Cyrl 101a hr_BA 41a hr_HR 2c1a sr_Latn_ME 241a sr_Latn_RS 181a sr_Latn_BA 81a sr_Latn_CS 701a sr_Latn 1c1a sr_Cyrl_BA c1a sr_Cyrl_CS 301a sr_Cyrl_ME 281a sr_Cyrl_RS 6c1a sr_Cyrl 7c1a sr|2e hsb 42e hsb_DE 82e dsb_DE 7c2e \
    dsb|e hu 40e hu_HU|2b hy 42b hy_AM|69 ibb 469 ibb_NG|21 id 421 id_ID|70 ig 470 ig_NG|78 ii 478 ii_CN|f is 40f is_IS|10 it 810 it_CH 410 it_IT|5d iu 45d iu_Cans_CA 785d iu_Cans 85d iu_Latn_CA 7c5d iu_Latn|d iw 40d iw_IL|11 ja 411 \
    ja_JP|37 ka 437 ka_GE|3f kk 43f kk_KZ|6f kl 46f kl_GL|53 km 453 km_KH|4b kn 44b kn_IN|12 ko 812 ko_KP 412 ko_KR|57 kok 457 kok_IN|71 kr 471 kr_NG|60 ks 460 ks_Arab_IN 860 ks_Deva_IN|40 ky 440 ky_KG|6e lb 46e lb_LU|76 la 476 \
    la_001 476 la_IT|54 lo 454 lo_LA|27 lt 427 lt_LT|26 lv 426 lv_LV|81 mi 481 mi_NZ|2f mk 42f mk_MK|4c ml 44c ml_IN|50 mn 450 mn_MN 7c50 mn_Mong 850 mn_Mong_CN 850 mn_CN 7850 mn_Cyrl c50 mn_Mong_MN|58 mni 458 mni_IN|7c moh 47c \
    moh_CA|4e mr 44e mr_IN|3e ms 83e ms_BN 43e ms_MY|3a mt 43a mt_MT|55 my 455 my_MM|61 ne 861 ne_IN 461 ne_NP|13 nl 813 nl_BE 413 nl_NL|14 no 7c14 nb 414 nb_NO 414 no_NO 814 nn_NO 7814 nn 814 no_NO_NY|6c nso 46c nso_ZA|82 oc 482 \
    oc_FR|72 om 472 om_ET 472 gaz_ET|48 or 448 or_IN|46 pa 446 pa_IN 846 pa_Arab_PK 846 pa_PK|79 pap 479 pap_029 479 pap_AN|15 pl 415 pl_PL|63 ps 463 ps_AF|16 pt 416 pt_BR 816 pt_PT|6b qu 46b qu_BO 86b qu_EC c6b qu_PE 46b quz_BO 86b \
    quz_EC c6b quz_PE|93 quc 493 quc_CO 486 quc_Latn_GT|86 qut 486 qut_GT 486 quc_Latn_GT|17 rm 417 rm_CH|18 ro 418 ro_RO 818 ro_MD|0 root|19 ru 419 ru_RU 819 ru_MD|87 rw 487 rw_RW|4f sa 44f sa_IN|85 sah 485 sah_RU|59 sd 459 \
    sd_Deva_IN 459 sd_IN 859 sd_Arab_PK 859 sd_PK 7c59 sd_Arab|3b se c3b se_FI 43b se_NO 83b se_SE 783b sma 183b sma_NO 1c3b sma_SE 7c3b smj 703b smn 743b sms 103b smj_NO 143b smj_SE 243b smn_FI 203b sms_FI|5b si 45b si_LK|1b sk 41b \
    sk_SK|24 sl 424 sl_SI|77 so 477 so_SO|1c sq 41c sq_AL|30 st 430 st_ZA|1d sv 81d sv_FI 41d sv_SE|41 sw 441 sw_KE|5a syr 45a syr_SY|49 ta 449 ta_IN 849 ta_LK|4a te 44a te_IN|28 tg 7c28 tg_Cyrl 428 tg_Cyrl_TJ|1e th 41e th_TH|73 ti \
    873 ti_ER 473 ti_ET|42 tk 442 tk_TM|32 tn 832 tn_BW 432 tn_ZA|1f tr 41f tr_TR|31 ts 431 ts_ZA|44 tt 444 tt_RU|5f tzm 7c5f tzm_Latn 85f tzm_Latn_DZ 105f tzm_Tfng_MA 45f tzm_Arab_MA 45f tmz|80 ug 480 ug_CN 480 ug_Arab_CN|22 uk 422 \
    uk_UA|20 ur 820 ur_IN 420 ur_PK|43 uz 843 uz_Cyrl_UZ 7843 uz_Cyrl 843 uz_UZ 443 uz_Latn_UZ 7c43 uz_Latn|33 ve 433 ve_ZA 433 ven_ZA|2a vi 42a vi_VN|88 wo 488 wo_SN|34 xh 434 xh_ZA|3d yi 43d yi_001|6a yo 46a yo_NG|4 zh_Hans 7804 zh \
    804 zh_CN 804 zh_Hans_CN c04 zh_Hant_HK c04 zh_HK 1404 zh_Hant_MO 1404 zh_MO 1004 zh_Hans_SG 1004 zh_SG 404 zh_Hant_TW 7c04 zh_Hant 404 zh_TW 30404 zh_Hant_TW 30404 zh_TW 20004 zh@collation=stroke 20404 zh_Hant@collation=stroke \
    20404 zh_Hant_TW@collation=stroke 20404 zh_TW@collation=stroke 20804 zh_Hans@collation=stroke 20804 zh_Hans_CN@collation=stroke 20804 zh_CN@collation=stroke|35 zu 435 zu_ZA
    """.split(separator: "|").map { l -> [(code: UInt32, name: String)] in
    let p = l.split(separator: " ")
    return stride(from: 0, to: p.count, by: 2).map { (UInt32(p[$0], radix: 16)!, String(p[$0 + 1])) }
}

extension NSLocale {
    public class func windowsLocaleCode(fromLocaleIdentifier i: String) -> UInt32 {
        let id = Locale.canonicalIdentifier(from: i).replacingOccurrences(of: "-", with: "_"), lang = String(id.prefix { $0 != "_" && $0 != "@" })
        var near: UInt32 = 0
        // The place itself, or the nearest that it is a part of: `zh_Hans_CN` before `zh_Hans`.
        for all in numbered where all[0].name == lang || !numbered.contains(where: { $0[0].name == lang }) {
            if let one = all.first(where: { $0.name == id }) { return one.code }
            if let one = all.filter({ id.hasPrefix($0.name) && ["_", "@"].contains(id.dropFirst($0.name.count).first) }).max(by: { $0.name.count < $1.name.count }) { near = one.code }
        }
        return near
    }
    public class func localeIdentifier(fromWindowsLocaleCode n: UInt32) -> String? {
        // The lowest ten bits are the language, whatever the place is.
        numbered.first { $0[0].code == n & 1023 }.map { all in (all.first { $0.code == n } ?? all[0]).name }
    }
}
extension Locale {
    public static func windowsLocaleCode(fromIdentifier i: String) -> Int? { let n = NSLocale.windowsLocaleCode(fromLocaleIdentifier: i); return n == 0 ? nil : Int(n) }
    public static func identifier(fromWindowsLocaleCode n: Int) -> String? { UInt32(exactly: n).flatMap(NSLocale.localeIdentifier(fromWindowsLocaleCode:)) }
}
