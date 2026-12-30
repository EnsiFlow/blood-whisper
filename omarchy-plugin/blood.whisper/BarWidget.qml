import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "blood.whisper"

  readonly property string sysLang: Qt.locale().name.substring(0, 2).toLowerCase()
  readonly property string recommendedPack: {
    if (sysLang === "fr" || sysLang === "de") return "fr-de"
    if (sysLang === "ru" || sysLang === "uk") return "en-ru-uk"
    if (sysLang === "nl" || sysLang === "sv" || sysLang === "no" || sysLang === "da") return "nl-sv-no-da-is-af"
    if (sysLang === "pl" || sysLang === "cs" || sysLang === "sk") return "pl-cs-sk"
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
      "activeLang": { en: "ACTIVE LANGUAGE", fr: "LANGUE ACTIVE", de: "AKTIVE SPRACHE", es: "IDIOMA ACTIVO", it: "LINGUA ATTIVA", pt: "IDIOMA ATIVO", ru: "АКТИВНЫЙ ЯЗЫК", ja: "使用中の言語" },
      "installed":  { en: "INSTALLED PACKS", fr: "PACKS INSTALLÉS", de: "INSTALLIERTE PAKETE", es: "PAQUETES INSTALADOS", it: "PACCHETTI INSTALLATI", pt: "PACOTES INSTALADOS", ru: "УСТАНОВЛЕННЫЕ ПАКЕТЫ", ja: "インストール済み" },
      "installRec": { en: "Install recommended", fr: "Installer pack recommandé", de: "Empfohlenes Paket", es: "Instalar recomendado", it: "Installa consigliato", pt: "Instalar recomendado", ru: "Установить рекомендованный", ja: "推奨パックをインストール" },
      "dlPack":     { en: "Download a pack (38)", fr: "Télécharger un pack (38)", de: "Paket laden (38)", es: "Descargar paquete (38)", it: "Scarica pacchetto (38)", pt: "Baixar pacote (38)", ru: "Скачать пакет (38)", ja: "パックをダウンロード (38)" },
      "hidePacks":  { en: "Official packs (scroll ↕)", fr: "Packs officiels (défiler ↕)", de: "Offizielle Pakete (↕)", es: "Paquetes oficiales (↕)", it: "Pacchetti ufficiali (↕)", pt: "Pacotes oficiais (↕)", ru: "Официальные пакеты (↕)", ja: "公式パック一覧 (↕)" },
      "startD":     { en: "Start daemon", fr: "Démarrer le démon", de: "Dienst starten", es: "Iniciar servicio", it: "Avvia demone", pt: "Iniciar serviço", ru: "Запустить службу", ja: "デーモンを起動" },
      "stopRec":    { en: "Stop recording", fr: "Arrêter l'enregistrement", de: "Aufnahme stoppen", es: "Detener grabación", it: "Ferma registrazione", pt: "Parar gravação", ru: "Остановить запись", ja: "録音を停止" },
      "dictate":    { en: "Dictate now", fr: "Dicter maintenant", de: "Jetzt diktieren", es: "Dictar ahora", it: "Detta ora", pt: "Ditar agora", ru: "Диктовать сейчас", ja: "今すぐ音声入力" }
    }
    var entry = dict[key]
    if (!entry) return key
    return entry[sysLang] || entry["en"]
  }

  property string whisperState: "offline"
  property string currentLang: ""
  property var availableLangs: []
  property var installedPacks: []
  property string activePack: ""
  property bool installingPack: false
  property string activePackName: ""
  property bool packsExpanded: false
  property bool panelOpen: false
  readonly property bool isRecording: whisperState === "recording"

  readonly property var allOfficialPacks: [
    { id: "en-es-it-pt", label: "EN / ES / IT / PT" },
    { id: "fr-de", label: "FR / DE" },
    { id: "en-ru-uk", label: "EN / RU / UK" },
    { id: "en-fa", label: "EN / FA" },
    { id: "en-km", label: "EN / KM" },
    { id: "nl-sv-no-da-is-af", label: "NL / SV / NO / DA / IS / AF" },
    { id: "pl-cs-sk", label: "PL / CS / SK" },
    { id: "bg-sr-hr-bs-sl-mk", label: "BG / SR / HR / BS / SL / MK" },
    { id: "hu-fi-et", label: "HU / FI / ET" },
    { id: "lt-lv", label: "LT / LV" },
    { id: "ro-sq", label: "RO / SQ" },
    { id: "tr-az", label: "TR / AZ" },
    { id: "ka-hy", label: "KA / HY" },
    { id: "kk-ky", label: "KK / KY" },
    { id: "tt-ba", label: "TT / BA" },
    { id: "hi-mr-ur", label: "HI / MR / UR" },
    { id: "gu-bn-pa-si-or-as", label: "GU / BN / PA / SI / OR / AS" },
    { id: "ta-te-kn-ml", label: "TA / TE / KN / ML" },
    { id: "id-ms", label: "ID / MS" },
    { id: "th-lo", label: "TH / LO" },
    { id: "ar", label: "Arabic (AR)" },
    { id: "he", label: "Hebrew (HE)" },
    { id: "fa", label: "Persian (FA)" },
    { id: "el", label: "Greek (EL)" },
    { id: "be", label: "Belarusian (BE)" },
    { id: "ja", label: "Japanese (JA)" },
    { id: "ko", label: "Korean (KO)" },
    { id: "zh", label: "Chinese (ZH)" },
    { id: "yue", label: "Cantonese (YUE)" },
    { id: "vi", label: "Vietnamese (VI)" },
    { id: "uz", label: "Uzbek (UZ)" },
    { id: "tk", label: "Turkmen (TK)" },
    { id: "tg", label: "Tajik (TG)" },
    { id: "mn", label: "Mongolian (MN)" },
    { id: "my", label: "Burmese (MY)" },
    { id: "am", label: "Amharic (AM)" },
    { id: "bn", label: "Bengali (BN)" },
    { id: "ku", label: "Kurdish (KU)" }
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
    activePackName = packId
    var bin = "/home/ensy/.local/bin/blood-whisper"
    var restart = "hyprctl dispatch \"hl.dsp.exec_cmd('" + bin + " daemon')\""
    packProc.command = ["sh", "-c", bin + " " + actionCmd + " " + packId + " && " + bin + " quit ; sleep 0.3 && " + restart]
    packProc.running = true
  }

  function langLabel(code) {
    var map = {
      "fr": "Français (fr)", "de": "Deutsch (de)", "en": "English (en)",
      "es": "Español (es)", "it": "Italiano (it)", "pt": "Português (pt)",
      "ru": "Русский (ru)", "uk": "Українська (uk)", "nl": "Nederlands (nl)",
      "sv": "Svenska (sv)", "no": "Norsk (no)", "da": "Dansk (da)",
      "pl": "Polski (pl)", "cs": "Čeština (cs)", "sk": "Slovenčina (sk)",
      "ar": "العربية (ar)", "he": "עברית (he)", "fa": "فارسی (fa)",
      "el": "Ελληνικά (el)", "ja": "日本語 (ja)", "ko": "한국어 (ko)",
      "zh": "中文 (zh)", "vi": "Tiếng Việt (vi)", "tr": "Türkçe (tr)"
    }
    return map[code] || code.toUpperCase()
  }

  Process {
    id: statusProc
    command: ["/home/ensy/.local/bin/blood-whisper", "status"]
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
    command: ["/home/ensy/.local/bin/blood-whisper", "langs"]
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
    command: ["/home/ensy/.local/bin/blood-whisper", "packs"]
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
    onExited: function() {
      root.installingPack = false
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
        if (root.isRecording) root.bar.run("/home/ensy/.local/bin/blood-whisper stop")
        else if (root.whisperState === "idle") root.bar.run("/home/ensy/.local/bin/blood-whisper start")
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
          text: root.installingPack ? root.t("loading") : (root.whisperState === "recording" ? root.t("listening") : (root.whisperState === "idle" ? root.t("ready") : (root.whisperState === "no-model" ? root.t("nopack") : root.t("stopped"))))
          color: root.whisperState === "recording" ? "#ff3b30" : (root.whisperState === "idle" || root.installingPack ? Commons.Color.accent : Commons.Color.foreground)
          font.pixelSize: 12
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
              root.bar.run("/home/ensy/.local/bin/blood-whisper set-lang " + modelData)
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
        text: "\uf019  " + root.t("installRec") + " (" + root.recommendedPack.toUpperCase() + ")"
        onTriggered: root.runPackAction("install-lang", root.recommendedPack)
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
          required property var modelData
          width: packList.width - 8
          text: (root.installingPack && root.activePackName === modelData.id ? "\uf110  " : "\uf019  ") + modelData.label
          onTriggered: root.runPackAction("install-lang", modelData.id)
        }
      }

      PanelSeparator { visible: root.whisperState !== "no-model"; Layout.fillWidth: true }

      PopupMenuRow {
        visible: root.whisperState !== "no-model"
        Layout.fillWidth: true
        text: root.whisperState === "offline" ? ("\uf04b  " + root.t("startD")) : (root.whisperState === "recording" ? ("\uf04d  " + root.t("stopRec")) : ("\uf130  " + root.t("dictate")))
        onTriggered: {
          if (!root.bar) return
          var bin = "/home/ensy/.local/bin/blood-whisper"
          if (root.whisperState === "offline") root.bar.run("hyprctl dispatch \"hl.dsp.exec_cmd('" + bin + " daemon')\"")
          else if (root.whisperState === "recording") root.bar.run(bin + " stop")
          else root.bar.run(bin + " start")
          root.close()
        }
      }
    }
  }
}
