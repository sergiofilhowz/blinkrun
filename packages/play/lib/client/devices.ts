// Made by testing/make-devices.mjs from playwright-core 1.58.2's deviceDescriptorsSource.json (Apache-2.0, see NOTICE).
const agents = `<PlayBook; U; RIM Tablet OS 2.1.0; en-US) AppleWebKit/536.2+ (KHTML like Gecko) Version/26.0 Safari/536.2+
<BB10; Touch) AppleWebKit/537.10+ (KHTML, like Gecko) Version/26.0 Mobile Safari/537.10+
<Linux; U; Android 4.3; en-us; SM-N900T Build/JSS15J) AppleWebKit/534.30 (KHTML, like Gecko) Version/26.0 Mobile Safari/534.30
<Linux; U; Android 4.1; en-us; GT-N7100 Build/JRO03C) AppleWebKit/534.30 (KHTML, like Gecko) Version/26.0 Mobile Safari/534.30
<Linux; U; Android 4.0; en-us; GT-I9300 Build/IMM76D) AppleWebKit/534.30 (KHTML, like Gecko) Version/26.0 Mobile Safari/534.30
<Linux; Android 5.0; SM-G900P Build/LRX21T) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 7.0; SM-G950U Build/NRD90M) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 8.0.0; SM-G965U Build/R16NW) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 14; SM-S921U) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 14; SM-A556B) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 8.1.0; SM-T837A) ^145.0.7632.6 Safari/537.36
<Linux; Android 14; SM-X710) ^145.0.7632.6 Safari/537.36
<iPad; CPU OS 12_2 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPad; CPU OS 18_5 like Mac OS X) ~26.0 Mobile/19E241 Safari/604.1
<iPhone; CPU iPhone OS 11_0 like Mac OS X) AppleWebKit/604.1.38 (KHTML, like Gecko) Version/26.0 Mobile/15A372 Safari/604.1
<iPhone; CPU iPhone OS 10_3_1 like Mac OS X) AppleWebKit/603.1.30 (KHTML, like Gecko) Version/26.0 Mobile/14E304 Safari/602.1
<iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/603.1.30 (KHTML, like Gecko) Version/26.0 Mobile/19E241 Safari/602.1
<iPhone; CPU iPhone OS 12_0 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPhone; CPU iPhone OS 12_2 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPhone; CPU iPhone OS 14_4 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPhone; CPU iPhone OS 15_0 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPhone; CPU iPhone OS 16_0 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<iPhone; CPU iPhone OS 17_5 like Mac OS X) ~26.0 Mobile/15E148 Safari/604.1
<Linux; U; en-us; KFAPWI Build/JDQ39) AppleWebKit/535.19 (KHTML, like Gecko) Silk/3.13 Safari/535.19 Silk-Accelerated=true
<Linux; U; Android 4.4.2; en-us; LGMS323 Build/KOT49I.MS32310c) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/145.0.7632.6 Mobile Safari/537.36
<Windows Phone 10.0; Android 4.2.1; Microsoft; Lumia 550) ^145.0.7632.6 Mobile Safari/537.36 Edge/14.14263
<Windows Phone 10.0; Android 4.2.1; Microsoft; Lumia 950) ^145.0.7632.6 Mobile Safari/537.36 Edge/14.14263
<Linux; Android 6.0.1; Nexus 10 Build/MOB31T) ^145.0.7632.6 Safari/537.36
<Linux; Android 4.4.2; Nexus 4 Build/KOT49H) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 6.0; Nexus 5 Build/MRA58N) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 8.0.0; Nexus 5X Build/OPR4.170623.006) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 7.1.1; Nexus 6 Build/N6F26U) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 8.0.0; Nexus 6P Build/OPP3.170518.006) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 6.0.1; Nexus 7 Build/MOB30X) ^145.0.7632.6 Safari/537.36
<compatible; MSIE 10.0; Windows Phone 8.0; Trident/6.0; IEMobile/10.0; ARM; Touch; NOKIA; Lumia 520)
<MeeGo; NokiaN9) AppleWebKit/534.13 (KHTML, like Gecko) NokiaBrowser/8.5.0 Mobile Safari/534.13
<Linux; Android 8.0; Pixel 2 Build/OPD3.170816.012) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 8.0.0; Pixel 2 XL Build/OPD1.170816.004) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 9; Pixel 3 Build/PQ1A.181105.017.A1) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 10; Pixel 4) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 11; Pixel 4a (5G)) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 11; Pixel 5) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 14; Pixel 7) ^145.0.7632.6 Mobile Safari/537.36
<Linux; Android 7.0; Moto G (4)) ^145.0.7632.6 Mobile Safari/537.36
<Windows NT 10.0; Win64; x64) ^145.0.7632.6 Safari/537.36
<Windows NT 10.0; Win64; x64) ^145.0.7632.6 Safari/537.36 Edg/145.0.7632.6
<Windows NT 10.0; Win64; x64; rv:146.0.1) Gecko/20100101 Firefox/146.0.1
<Macintosh; Intel Mac OS X 10_15_7) ~26.0 Safari/605.1.15`;
/** name | agent | viewport | screen | scale | mobile, touch | browser */
const rows = `Blackberry PlayBook|0|600|1024|||1|mt|w
Blackberry PlayBook landscape|0|1024|600|||1|mt|w
BlackBerry Z30|1|360|640|||2|mt|w
BlackBerry Z30 landscape|1|640|360|||2|mt|w
Galaxy Note 3|2|360|640|||3|mt|w
Galaxy Note 3 landscape|2|640|360|||3|mt|w
Galaxy Note II|3|360|640|||2|mt|w
Galaxy Note II landscape|3|640|360|||2|mt|w
Galaxy S III|4|360|640|||2|mt|w
Galaxy S III landscape|4|640|360|||2|mt|w
Galaxy S5|5|360|640|||3|mt|c
Galaxy S5 landscape|5|640|360|||3|mt|c
Galaxy S8|6|360|740|||3|mt|c
Galaxy S8 landscape|6|740|360|||3|mt|c
Galaxy S9+|7|320|658|||4.5|mt|c
Galaxy S9+ landscape|7|658|320|||4.5|mt|c
Galaxy S24|8|360|780|||3|mt|c
Galaxy S24 landscape|8|780|360|||3|mt|c
Galaxy A55|9|480|1040|||2.25|mt|c
Galaxy A55 landscape|9|1040|480|||2.25|mt|c
Galaxy Tab S4|10|712|1138|||2.25|mt|c
Galaxy Tab S4 landscape|10|1138|712|||2.25|mt|c
Galaxy Tab S9|11|640|1024|||2.5|mt|c
Galaxy Tab S9 landscape|11|1024|640|||2.5|mt|c
iPad (gen 5)|12|768|1024|||2|mt|w
iPad (gen 5) landscape|12|1024|768|||2|mt|w
iPad (gen 6)|12|768|1024|||2|mt|w
iPad (gen 6) landscape|12|1024|768|||2|mt|w
iPad (gen 7)|12|810|1080|||2|mt|w
iPad (gen 7) landscape|12|1080|810|||2|mt|w
iPad (gen 11)|13|656|944|||2.5|mt|w
iPad (gen 11) landscape|13|944|656|||2.5|mt|w
iPad Mini|12|768|1024|||2|mt|w
iPad Mini landscape|12|1024|768|||2|mt|w
iPad Pro 11|12|834|1194|||2|mt|w
iPad Pro 11 landscape|12|1194|834|||2|mt|w
iPhone 6|14|375|667|||2|mt|w
iPhone 6 landscape|14|667|375|||2|mt|w
iPhone 6 Plus|14|414|736|||3|mt|w
iPhone 6 Plus landscape|14|736|414|||3|mt|w
iPhone 7|14|375|667|||2|mt|w
iPhone 7 landscape|14|667|375|||2|mt|w
iPhone 7 Plus|14|414|736|||3|mt|w
iPhone 7 Plus landscape|14|736|414|||3|mt|w
iPhone 8|14|375|667|||2|mt|w
iPhone 8 landscape|14|667|375|||2|mt|w
iPhone 8 Plus|14|414|736|||3|mt|w
iPhone 8 Plus landscape|14|736|414|||3|mt|w
iPhone SE|15|320|568|||2|mt|w
iPhone SE landscape|15|568|320|||2|mt|w
iPhone SE (3rd gen)|16|375|667|||2|mt|w
iPhone SE (3rd gen) landscape|16|667|375|||2|mt|w
iPhone X|14|375|812|||3|mt|w
iPhone X landscape|14|812|375|||3|mt|w
iPhone XR|17|414|896|||3|mt|w
iPhone XR landscape|17|896|414|||3|mt|w
iPhone 11|18|414|715|414|896|2|mt|w
iPhone 11 landscape|18|800|364|414|896|2|mt|w
iPhone 11 Pro|18|375|635|375|812|3|mt|w
iPhone 11 Pro landscape|18|724|325|375|812|3|mt|w
iPhone 11 Pro Max|18|414|715|414|896|3|mt|w
iPhone 11 Pro Max landscape|18|808|364|414|896|3|mt|w
iPhone 12|19|390|664|390|844|3|mt|w
iPhone 12 landscape|19|750|340|390|844|3|mt|w
iPhone 12 Pro|19|390|664|390|844|3|mt|w
iPhone 12 Pro landscape|19|750|340|390|844|3|mt|w
iPhone 12 Pro Max|19|428|746|428|926|3|mt|w
iPhone 12 Pro Max landscape|19|832|378|428|926|3|mt|w
iPhone 12 Mini|19|375|629|375|812|3|mt|w
iPhone 12 Mini landscape|19|712|325|375|812|3|mt|w
iPhone 13|20|390|664|390|844|3|mt|w
iPhone 13 landscape|20|750|342|390|844|3|mt|w
iPhone 13 Pro|20|390|664|390|844|3|mt|w
iPhone 13 Pro landscape|20|750|342|390|844|3|mt|w
iPhone 13 Pro Max|20|428|746|428|926|3|mt|w
iPhone 13 Pro Max landscape|20|832|380|428|926|3|mt|w
iPhone 13 Mini|20|375|629|375|812|3|mt|w
iPhone 13 Mini landscape|20|712|327|375|812|3|mt|w
iPhone 14|21|390|664|390|844|3|mt|w
iPhone 14 landscape|21|750|340|390|844|3|mt|w
iPhone 14 Plus|21|428|746|428|926|3|mt|w
iPhone 14 Plus landscape|21|832|378|428|926|3|mt|w
iPhone 14 Pro|21|393|660|393|852|3|mt|w
iPhone 14 Pro landscape|21|734|343|393|852|3|mt|w
iPhone 14 Pro Max|21|430|740|430|932|3|mt|w
iPhone 14 Pro Max landscape|21|814|380|430|932|3|mt|w
iPhone 15|22|393|659|393|852|3|mt|w
iPhone 15 landscape|22|734|343|393|852|3|mt|w
iPhone 15 Plus|22|430|739|430|932|3|mt|w
iPhone 15 Plus landscape|22|814|380|430|932|3|mt|w
iPhone 15 Pro|22|393|659|393|852|3|mt|w
iPhone 15 Pro landscape|22|734|343|393|852|3|mt|w
iPhone 15 Pro Max|22|430|739|430|932|3|mt|w
iPhone 15 Pro Max landscape|22|814|380|430|932|3|mt|w
Kindle Fire HDX|23|800|1280|||2|mt|w
Kindle Fire HDX landscape|23|1280|800|||2|mt|w
LG Optimus L70|24|384|640|||1.25|mt|c
LG Optimus L70 landscape|24|640|384|||1.25|mt|c
Microsoft Lumia 550|25|360|640|||2|mt|c
Microsoft Lumia 550 landscape|25|640|360|||2|mt|c
Microsoft Lumia 950|26|360|640|||4|mt|c
Microsoft Lumia 950 landscape|26|640|360|||4|mt|c
Nexus 10|27|800|1280|||2|mt|c
Nexus 10 landscape|27|1280|800|||2|mt|c
Nexus 4|28|384|640|||2|mt|c
Nexus 4 landscape|28|640|384|||2|mt|c
Nexus 5|29|360|640|||3|mt|c
Nexus 5 landscape|29|640|360|||3|mt|c
Nexus 5X|30|412|732|||2.625|mt|c
Nexus 5X landscape|30|732|412|||2.625|mt|c
Nexus 6|31|412|732|||3.5|mt|c
Nexus 6 landscape|31|732|412|||3.5|mt|c
Nexus 6P|32|412|732|||3.5|mt|c
Nexus 6P landscape|32|732|412|||3.5|mt|c
Nexus 7|33|600|960|||2|mt|c
Nexus 7 landscape|33|960|600|||2|mt|c
Nokia Lumia 520|34|320|533|||1.5|mt|c
Nokia Lumia 520 landscape|34|533|320|||1.5|mt|c
Nokia N9|35|480|854|||1|mt|w
Nokia N9 landscape|35|854|480|||1|mt|w
Pixel 2|36|411|731|||2.625|mt|c
Pixel 2 landscape|36|731|411|||2.625|mt|c
Pixel 2 XL|37|411|823|||3.5|mt|c
Pixel 2 XL landscape|37|823|411|||3.5|mt|c
Pixel 3|38|393|786|||2.75|mt|c
Pixel 3 landscape|38|786|393|||2.75|mt|c
Pixel 4|39|353|745|||3|mt|c
Pixel 4 landscape|39|745|353|||3|mt|c
Pixel 4a (5G)|40|412|765|412|892|2.63|mt|c
Pixel 4a (5G) landscape|40|840|312|412|892|2.63|mt|c
Pixel 5|41|393|727|393|851|2.75|mt|c
Pixel 5 landscape|41|802|293|851|393|2.75|mt|c
Pixel 7|42|412|839|412|915|2.625|mt|c
Pixel 7 landscape|42|863|360|915|412|2.625|mt|c
Moto G4|43|360|640|||3|mt|c
Moto G4 landscape|43|640|360|||3|mt|c
Desktop Chrome HiDPI|44|1280|720|1792|1120|2||c
Desktop Edge HiDPI|45|1280|720|1792|1120|2||c
Desktop Firefox HiDPI|46|1280|720|1792|1120|2||f
Desktop Safari|47|1280|720|1792|1120|2||w
Desktop Chrome|44|1280|720|1920|1080|1||c
Desktop Edge|45|1280|720|1920|1080|1||c
Desktop Firefox|46|1280|720|1920|1080|1||f`;

function expand(): Record<string, any> {
  const list = agents.split('\n').map(a => a.replace('<', 'Mozilla/5.0 (').replace('~', 'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/').replace('^', 'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/'));
  const devices: Record<string, any> = {};
  for (const row of rows.split('\n')) {
    const [name, agent, width, height, screenWidth, screenHeight, scale, flags, browser] = row.split('|');
    const device: any = (devices[name] = { userAgent: list[+agent] });
    // In the order of the original: reports print it.
    if (name.startsWith('Desktop')) device.viewport = undefined;
    if (screenWidth) device.screen = { width: +screenWidth, height: +screenHeight };
    device.viewport = { width: +width, height: +height };
    device.deviceScaleFactor = +scale;
    device.isMobile = flags.includes('m');
    device.hasTouch = flags.includes('t');
    device.defaultBrowserType = browser === 'c' ? 'chromium' : browser === 'w' ? 'webkit' : 'firefox';
  }
  return devices;
}
export const devices = expand();
