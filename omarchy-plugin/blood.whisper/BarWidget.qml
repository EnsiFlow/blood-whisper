import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "blood.whisper"
  readonly property string binPath: Quickshell.env("HOME") + "/.local/bin/blood-whisper"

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

  function t(key) {
    var dict = {
      "ready":      { en: "Ready", fr: "Prêt", de: "Bereit", es: "Listo", it: "Pronto", pt: "Pronto", ru: "Готов", ja: "準備完了" },
      "listening":  { en: "Listening", fr: "En écoute", de: "Hört zu", es: "Escuchando", it: "In ascolto", pt: "Ouvindo", ru: "Слушаю", ja: "録音中" },
      "stopped":    { en: "Stopped", fr: "Arrêté", de: "Gestoppt", es: "Detenido", it: "Fermo", pt: "Parado", ru: "Остановлен", ja: "停止中" },
      "nopack":     { en: "No pack", fr: "Sans pack", de: "Kein Paket", es: "Sin paquete", it: "Nessun pacchetto", pt: "Sem pacote", ru: "Нет пакета", ja: "パックなし" },
      "loading":    { en: "Downloading...", fr: "Téléchargement...", de: "Lädt...", es: "Descargando...", it: "Scaricamento...", pt: "Baixando...", ru: "Загрузка...", ja: "ダウンロード中..." },
      "packError":  { en: "Pack error", fr: "Erreur pack", de: "Paketfehler", es: "Error de paquete", it: "Errore pacchetto", pt: "Erro de pacote", ru: "Ошибка пакета", ja: "パックエラー" },
      "activeLang": { en: "ACTIVE LANGUAGE", fr: "LANGUE ACTIVE", de: "AKTIVE SPRACHE", es: "IDIOMA ACTIVO", it: "LINGUA ATTIVA", pt: "IDIOMA ATIVO", ru: "АКТИВНЫЙ ЯЗЫК", ja: "使用中の言語" },
      "installed":  { en: "INSTALLED PACKS", fr: "PACKS INSTALLÉS", de: "INSTALLIERTE PAKETE", es: "PAQUETES INSTALADOS", it: "PACCHETTI INSTALLATI", pt: "PACOTES INSTALADOS", ru: "УСТАНОВЛЕННЫЕ ПАКЕТЫ", ja: "インストール済み" },
      "recShort":   { en: "Recommended", fr: "Recommandé", de: "Empfohlen", es: "Recomendado", it: "Consigliato", pt: "Recomendado", ru: "Рекомендуемый", ja: "推奨パック" },
      "dlPack":     { en: "Download a pack (38)", fr: "Télécharger un pack (38)", de: "Paket laden (38)", es: "Descargar paquete (38)", it: "Scarica pacchetto (38)", pt: "Baixar pacote (38)", ru: "Скачать пакет (38)", ja: "パックをダウンロード (38)" },
      "hidePacks":  { en: "Official packs (scroll ↕)", fr: "Packs officiels (défiler ↕)", de: "Offizielle Pakete (↕)", es: "Paquetes oficiales (↕)", it: "Pacchetti ufficiali (↕)", pt: "Pacotes oficiais (↕)", ru: "Официальные пакеты (↕)", ja: "公式パック一覧 (↕)" },
      "startD":     { en: "Start daemon", fr: "Démarrer le démon", de: "Dienst starten", es: "Iniciar servicio", it: "Avvia demone", pt: "Iniciar serviço", ru: "Запустить службу", ja: "デーモンを起動" },
      "stopRec":    { en: "Stop recording", fr: "Arrêter l'enregistrement", de: "Aufnahme stoppen", es: "Detener grabación", it: "Ferma registrazione", pt: "Parar gravação", ru: "Остановить запись", ja: "録音を停止" },
      "dictate":    { en: "Dictate now", fr: "Dicter maintenant", de: "Jetzt diktieren", es: "Dictar ahora", it: "Detta ora", pt: "Ditar agora", ru: "Диктовать сейчас", ja: "今すぐ音声入力" },
      "shortcuts":  { en: "SHORTCUTS", fr: "RACCOURCIS", de: "TASTENKÜRZEL", es: "ATAJOS", it: "SCORCIATOIE", pt: "ATALHOS", ru: "КЛАВИШИ", ja: "ショートカット" },
      "holdAlt":    { en: "Hold Right Alt", fr: "Maintenir Alt Droite", de: "Rechte Alt halten", es: "Mantener Alt Der.", it: "Tieni Alt Destro", pt: "Segurar Alt Dir.", ru: "Удерж. прав. Alt", ja: "右Altを長押し" },
      "dictAction": { en: "Dictate", fr: "Dicter", de: "Diktieren", es: "Dictar", it: "Dettare", pt: "Ditar", ru: "Диктовка", ja: "音声入力" },
      "escCancel":  { en: "Cancel", fr: "Annuler", de: "Abbrechen", es: "Cancelar", it: "Annulla", pt: "Cancelar", ru: "Отмена", ja: "キャンセル" }
    }
    var entry = dict[key]
    if (!entry) return key
    return entry[sysLang] || entry["en"]
  }

  function fullLangName(code) {
    var names = {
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
    }
    var item = names[code]
    if (!item) return code.toUpperCase()
    return item[sysLang] || item["en"]
  }

  function packTooltip(packId) {
    var parts = packId.split("-")
    var out = new Array()
    for (var i = 0; i < parts.length; i++) out.push(fullLangName(parts[i]))
    return out.join(", ")
  }

  property string whisperState: "offline"
  property string currentLang: ""
  property var availableLangs: []
  property var installedPacks: []
  property string activePack: ""
  property bool installingPack: false
  property bool packError: false
  property string activePackName: ""
  property bool packsExpanded: false
  property bool panelOpen: false
  readonly property bool isRecording: whisperState === "recording"

  readonly property var allOfficialPacks: [
    "en-es-it-pt", "fr-de", "en-ru-uk", "en-fa", "en-km",
    "nl-sv-no-da-is-af", "pl-cs-sk", "bg-sr-hr-bs-sl-mk",
    "hu-fi-et", "lt-lv", "ro-sq", "tr-az", "ka-hy",
    "kk-ky", "tt-ba", "hi-mr-ur", "gu-bn-pa-si-or-as",
    "ta-te-kn-ml", "id-ms", "th-lo", "ar", "he", "fa",
    "el", "be", "ja", "ko", "zh", "yue", "vi", "uz",
    "tk", "tg", "mn", "my", "am", "bn", "ku"
  ]

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property bool opened: panelOpen
  function refreshAll() {
    if (!langsProc.running) langsProc.running = true
    if (!packsListProc.running) packsListProc.running = true
  }
  function open() {
    panelOpen = true
    refreshAll()
  }
  function close() {
    panelOpen = false
    packsExpanded = false
  }
  function toggle() { panelOpen ? close() : open() }

  function runPackAction(actionCmd, packId) {
    if (installingPack) return
    installingPack = true
    packError = false
    activePackName = packId
    var bin = root.binPath
    var restart = "hyprctl dispatch \"hl.dsp.exec_cmd('" + bin + " daemon')\""
    var action = bin + " " + actionCmd + " " + packId + " && " + bin + " quit"
    packProc.command = ["sh", "-c", "rc=0; " + action + "; rc=$?; sleep 0.3; " + restart + "; exit $rc"]
    packProc.running = true
  }

  function langLabel(code) {
    var nativeNames = {
      "fr": "Français", "de": "Deutsch", "en": "English",
      "es": "Español", "it": "Italiano", "pt": "Português",
      "ru": "Русский", "uk": "Українська", "nl": "Nederlands",
      "sv": "Svenska", "no": "Norsk", "da": "Dansk",
      "pl": "Polski", "cs": "Čeština", "sk": "Slovenčina",
      "ar": "العربية", "he": "עברית", "fa": "فارسی",
      "el": "Ελληνικά", "ja": "日本語", "ko": "한국어",
      "zh": "中文", "vi": "Tiếng Việt", "tr": "Türkçe"
    }
    return (nativeNames[code] || fullLangName(code)) + " (" + code + ")"
  }

  Process {
    id: statusProc
    command: [root.binPath, "status"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          if (obj.status) root.whisperState = obj.status
          root.currentLang = obj.lang || ""
        } catch (e) { root.whisperState = "offline" }
      }
    }
    onExited: function(code) { if (code !== 0) root.whisperState = "offline" }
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
      reloadTimer.start()
    }
  }

  Timer {
    id: reloadTimer
    interval: 1500
    repeat: false
    onTriggered: root.refreshAll()
  }

  Timer {
    interval: 250
    running: true
    repeat: true
    onTriggered: { if (!statusProc.running) statusProc.running = true }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.whisperState === "offline" || root.whisperState === "no-model" ? "\uf131" : "\uf130"
    active: root.isRecording || root.panelOpen
    activeColor: root.isRecording ? "#ff3b30" : Commons.Color.accent
    useActiveColor: true
    tooltipText: root.isRecording
      ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : " + root.t("listening")
      : (root.whisperState === "idle"
          ? "Blood Whisper (" + root.currentLang.toUpperCase() + ")"
          : (root.whisperState === "no-model"
              ? "Blood Whisper : " + root.t("nopack")
              : "Blood Whisper : " + root.t("stopped")))
    onPressed: function(b) {
      if (b === Qt.RightButton && root.bar) {
        if (root.isRecording) root.bar.run(root.binPath + " stop")
        else if (root.whisperState === "idle") root.bar.run(root.binPath + " start")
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
    contentWidth: 285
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
          text: "\uf130  Blood Whisper"
          color: Commons.Color.foreground
          font.pixelSize: 14
          font.bold: true
          Layout.fillWidth: true
          elide: Text.ElideRight
        }
        Text {
          text: root.packError ? root.t("packError") : (root.installingPack ? root.t("loading") : (root.whisperState === "recording" ? root.t("listening") : (root.whisperState === "idle" ? root.t("ready") : (root.whisperState === "no-model" ? root.t("nopack") : root.t("stopped")))))
          color: root.packError || root.whisperState === "recording" ? "#ff3b30" : (root.whisperState === "idle" || root.installingPack ? Commons.Color.accent : Commons.Color.foreground)
          font.pixelSize: 11
          font.bold: true
        }
      }

      PanelSeparator { visible: root.availableLangs.length > 0; Layout.fillWidth: true }
      PanelSectionHeader { visible: root.availableLangs.length > 0; text: root.t("activeLang") }

      Repeater {
        model: root.availableLangs
        delegate: PopupMenuRow {
          required property string modelData
          Layout.fillWidth: true
          text: root.langLabel(modelData)
          checked: modelData === root.currentLang
          onTriggered: {
            if (root.bar) {
              root.bar.run(root.binPath + " set-lang " + modelData)
              root.currentLang = modelData
            }
          }
        }
      }

      PanelSeparator { visible: root.installedPacks.length > 0; Layout.fillWidth: true }
      PanelSectionHeader { visible: root.installedPacks.length > 0; text: root.t("installed") }

      Repeater {
        model: root.installedPacks
        delegate: RowLayout {
          required property string modelData
          Layout.fillWidth: true
          spacing: 4
          PopupMenuRow {
            Layout.fillWidth: true
            text: modelData.toUpperCase()
            checked: modelData === root.activePack
            onTriggered: root.runPackAction("use-pack", modelData)
            PanelToolTip { visible: parent.hovered; text: root.packTooltip(modelData) }
          }
          PopupMenuRow {
            Layout.preferredWidth: 34
            text: "\uf1f8"
            onTriggered: root.runPackAction("remove-lang", modelData)
          }
        }
      }

      PanelSeparator { Layout.fillWidth: true }

      PopupMenuRow {
        visible: root.installedPacks.indexOf(root.recommendedPack) === -1
        Layout.fillWidth: true
        text: "\uf019  " + root.t("recShort") + ": " + root.recommendedPack.toUpperCase()
        onTriggered: root.runPackAction("install-lang", root.recommendedPack)
        PanelToolTip { visible: parent.hovered; text: root.packTooltip(root.recommendedPack) }
      }

      PopupMenuRow {
        Layout.fillWidth: true
        text: root.packsExpanded ? ("\uf077  " + root.t("hidePacks")) : ("\uf078  " + root.t("dlPack"))
        onTriggered: root.packsExpanded = !root.packsExpanded
      }

      ListView {
        id: packList
        visible: root.packsExpanded
        Layout.fillWidth: true
        Layout.preferredHeight: 172
        clip: true
        spacing: 2
        ScrollBar.vertical: ScrollBar {
          policy: ScrollBar.AlwaysOn
          width: 4
          background: Rectangle { color: "#22ffffff"; radius: 2 }
          contentItem: Rectangle { radius: 2; color: Commons.Color.accent; opacity: 0.85 }
        }
        model: root.allOfficialPacks
        delegate: PopupMenuRow {
          required property string modelData
          width: packList.width - 8
          text: (root.installingPack && root.activePackName === modelData ? "\uf110  " : "\uf019  ") + modelData.split("-").join(" / ").toUpperCase()
          onTriggered: root.runPackAction("install-lang", modelData)
          PanelToolTip { visible: parent.hovered; text: root.packTooltip(modelData) }
        }
      }

      PanelSeparator { visible: root.whisperState !== "no-model"; Layout.fillWidth: true }

      PopupMenuRow {
        visible: root.whisperState !== "no-model"
        Layout.fillWidth: true
        text: root.whisperState === "offline" ? ("\uf04b  " + root.t("startD")) : (root.whisperState === "recording" ? ("\uf04d  " + root.t("stopRec")) : ("\uf130  " + root.t("dictate")))
        onTriggered: {
          if (!root.bar) return
          var bin = root.binPath
          if (root.whisperState === "offline") root.bar.run("hyprctl dispatch \"hl.dsp.exec_cmd('" + bin + " daemon')\"")
          else if (root.whisperState === "recording") root.bar.run(bin + " stop")
          else root.bar.run(bin + " start")
          root.close()
        }
      }

      PanelSeparator { Layout.fillWidth: true }

      RowLayout {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Style.space(2)
        spacing: Style.space(6)

        Rectangle {
          radius: 4
          color: "#1affffff"
          border.color: "#2effffff"
          border.width: 1
          implicitWidth: k1.implicitWidth + 10
          implicitHeight: k1.implicitHeight + 4
          Text { id: k1; anchors.centerIn: parent; text: "Right Alt"; color: Commons.Color.accent; font.pixelSize: 10; font.bold: true }
        }
        Text { text: root.t("dictAction"); color: Commons.Color.foreground; opacity: 0.65; font.pixelSize: 11 }

        Text { text: "·"; color: Commons.Color.foreground; opacity: 0.35; font.pixelSize: 12; Layout.leftMargin: 2; Layout.rightMargin: 2 }

        Rectangle {
          radius: 4
          color: "#1affffff"
          border.color: "#2effffff"
          border.width: 1
          implicitWidth: k2.implicitWidth + 10
          implicitHeight: k2.implicitHeight + 4
          Text { id: k2; anchors.centerIn: parent; text: "Esc"; color: Commons.Color.accent; font.pixelSize: 10; font.bold: true }
        }
        Text { text: root.t("escCancel"); color: Commons.Color.foreground; opacity: 0.65; font.pixelSize: 11 }
      }
    }
  }
}
