import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "blood.whisper"
  readonly property string binPath: Quickshell.env("HOME") + "/.local/bin/blood-whisper"
  readonly property string uiFont: root.bar ? root.bar.fontFamily : Style.font.family

  // No dedicated Omarchy theme token exists for live-recording red or the
  // pre-limit amber warning; kept here to match Hyprland's rgba(ff3b30cc).
  readonly property color recordingRed: "#ff3b30"
  readonly property color warningAmber: "#ff9f0a"

  function withAlpha(c, a) {
    return Qt.rgba(c.r, c.g, c.b, a)
  }

  readonly property string sysLang: Qt.locale().name.substring(0, 2).toLowerCase()
  readonly property string recommendedPack: {
    if (sysLang === "fr" || sysLang === "de") return "fr-de"
    if (sysLang === "ru" || sysLang === "uk") return "en-ru-uk"
    if (sysLang === "nl" || sysLang === "sv" || sysLang === "no" || sysLang === "nb" || sysLang === "da") return "nl-sv-no-da-is-af"
    if (sysLang === "pl" || sysLang === "cs" || sysLang === "sk") return "pl-cs-sk"
    if (sysLang === "tr" || sysLang === "az") return "tr-az"
    if (sysLang === "ka" || sysLang === "hy") return "ka-hy"
    if (sysLang === "hi" || sysLang === "mr" || sysLang === "ur") return "hi-mr-ur"
    if (sysLang === "id" || sysLang === "ms") return "id-ms"
    if (["ar", "ja", "ko", "zh", "vi", "he", "fa", "el"].indexOf(sysLang) !== -1) return sysLang
    return "en-es-it-pt"
  }

  // Allocated once at startup instead of rebuilt on every tooltip/delegate call.
  readonly property var langNames: ({
    "en": { en: "English", fr: "Anglais", de: "Englisch", es: "Inglés", it: "Inglese", pt: "Inglês", ru: "Английский", ja: "英語" },
    "fr": { en: "French", fr: "Français", de: "Französisch", es: "Francés", it: "Francese", pt: "Francês", ru: "Французский", ja: "フランス語" },
    "de": { en: "German", fr: "Allemand", de: "Deutsch", es: "Alemán", it: "Tedesco", pt: "Alemão", ru: "Немецкий", ja: "ドイツ語" },
    "es": { en: "Spanish", fr: "Espagnol", de: "Spanisch", es: "Español", it: "Spagnolo", pt: "Espanhol", ru: "Испанский", ja: "スペイン語" },
    "it": { en: "Italian", fr: "Italien", de: "Italienisch", es: "Italiano", it: "Italiano", pt: "Italiano", ru: "Итальянский", ja: "イタリア語" },
    "pt": { en: "Portuguese", fr: "Portugais", de: "Portugiesisch", es: "Portugués", it: "Portoghese", pt: "Português", ru: "Португальский", ja: "ポルトガル語" },
    "ru": { en: "Russian", fr: "Russe", de: "Russisch", es: "Ruso", it: "Russo", pt: "Russo", ru: "Русский", ja: "ロシア語" },
    "uk": { en: "Ukrainian", fr: "Ukrainien", de: "Ukrainisch", es: "Ucraniano", it: "Ucraino", pt: "Ucraniano", ru: "Украинский", ja: "ウクライナ語" },
    "fa": { en: "Persian", fr: "Persan", de: "Persisch", es: "Persa", it: "Persiano", pt: "Persa", ru: "Персидский", ja: "ペルシア語" },
    "km": { en: "Khmer", fr: "Khmer", de: "Khmer", es: "Jemer", it: "Khmer", pt: "Khmer", ru: "Кхмерский", ja: "クメール語" },
    "nl": { en: "Dutch", fr: "Néerlandais", de: "Niederländisch", es: "Neerlandés", it: "Olandese", pt: "Holandês", ru: "Нидерландский", ja: "オランダ語" },
    "sv": { en: "Swedish", fr: "Suédois", de: "Schwedisch", es: "Sueco", it: "Svedese", pt: "Sueco", ru: "Шведский", ja: "スウェーデン語" },
    "no": { en: "Norwegian", fr: "Norvégien", de: "Norwegisch", es: "Noruego", it: "Norvegese", pt: "Norueguês", ru: "Норвежский", ja: "ノルウェー語" },
    "da": { en: "Danish", fr: "Danois", de: "Dänisch", es: "Danés", it: "Danese", pt: "Dinamarquês", ru: "Датский", ja: "デンマーク語" },
    "is": { en: "Icelandic", fr: "Islandais", de: "Isländisch", es: "Islandés", it: "Islandese", pt: "Islandês", ru: "Исландский", ja: "アイスランド語" },
    "af": { en: "Afrikaans", fr: "Afrikaans", de: "Afrikaans", es: "Afrikáans", it: "Afrikaans", pt: "Africâner", ru: "Африкаанс", ja: "アフリカーンス語" },
    "pl": { en: "Polish", fr: "Polonais", de: "Polnisch", es: "Polaco", it: "Polacco", pt: "Polonês", ru: "Польский", ja: "ポーランド語" },
    "cs": { en: "Czech", fr: "Tchèque", de: "Tschechisch", es: "Checo", it: "Ceco", pt: "Tcheco", ru: "Чешский", ja: "チェコ語" },
    "sk": { en: "Slovak", fr: "Slovaque", de: "Slowakisch", es: "Eslovaco", it: "Slovacco", pt: "Eslovaco", ru: "Словацкий", ja: "スロバキア語" },
    "bg": { en: "Bulgarian", fr: "Bulgare", de: "Bulgarisch", es: "Búlgaro", it: "Bulgaro", pt: "Búlgaro", ru: "Болгарский", ja: "ブルガリア語" },
    "sr": { en: "Serbian", fr: "Serbe", de: "Serbisch", es: "Serbio", it: "Serbo", pt: "Sérvio", ru: "Сербский", ja: "セルビア語" },
    "hr": { en: "Croatian", fr: "Croate", de: "Kroatisch", es: "Croata", it: "Croato", pt: "Croata", ru: "Хорватский", ja: "クロアチア語" },
    "bs": { en: "Bosnian", fr: "Bosniaque", de: "Bosnisch", es: "Bosnio", it: "Bosniaco", pt: "Bósnio", ru: "Боснийский", ja: "ボスニア語" },
    "sl": { en: "Slovenian", fr: "Slovène", de: "Slowenisch", es: "Esloveno", it: "Sloveno", pt: "Esloveno", ru: "Словенский", ja: "スロベニア語" },
    "mk": { en: "Macedonian", fr: "Macédonien", de: "Mazedonisch", es: "Macedonio", it: "Macedone", pt: "Macedônio", ru: "Македонский", ja: "マケドニア語" },
    "hu": { en: "Hungarian", fr: "Hongrois", de: "Ungarisch", es: "Húngaro", it: "Ungherese", pt: "Húngaro", ru: "Венгерский", ja: "ハンガリー語" },
    "fi": { en: "Finnish", fr: "Finnois", de: "Finnisch", es: "Finés", it: "Finlandese", pt: "Finlandês", ru: "Финский", ja: "フィンランド語" },
    "et": { en: "Estonian", fr: "Estonien", de: "Estnisch", es: "Estonio", it: "Estone", pt: "Estoniano", ru: "Эстонский", ja: "エストニア語" },
    "lt": { en: "Lithuanian", fr: "Lituanien", de: "Litauisch", es: "Lituano", it: "Lituano", pt: "Lituano", ru: "Литовский", ja: "リトアニア語" },
    "lv": { en: "Latvian", fr: "Letton", de: "Lettisch", es: "Letón", it: "Lettone", pt: "Letão", ru: "Латышский", ja: "ラトビア語" },
    "ro": { en: "Romanian", fr: "Roumain", de: "Rumänisch", es: "Rumano", it: "Rumeno", pt: "Romeno", ru: "Румынский", ja: "ルーマニア語" },
    "sq": { en: "Albanian", fr: "Albanais", de: "Albanisch", es: "Albanés", it: "Albanese", pt: "Albanês", ru: "Албанский", ja: "アルバニア語" },
    "tr": { en: "Turkish", fr: "Turc", de: "Türkisch", es: "Turco", it: "Turco", pt: "Turco", ru: "Турецкий", ja: "トルコ語" },
    "az": { en: "Azerbaijani", fr: "Azéri", de: "Aserbaidschanisch", es: "Azerí", it: "Azero", pt: "Azerbaijano", ru: "Азербайджанский", ja: "アゼルバイジャン語" },
    "ka": { en: "Georgian", fr: "Géorgien", de: "Georgisch", es: "Georgiano", it: "Georgiano", pt: "Georgiano", ru: "Грузинский", ja: "グルジア語" },
    "hy": { en: "Armenian", fr: "Arménien", de: "Armenisch", es: "Armenio", it: "Armeno", pt: "Armênio", ru: "Армянский", ja: "アルメニア語" },
    "kk": { en: "Kazakh", fr: "Kazakh", de: "Kasachisch", es: "Kazajo", it: "Kazako", pt: "Cazaque", ru: "Казахский", ja: "カザフ語" },
    "ky": { en: "Kyrgyz", fr: "Kirghize", de: "Kirgisisch", es: "Kirguís", it: "Kirghiso", pt: "Quirguiz", ru: "Киргизский", ja: "キルギス語" },
    "tt": { en: "Tatar", fr: "Tatar", de: "Tatarisch", es: "Tártaro", it: "Tataro", pt: "Tártaro", ru: "Татарский", ja: "タタール語" },
    "ba": { en: "Bashkir", fr: "Bachkir", de: "Baschkirisch", es: "Baskir", it: "Baschiro", pt: "Bashkir", ru: "Башкирский", ja: "バシキール語" },
    "hi": { en: "Hindi", fr: "Hindi", de: "Hindi", es: "Hindi", it: "Hindi", pt: "Hindi", ru: "Хинди", ja: "ヒンディー語" },
    "mr": { en: "Marathi", fr: "Marathi", de: "Marathi", es: "Maratí", it: "Marathi", pt: "Marata", ru: "Маратхи", ja: "マラーティー語" },
    "ur": { en: "Urdu", fr: "Ourdou", de: "Urdu", es: "Urdu", it: "Urdu", pt: "Urdu", ru: "Урду", ja: "ウルドゥー語" },
    "gu": { en: "Gujarati", fr: "Gujarati", de: "Gujarati", es: "Guyaratí", it: "Gujarati", pt: "Guzerate", ru: "Гуджарати", ja: "グジャラート語" },
    "bn": { en: "Bengali", fr: "Bengali", de: "Bengalisch", es: "Bengalí", it: "Bengalese", pt: "Bengali", ru: "Бенгальский", ja: "ベンガル語" },
    "pa": { en: "Punjabi", fr: "Pendjabi", de: "Punjabi", es: "Panyabí", it: "Punjabi", pt: "Punjabi", ru: "Панджаби", ja: "パンジャブ語" },
    "si": { en: "Sinhala", fr: "Cingalais", de: "Singhalesisch", es: "Cingalés", it: "Singalese", pt: "Cingalês", ru: "Сингальский", ja: "シンハラ語" },
    "or": { en: "Odia", fr: "Odia", de: "Odia", es: "Odia", it: "Odia", pt: "Oriá", ru: "Ория", ja: "オディア語" },
    "as": { en: "Assamese", fr: "Assamais", de: "Assamesisch", es: "Asamés", it: "Assamese", pt: "Assamês", ru: "Ассамский", ja: "アッサム語" },
    "ta": { en: "Tamil", fr: "Tamoul", de: "Tamil", es: "Tamil", it: "Tamil", pt: "Tâmil", ru: "Тамильский", ja: "タミル語" },
    "te": { en: "Telugu", fr: "Télougou", de: "Telugu", es: "Telugu", it: "Telugu", pt: "Telugu", ru: "Телугу", ja: "テルグ語" },
    "kn": { en: "Kannada", fr: "Kannada", de: "Kannada", es: "Canarés", it: "Kannada", pt: "Canarim", ru: "Каннада", ja: "カンナダ語" },
    "ml": { en: "Malayalam", fr: "Malayalam", de: "Malayalam", es: "Malayalam", it: "Malayalam", pt: "Malaiala", ru: "Малаялам", ja: "マラヤーラム語" },
    "id": { en: "Indonesian", fr: "Indonésien", de: "Indonesisch", es: "Indonesio", it: "Indonesiano", pt: "Indonésio", ru: "Индонезийский", ja: "インドネシア語" },
    "ms": { en: "Malay", fr: "Malais", de: "Malaiisch", es: "Malayo", it: "Malese", pt: "Malaio", ru: "Малайский", ja: "マレー語" },
    "th": { en: "Thai", fr: "Thaï", de: "Thailändisch", es: "Tailandés", it: "Thailandese", pt: "Tailandês", ru: "Тайский", ja: "タイ語" },
    "lo": { en: "Lao", fr: "Lao", de: "Laotisch", es: "Lao", it: "Lao", pt: "Laosiano", ru: "Лаосский", ja: "ラーオ語" },
    "ar": { en: "Arabic", fr: "Arabe", de: "Arabisch", es: "Árabe", it: "Arabo", pt: "Árabe", ru: "Арабский", ja: "アラビア語" },
    "he": { en: "Hebrew", fr: "Hébreu", de: "Hebräisch", es: "Hebreo", it: "Ebraico", pt: "Hebraico", ru: "Иврит", ja: "ヘブライ語" },
    "el": { en: "Greek", fr: "Grec", de: "Griechisch", es: "Griego", it: "Greco", pt: "Grego", ru: "Греческий", ja: "ギリシャ語" },
    "be": { en: "Belarusian", fr: "Biélorusse", de: "Weißrussisch", es: "Bielorruso", it: "Bielorusso", pt: "Bielorrusso", ru: "Белорусский", ja: "ベラルーシ語" },
    "ja": { en: "Japanese", fr: "Japonais", de: "Japanisch", es: "Japonés", it: "Giapponese", pt: "Japonês", ru: "Японский", ja: "日本語" },
    "ko": { en: "Korean", fr: "Coréen", de: "Koreanisch", es: "Coreano", it: "Coreano", pt: "Coreano", ru: "Корейский", ja: "韓国語" },
    "zh": { en: "Mandarin Chinese", fr: "Chinois Mandarin", de: "Mandarin-Chinesisch", es: "Chino mandarín", it: "Cinese mandarino", pt: "Chinês mandarim", ru: "Китайский", ja: "中国語" },
    "yue": { en: "Cantonese", fr: "Cantonais", de: "Kantonesisch", es: "Cantonés", it: "Cantonese", pt: "Cantonês", ru: "Кантонский", ja: "広東語" },
    "vi": { en: "Vietnamese", fr: "Vietnamien", de: "Vietnamesisch", es: "Vietnamita", it: "Vietnamita", pt: "Vietnamita", ru: "Вьетнамский", ja: "ベトナム語" },
    "uz": { en: "Uzbek", fr: "Ouzbek", de: "Usbekisch", es: "Uzbeko", it: "Uzbeko", pt: "Uzbeque", ru: "Узбекский", ja: "ウズベク語" },
    "tk": { en: "Turkmen", fr: "Turkmène", de: "Turkmenisch", es: "Turcomano", it: "Turcomanno", pt: "Turcomeno", ru: "Туркменский", ja: "トルクメン語" },
    "tg": { en: "Tajik", fr: "Tadjik", de: "Tadschikisch", es: "Tayiko", it: "Tagiko", pt: "Tajique", ru: "Таджикский", ja: "タジク語" },
    "mn": { en: "Mongolian", fr: "Mongol", de: "Mongolisch", es: "Mongol", it: "Mongolo", pt: "Mongol", ru: "Монгольский", ja: "モンゴル語" },
    "my": { en: "Burmese", fr: "Birman", de: "Birmanisch", es: "Birmano", it: "Birmano", pt: "Birmanês", ru: "Бирманский", ja: "ビルマ語" },
    "am": { en: "Amharic", fr: "Amharique", de: "Amharisch", es: "Amárico", it: "Amarico", pt: "Amárico", ru: "Амхарский", ja: "アムハラ語" },
    "ku": { en: "Kurdish", fr: "Kurde", de: "Kurdisch", es: "Curdo", it: "Curdo", pt: "Curdo", ru: "Курдский", ja: "クルド語" }
  })

  readonly property var nativeLangNames: ({
    "en": "English", "fr": "Français", "de": "Deutsch", "es": "Español",
    "it": "Italiano", "pt": "Português", "ru": "Русский", "uk": "Українська",
    "fa": "فارسی", "km": "ខ្មែរ", "nl": "Nederlands", "sv": "Svenska",
    "no": "Norsk", "da": "Dansk", "is": "Íslenska", "af": "Afrikaans",
    "pl": "Polski", "cs": "Čeština", "sk": "Slovenčina", "bg": "Български",
    "sr": "Српски", "hr": "Hrvatski", "bs": "Bosanski", "sl": "Slovenščina",
    "mk": "Македонски", "hu": "Magyar", "fi": "Suomi", "et": "Eesti",
    "lt": "Lietuvių", "lv": "Latviešu", "ro": "Română", "sq": "Shqip",
    "tr": "Türkçe", "az": "Azərbaycan dili", "ka": "ქართული", "hy": "Հայերեն",
    "kk": "Қазақша", "ky": "Кыргызча", "tt": "Татарча", "ba": "Башҡорт",
    "hi": "हिन्दी", "mr": "मराठी", "ur": "اردو", "gu": "ગુજરાતી",
    "bn": "বাংলা", "pa": "ਪੰਜਾਬੀ", "si": "සිංහල", "or": "ଓଡ଼ିଆ",
    "as": "অসমীয়া", "ta": "தமிழ்", "te": "తెలుగు", "kn": "ಕನ್ನಡ",
    "ml": "മലയാളം", "id": "Bahasa Indonesia", "ms": "Bahasa Melayu",
    "th": "ไทย", "lo": "ລາວ", "ar": "العربية", "he": "עברית",
    "el": "Ελληνικά", "be": "Беларуская", "ja": "日本語", "ko": "한국어",
    "zh": "中文", "yue": "粵語", "vi": "Tiếng Việt", "uz": "Oʻzbekcha",
    "tk": "Türkmençe", "tg": "Тоҷикӣ", "mn": "Монгол", "my": "မြန်မာ",
    "am": "አማርኛ", "ku": "Kurdî"
  })

  function baseCode(code) {
    return String(code).split("-")[0].toLowerCase()
  }

  function fullLangName(code) {
    var item = root.langNames[baseCode(code)]
    if (!item) return String(code).toUpperCase()
    return item[strings.baseLanguage] || item["en"]
  }

  function packTooltip(packId) {
    var parts = packId.split("-")
    var out = []
    for (var i = 0; i < parts.length; i++) out.push(fullLangName(parts[i]))
    return out.join(", ")
  }

  function langLabel(code) {
    var base = baseCode(code)
    return (root.nativeLangNames[base] || fullLangName(code)) + " (" + code + ")"
  }

  function formatElapsed(sec) {
    var m = Math.floor(sec / 60)
    var s = sec % 60
    return Commons.I18n.formatNumber(m) + ":"
      + (s < 10 ? Commons.I18n.formatNumber(0) : "")
      + Commons.I18n.formatNumber(s)
  }

  property string whisperState: "offline"
  property string currentLang: ""
  property real audioLevel: 0.0
  property real smoothLevel: root.audioLevel
  Behavior on smoothLevel {
    NumberAnimation { duration: Style.duration(60); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
  property string partialText: ""
  property string lastTranscript: ""
  property bool justCopied: false
  property int recordingSeconds: 0
  property real wavePhase: 0.0
  property real recPulse: 0.0
  property var availableLangs: []
  property var installedPacks: []
  property string activePack: ""
  property bool installingPack: false
  property bool packError: false
  property string activePackName: ""
  property bool packsExpanded: false
  property string packSearch: ""
  property bool panelOpen: false
  property bool pendingRefresh: false
  readonly property bool isRecording: whisperState === "recording"

  onIsRecordingChanged: {
    if (isRecording) {
      recordingSeconds = 0
      partialText = ""
      wavePhase = 0
      recPulse = 0
    } else {
      audioLevel = 0
      partialText = ""
      wavePhase = 0
      recPulse = 0
    }
  }

  readonly property var allOfficialPacks: [
    "en-es-it-pt", "fr-de", "en-ru-uk", "en-fa", "en-km",
    "nl-sv-no-da-is-af", "pl-cs-sk", "bg-sr-hr-bs-sl-mk",
    "hu-fi-et", "lt-lv", "ro-sq", "tr-az", "ka-hy",
    "kk-ky", "tt-ba", "hi-mr-ur", "gu-bn-pa-si-or-as",
    "ta-te-kn-ml", "id-ms", "th-lo", "ar", "he", "fa",
    "el", "be", "ja", "ko", "zh", "yue", "vi", "uz",
    "tk", "tg", "mn", "my", "am", "bn", "ku"
  ]

  readonly property var availableOfficialPacks: {
    var out = []
    for (var i = 0; i < root.allOfficialPacks.length; i++) {
      if (root.installedPacks.indexOf(root.allOfficialPacks[i]) === -1)
        out.push(root.allOfficialPacks[i])
    }
    return out
  }

  readonly property var filteredOfficialPacks: {
    var q = root.packSearch.trim().toLowerCase()
    if (q === "") return root.availableOfficialPacks
    var out = []
    for (var i = 0; i < root.availableOfficialPacks.length; i++) {
      var id = root.availableOfficialPacks[i]
      if (id.toLowerCase().indexOf(q) !== -1 || root.packTooltip(id).toLowerCase().indexOf(q) !== -1)
        out.push(id)
    }
    return out
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property bool opened: panelOpen
  function triggerStatus() {
    if (statusProc.running) {
      root.pendingRefresh = true
      return
    }
    root.pendingRefresh = false
    statusProc.running = true
  }
  function refreshAll() {
    if (!langsProc.running) langsProc.running = true
    if (!packsListProc.running) packsListProc.running = true
  }
  function open() {
    panelOpen = true
    root.triggerStatus()
    refreshAll()
  }
  function close() {
    panelOpen = false
    packsExpanded = false
    packSearch = ""
  }
  function toggle() { panelOpen ? close() : open() }

  Component.onCompleted: {
    root.triggerStatus()
    root.refreshAll()
  }

  function runBin(args) {
    if (actionProc.running) return
    actionProc.command = [root.binPath].concat(args)
    actionProc.running = true
  }

  function startDaemon() {
    if (actionProc.running) return
    var escaped = root.binPath.replace(/'/g, "'\\''")
    actionProc.command = ["hyprctl", "dispatch", "hl.dsp.exec_cmd('" + escaped + " daemon')"]
    actionProc.running = true
  }

  function runPackAction(actionCmd, packId) {
    if (installingPack) return
    installingPack = true
    packError = false
    activePackName = packId
    packProc.command = [root.binPath, actionCmd, packId]
    packProc.running = true
  }

  function copyLastTranscript() {
    if (root.lastTranscript === "" || copyProc.running) return
    copyProc.command = ["wl-copy", "--", root.lastTranscript]
    copyProc.running = true
  }

  // Event-driven updates pushed by the daemon via `omarchy-shell -q blood.whisper refresh`.
  IpcHandler {
    target: "blood.whisper"
    function refresh(): void {
      root.triggerStatus()
      if (root.panelOpen) root.refreshAll()
    }
  }

  // Infinite animations explicitly check !Style.reduceMotion so they hold still
  // when `omarchy toggle animations` disables Hyprland animations.
  NumberAnimation {
    target: root
    property: "wavePhase"
    from: 0
    to: Math.PI * 2
    duration: Style.duration(1100)
    loops: Animation.Infinite
    running: root.isRecording && !Style.reduceMotion
  }

  SequentialAnimation {
    running: root.isRecording && !Style.reduceMotion
    loops: Animation.Infinite
    NumberAnimation { target: root; property: "recPulse"; from: 0.0; to: 1.0; duration: Style.duration(750); easing.type: Easing.InOutSine }
    NumberAnimation { target: root; property: "recPulse"; from: 1.0; to: 0.0; duration: Style.duration(750); easing.type: Easing.InOutSine }
  }

  Timer {
    id: elapsedTimer
    interval: 1000
    repeat: true
    running: root.isRecording
    onTriggered: root.recordingSeconds += 1
  }

  Process {
    id: actionProc
    onExited: function() {
      root.triggerStatus()
      root.refreshAll()
    }
  }

  Process {
    id: copyProc
    onExited: function(code) {
      if (code === 0) {
        root.justCopied = true
        copiedResetTimer.restart()
      }
    }
  }

  Timer {
    id: copiedResetTimer
    interval: 1400
    repeat: false
    onTriggered: root.justCopied = false
  }

  Process {
    id: statusProc
    command: [root.binPath, "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          var nextState = obj.status || root.whisperState
          root.currentLang = obj.lang || ""
          if (nextState === "recording") {
            root.audioLevel = (typeof obj.level === "number") ? Math.max(0, Math.min(1, obj.level)) : 0
            var p = obj.partial || ""
            root.partialText = p
            if (p !== "") root.lastTranscript = p
          }
          root.whisperState = nextState
        } catch (e) {
          root.whisperState = "offline"
        }
      }
    }
    onExited: function(code) {
      if (code !== 0) root.whisperState = "offline"
      if (root.pendingRefresh && !root.isRecording) {
        root.pendingRefresh = false
        Qt.callLater(root.triggerStatus)
      } else {
        root.pendingRefresh = false
      }
    }
  }

  Process {
    id: langsProc
    command: [root.binPath, "langs"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          root.currentLang = obj.current || ""
          root.availableLangs = obj.available || []
        } catch (e) {}
      }
    }
  }

  Process {
    id: packsListProc
    command: [root.binPath, "packs"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          root.activePack = obj.active || ""
          root.installedPacks = obj.installed || []
        } catch (e) {}
      }
    }
  }

  Process {
    id: packProc
    onExited: function(code) {
      root.installingPack = false
      root.packError = code !== 0
      root.activePackName = ""
      root.packsExpanded = false
      root.packSearch = ""
      // install-lang, remove-lang and use-pack already notify the daemon to reload.
      reloadTimer.restart()
    }
  }

  Timer {
    id: reloadTimer
    interval: 800
    repeat: false
    onTriggered: {
      root.triggerStatus()
      root.refreshAll()
    }
  }

  Timer {
    id: statusTimer
    // Zero idle polling: runs only during active dictation to animate the
    // live waveform and drive do_tick(). State changes are pushed by the
    // daemon via `omarchy-shell -q blood.whisper refresh`.
    interval: 75
    repeat: true
    running: root.isRecording
    onTriggered: root.triggerStatus()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.whisperState === "offline" || root.whisperState === "no-model" ? "\uf131" : "\uf130"
    active: root.isRecording || root.panelOpen
    activeColor: root.isRecording ? root.recordingRed : Commons.Color.accent
    useActiveColor: true
    tooltipText: root.isRecording
      ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : " + strings.t("listening")
      : (root.whisperState === "idle"
          ? "Blood Whisper (" + root.currentLang.toUpperCase() + ")"
          : (root.whisperState === "no-model"
              ? "Blood Whisper : " + strings.t("nopack")
              : "Blood Whisper : " + strings.t("stopped")))
    onPressed: function(b) {
      if (b === Qt.RightButton) {
        if (root.isRecording) root.runBin(["stop"])
        else if (root.whisperState === "idle") root.runBin(["start"])
      } else {
        root.toggle()
      }
    }
  }

  PopupCard {
    id: card
    anchorItem: button
    bar: root.bar
    owner: root
    open: root.panelOpen
    contentWidth: Style.space(292)
    contentHeight: contentCol.implicitHeight + Style.space(26)
    onOpenChanged: { if (!open && root.panelOpen) root.close() }

    ColumnLayout {
      id: contentCol
      anchors.left: parent.left
      anchors.right: parent.right
      spacing: Style.space(6)

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          text: "\uf130  Blood Whisper"
          color: Commons.Color.foreground
          font.family: root.uiFont
          font.pixelSize: Style.font.title
          font.bold: true
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Text {
          textFormat: Text.PlainText
          text: root.packError ? strings.t("packError") : (root.installingPack ? strings.t("loading") : (root.whisperState === "recording" ? strings.t("listening") : (root.whisperState === "idle" ? strings.t("ready") : (root.whisperState === "no-model" ? strings.t("nopack") : strings.t("stopped")))))
          color: root.packError ? Commons.Color.urgent : (root.whisperState === "recording" ? root.recordingRed : (root.whisperState === "idle" || root.installingPack ? Commons.Color.accent : Commons.Color.muted))
          font.family: root.uiFont
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }
      }

      // One-click re-copy for the latest dictation (zero daemon changes).
      Rectangle {
        visible: root.lastTranscript !== ""
        Layout.fillWidth: true
        radius: Style.space(6)
        color: lastCopyMouse.containsMouse ? root.withAlpha(Commons.Color.foreground, 0.12) : root.withAlpha(Commons.Color.foreground, 0.06)
        border.color: root.justCopied ? Commons.Color.accent : root.withAlpha(Commons.Color.foreground, 0.12)
        border.width: 1
        implicitHeight: lastRow.implicitHeight + Style.space(10)
        Behavior on border.color { ColorAnimation { duration: Style.duration(150) } }

        RowLayout {
          id: lastRow
          anchors.fill: parent
          anchors.leftMargin: Style.space(8)
          anchors.rightMargin: Style.space(8)
          spacing: Style.space(6)
          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.lastTranscript
            color: Commons.Color.foreground
            opacity: 0.85
            font.family: root.uiFont
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
          }
          Text {
            textFormat: Text.PlainText
            text: root.justCopied ? "\uf00c" : "\uf0c5"
            color: root.justCopied ? Commons.Color.accent : Commons.Color.muted
            font.family: root.uiFont
            font.pixelSize: Style.font.bodySmall
          }
        }
        MouseArea {
          id: lastCopyMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.copyLastTranscript()
        }
      }

      PanelSeparator { visible: root.availableLangs.length > 0; Layout.fillWidth: true }
      PanelSectionHeader { visible: root.availableLangs.length > 0; text: strings.t("activeLang") }

      Repeater {
        model: root.availableLangs
        delegate: PopupMenuRow {
          required property string modelData
          Layout.fillWidth: true
          text: root.langLabel(modelData)
          checked: modelData === root.currentLang
          onTriggered: {
            root.runBin(["set-lang", modelData])
            root.currentLang = modelData
          }
        }
      }

      PanelSeparator { visible: root.installedPacks.length > 0; Layout.fillWidth: true }
      PanelSectionHeader { visible: root.installedPacks.length > 0; text: strings.t("installed") }

      Repeater {
        model: root.installedPacks
        delegate: RowLayout {
          required property string modelData
          Layout.fillWidth: true
          spacing: Style.space(4)
          opacity: root.installingPack && root.activePackName !== modelData ? 0.45 : 1.0
          PopupMenuRow {
            Layout.fillWidth: true
            enabled: !root.installingPack
            text: modelData.toUpperCase()
            checked: modelData === root.activePack
            onTriggered: root.runPackAction("use-pack", modelData)
            PanelToolTip { visible: parent.hovered; text: root.packTooltip(modelData) }
          }
          PopupMenuRow {
            Layout.preferredWidth: Style.space(34)
            enabled: !root.installingPack
            text: "\uf1f8"
            onTriggered: root.runPackAction("remove-lang", modelData)
          }
        }
      }

      PanelSeparator { Layout.fillWidth: true }

      PopupMenuRow {
        visible: root.installedPacks.indexOf(root.recommendedPack) === -1
        Layout.fillWidth: true
        enabled: !root.installingPack
        text: (root.installingPack && root.activePackName === root.recommendedPack ? "\uf110  " : "\uf019  ") + strings.t("recShort") + ": " + root.recommendedPack.toUpperCase()
        onTriggered: root.runPackAction("install-lang", root.recommendedPack)
        PanelToolTip { visible: parent.hovered; text: root.packTooltip(root.recommendedPack) }
      }

      PopupMenuRow {
        visible: root.availableOfficialPacks.length > 0
        Layout.fillWidth: true
        text: root.packsExpanded ? ("\uf077  " + strings.t("hidePacks")) : ("\uf078  " + strings.t("dlPack"))
        onTriggered: {
          root.packsExpanded = !root.packsExpanded
          if (!root.packsExpanded) root.packSearch = ""
        }
      }

      TextField {
        id: packSearchField
        visible: root.packsExpanded && root.availableOfficialPacks.length > 5
        enabled: !root.installingPack
        Layout.fillWidth: true
        implicitHeight: Style.space(28)
        font.family: root.uiFont
        font.pixelSize: Style.font.bodySmall
        color: Commons.Color.foreground
        placeholderText: "\uf002  fr, ja, arabic..."
        placeholderTextColor: root.withAlpha(Commons.Color.muted, 0.75)
        leftPadding: Style.space(8)
        rightPadding: Style.space(8)
        background: Rectangle {
          radius: Style.space(6)
          color: root.withAlpha(Commons.Color.foreground, 0.08)
          border.color: packSearchField.activeFocus ? Commons.Color.accent : root.withAlpha(Commons.Color.foreground, 0.14)
          border.width: 1
        }
        onTextChanged: root.packSearch = text
        Connections {
          target: root
          function onPacksExpandedChanged() {
            if (!root.packsExpanded) packSearchField.text = ""
          }
        }
      }

      ListView {
        id: packList
        visible: root.packsExpanded && root.filteredOfficialPacks.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(Style.space(172), root.filteredOfficialPacks.length * Style.space(26))
        clip: true
        spacing: Style.space(2)
        ScrollBar.vertical: ScrollBar {
          policy: root.filteredOfficialPacks.length > 6 ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded
          width: Style.space(4)
          background: Rectangle { color: root.withAlpha(Commons.Color.foreground, 0.12); radius: Style.space(2) }
          contentItem: Rectangle { radius: Style.space(2); color: Commons.Color.accent; opacity: 0.85 }
        }
        model: root.filteredOfficialPacks
        delegate: PopupMenuRow {
          required property string modelData
          width: packList.width - Style.space(8)
          enabled: !root.installingPack
          opacity: root.installingPack && root.activePackName !== modelData ? 0.45 : 1.0
          text: (root.installingPack && root.activePackName === modelData ? "\uf110  " : "\uf019  ") + modelData.split("-").join(" / ").toUpperCase()
          onTriggered: root.runPackAction("install-lang", modelData)
          PanelToolTip { visible: parent.hovered; text: root.packTooltip(modelData) }
        }
      }

      PanelSeparator { visible: root.whisperState !== "no-model"; Layout.fillWidth: true }

      PopupMenuRow {
        visible: root.whisperState !== "no-model"
        Layout.fillWidth: true
        text: root.whisperState === "offline" ? ("\uf04b  " + strings.t("startD")) : (root.whisperState === "recording" ? ("\uf04d  " + strings.t("stopRec")) : ("\uf130  " + strings.t("dictate")))
        onTriggered: {
          if (root.whisperState === "offline") root.startDaemon()
          else if (root.whisperState === "recording") root.runBin(["stop"])
          else root.runBin(["start"])
          root.close()
        }
      }

      PanelSeparator { Layout.fillWidth: true }

      RowLayout {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Style.space(2)
        spacing: Style.space(6)

        Rectangle {
          radius: Style.space(4)
          color: root.withAlpha(Commons.Color.foreground, 0.08)
          border.color: root.withAlpha(Commons.Color.foreground, 0.16)
          border.width: 1
          implicitWidth: k1.implicitWidth + Style.space(10)
          implicitHeight: k1.implicitHeight + Style.space(4)
          Text { id: k1; anchors.centerIn: parent; textFormat: Text.PlainText; text: "Alt_R / Alt+Space"; color: Commons.Color.accent; font.family: root.uiFont; font.pixelSize: Style.font.caption; font.bold: true }
        }
        Text { textFormat: Text.PlainText; text: strings.t("dictAction"); color: Commons.Color.muted; font.family: root.uiFont; font.pixelSize: Style.font.bodySmall }

        Text { textFormat: Text.PlainText; text: "·"; color: Commons.Color.muted; opacity: 0.6; font.family: root.uiFont; font.pixelSize: Style.font.body; Layout.leftMargin: Style.space(2); Layout.rightMargin: Style.space(2) }

        Rectangle {
          radius: Style.space(4)
          color: root.withAlpha(Commons.Color.foreground, 0.08)
          border.color: root.withAlpha(Commons.Color.foreground, 0.16)
          border.width: 1
          implicitWidth: k2.implicitWidth + Style.space(10)
          implicitHeight: k2.implicitHeight + Style.space(4)
          Text { id: k2; anchors.centerIn: parent; textFormat: Text.PlainText; text: "Esc"; color: Commons.Color.accent; font.family: root.uiFont; font.pixelSize: Style.font.caption; font.bold: true }
        }
        Text { textFormat: Text.PlainText; text: strings.t("escCancel"); color: Commons.Color.muted; font.family: root.uiFont; font.pixelSize: Style.font.bodySmall }
      }
    }
  }

  // Floating audio capsule (Dynamic Island style), bottom-center, only
  // while recording. It never takes keyboard focus.
  PanelWindow {
    id: capsuleWindow
    screen: root.bar ? root.bar.screen : null
    visible: root.isRecording
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "blood-whisper-capsule"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors.bottom: true
    margins.bottom: Style.space(24)
    implicitWidth: (root.isRecording && root.partialText !== "")
      ? Math.min(Style.space(500), Math.max(Style.space(192), Math.ceil(Style.space(146) + partialMeasure.implicitWidth)))
      : Math.max(Style.space(172), Math.ceil(Style.space(140) + elapsedMeasure.implicitWidth))
    Behavior on implicitWidth {
      NumberAnimation { duration: Style.duration(150); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    implicitHeight: Style.space(34)

    Rectangle {
      id: capsule
      anchors.fill: parent
      LayoutMirroring.enabled: Commons.I18n.rightToLeft
      LayoutMirroring.childrenInherit: true
      radius: height / 2
      color: root.withAlpha(Commons.Color.background, 0.92)
      // Keeps the signature red recording border (matches Hyprland); turns amber at 1:45.
      border.color: root.recordingSeconds >= 105
        ? root.withAlpha(root.warningAmber, 0.55 + 0.35 * root.recPulse)
        : root.withAlpha(root.recordingRed, 0.50 + 0.35 * root.recPulse)
      border.width: 1

      Rectangle {
        id: cancelBtn
        anchors.left: parent.left
        anchors.leftMargin: Style.space(5)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(24)
        height: Style.space(24)
        radius: width / 2
        color: cancelMouse.containsMouse ? root.withAlpha(Commons.Color.foreground, 0.20) : root.withAlpha(Commons.Color.foreground, 0.10)
        Text { anchors.centerIn: parent; textFormat: Text.PlainText; text: "\uf00d"; color: root.withAlpha(Commons.Color.foreground, 0.85); font.family: root.uiFont; font.pixelSize: Style.font.caption }
        MouseArea {
          id: cancelMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { root.runBin(["cancel"]); root.audioLevel = 0; root.partialText = "" }
        }
      }

      Row {
        id: waveRow
        anchors.left: cancelBtn.right
        anchors.leftMargin: Style.space(9)
        anchors.verticalCenter: parent.verticalCenter
        height: Style.space(22)
        spacing: 2.5

        Repeater {
          model: 11
          delegate: Rectangle {
            required property int index
            readonly property real profile: Math.sin((index + 1) / 12 * Math.PI)
            readonly property real wobble: 0.72 + 0.28 * Math.sin(index * 0.9 + root.wavePhase)
            y: (parent.height - height) / 2
            width: 2.5
            radius: width / 2
            color: root.recordingSeconds >= 105 ? root.warningAmber : Commons.Color.foreground
            height: Style.space(4) + root.smoothLevel * Style.space(16) * profile * wobble
          }
        }
      }

      Text {
        id: elapsedMeasure
        visible: false
        textFormat: Text.PlainText
        text: root.formatElapsed(root.recordingSeconds)
        font.family: root.uiFont
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        visible: root.partialText === ""
        anchors.left: waveRow.right
        anchors.leftMargin: Style.space(10)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.formatElapsed(root.recordingSeconds)
        color: root.recordingSeconds >= 105 ? root.warningAmber : root.withAlpha(Commons.Color.foreground, 0.78)
        font.family: root.uiFont
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Text {
        id: partialMeasure
        visible: false
        textFormat: Text.PlainText
        text: root.partialText
        font.family: root.uiFont
        font.pixelSize: Style.font.body
      }

      Text {
        visible: root.partialText !== ""
        anchors.left: waveRow.right
        anchors.leftMargin: Style.space(8)
        anchors.right: okBtn.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.partialText
        elide: Text.ElideLeft
        color: Commons.Color.foreground
        font.family: root.uiFont
        font.pixelSize: Style.font.body
      }

      Rectangle {
        id: okBtn
        anchors.right: parent.right
        anchors.rightMargin: Style.space(5)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(24)
        height: Style.space(24)
        radius: width / 2
        color: okMouse.containsMouse ? root.withAlpha(Commons.Color.foreground, 0.85) : Commons.Color.foreground
        Text { anchors.centerIn: parent; textFormat: Text.PlainText; text: "\uf00c"; color: Commons.Color.background; font.family: root.uiFont; font.pixelSize: Style.font.caption }
        MouseArea {
          id: okMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { root.runBin(["stop"]); root.audioLevel = 0; root.partialText = "" }
        }
      }
    }
  }
}