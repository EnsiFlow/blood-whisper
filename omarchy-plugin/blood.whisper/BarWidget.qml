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
    { id: "fr-de", label: "Français / Allemand (FR-DE)" },
    { id: "en-es-it-pt", label: "EN / ES / IT / PT" },
    { id: "en-ru-uk", label: "EN / RU / UK" },
    { id: "en-fa", label: "Anglais / Persan (EN-FA)" },
    { id: "en-km", label: "Anglais / Khmer (EN-KM)" },
    { id: "nl-sv-no-da-is-af", label: "NL / SV / NO / DA / IS / AF" },
    { id: "pl-cs-sk", label: "Polonais / Tchèque / Slovaque" },
    { id: "bg-sr-hr-bs-sl-mk", label: "Balkans (BG/SR/HR/BS/SL/MK)" },
    { id: "hu-fi-et", label: "Hongrois / Finnois / Estonien" },
    { id: "lt-lv", label: "Lituanien / Letton (LT-LV)" },
    { id: "ro-sq", label: "Roumain / Albanais (RO-SQ)" },
    { id: "tr-az", label: "Turc / Azéri (TR-AZ)" },
    { id: "ka-hy", label: "Géorgien / Arménien (KA-HY)" },
    { id: "kk-ky", label: "Kazakh / Kirghize (KK-KY)" },
    { id: "tt-ba", label: "Tatar / Bachkir (TT-BA)" },
    { id: "hi-mr-ur", label: "Hindi / Marathi / Ourdou" },
    { id: "gu-bn-pa-si-or-as", label: "Inde Est (GU/BN/PA/SI/OR/AS)" },
    { id: "ta-te-kn-ml", label: "Inde Sud (TA/TE/KN/ML)" },
    { id: "id-ms", label: "Indonésien / Malais (ID-MS)" },
    { id: "th-lo", label: "Thaï / Lao (TH-LO)" },
    { id: "ar", label: "Arabe (AR)" },
    { id: "he", label: "Hébreu (HE)" },
    { id: "fa", label: "Persan (FA)" },
    { id: "el", label: "Grec (EL)" },
    { id: "be", label: "Biélorusse (BE)" },
    { id: "ja", label: "Japonais (JA)" },
    { id: "ko", label: "Coréen (KO)" },
    { id: "zh", label: "Chinois Mandarin (ZH)" },
    { id: "yue", label: "Cantonais (YUE)" },
    { id: "vi", label: "Vietnamien (VI)" },
    { id: "uz", label: "Ouzbek (UZ)" },
    { id: "tk", label: "Turkmène (TK)" },
    { id: "tg", label: "Tadjik (TG)" },
    { id: "mn", label: "Mongol (MN)" },
    { id: "my", label: "Birman (MY)" },
    { id: "am", label: "Amharique (AM)" },
    { id: "bn", label: "Bengali (BN)" },
    { id: "ku", label: "Kurde (KU)" }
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
      "fr": "Français (fr)", "de": "Allemand (de)", "en": "Anglais (en)",
      "es": "Espagnol (es)", "it": "Italien (it)", "pt": "Portugais (pt)",
      "ru": "Russe (ru)", "uk": "Ukrainien (uk)", "nl": "Néerlandais (nl)",
      "sv": "Suédois (sv)", "no": "Norvégien (no)", "da": "Danois (da)",
      "is": "Islandais (is)", "af": "Afrikaans (af)", "pl": "Polonais (pl)",
      "cs": "Tchèque (cs)", "sk": "Slovaque (sk)", "bg": "Bulgare (bg)",
      "sr": "Serbe (sr)", "hr": "Croate (hr)", "bs": "Bosniaque (bs)",
      "sl": "Slovène (sl)", "mk": "Macédonien (mk)", "hu": "Hongrois (hu)",
      "fi": "Finnois (fi)", "et": "Estonien (et)", "lt": "Lituanien (lt)",
      "lv": "Letton (lv)", "ro": "Roumain (ro)", "sq": "Albanais (sq)",
      "tr": "Turc (tr)", "az": "Azéri (az)", "ka": "Géorgien (ka)",
      "hy": "Arménien (hy)", "ar": "Arabe (ar)", "he": "Hébreu (he)",
      "fa": "Persan (fa)", "el": "Grec (el)", "ja": "Japonais (ja)",
      "ko": "Coréen (ko)", "zh": "Chinois (zh)", "yue": "Cantonais (yue)",
      "vi": "Vietnamien (vi)", "hi": "Hindi (hi)", "ur": "Ourdou (ur)"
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
      ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : Enregistrement..."
      : (root.whisperState === "idle"
          ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : Clic pour réglages"
          : (root.whisperState === "no-model"
              ? "Blood Whisper : Aucun pack installé (Clic pour installer)"
              : "Blood Whisper : Démon arrêté"))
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
          text: root.installingPack ? "Chargement..." : (root.whisperState === "recording" ? "En écoute" : (root.whisperState === "idle" ? "Prêt" : (root.whisperState === "no-model" ? "Sans pack" : "Arrêté")))
          color: root.whisperState === "recording" ? "#ff3b30" : (root.whisperState === "idle" || root.installingPack ? Commons.Color.accent : Commons.Color.foreground)
          font.pixelSize: 12
          font.bold: true
        }
      }

      PanelSeparator { visible: root.availableLangs.length > 0; Layout.fillWidth: true }
      PanelSectionHeader { visible: root.availableLangs.length > 0; text: "LANGUE ACTIVE" }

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
      PanelSectionHeader { visible: root.installedPacks.length > 0; text: "PACKS INSTALLÉS" }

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
        Layout.fillWidth: true
        text: (root.packsExpanded ? "\uf077  Packs officiels (défiler ↕)" : "\uf078  Télécharger un pack (38)")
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
        text: root.whisperState === "offline" ? "\uf04b  Démarrer le démon" : (root.whisperState === "recording" ? "\uf04d  Arrêter l'enregistrement" : "\uf130  Dicter maintenant")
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
