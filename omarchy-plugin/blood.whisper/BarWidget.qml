import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "blood.whisper"

  property string whisperState: "offline"
  property string currentLang: "fr"
  property var availableLangs: ["fr", "de"]
  property bool panelOpen: false
  readonly property bool isRecording: whisperState === "recording"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property bool opened: panelOpen
  function open() {
    panelOpen = true
    if (!langsProc.running) langsProc.running = true
  }
  function close() { panelOpen = false }
  function toggle() { panelOpen ? close() : open() }

  Process {
    id: statusProc
    command: ["/home/ensy/.local/bin/blood-whisper", "status"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          if (obj.status) root.whisperState = obj.status
          if (obj.lang) root.currentLang = obj.lang
        } catch (e) {
          root.whisperState = "offline"
        }
      }
    }
    onExited: function(code) {
      if (code !== 0) root.whisperState = "offline"
    }
  }

  Process {
    id: langsProc
    command: ["/home/ensy/.local/bin/blood-whisper", "langs"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var obj = JSON.parse(this.text.trim())
          if (obj.current) root.currentLang = obj.current
          if (obj.available && obj.available.length > 0) root.availableLangs = obj.available
        } catch (e) {}
      }
    }
  }

  Timer {
    interval: 250
    running: true
    repeat: true
    onTriggered: {
      if (!statusProc.running) statusProc.running = true
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.whisperState === "offline" ? "\uf131" : "\uf130"
    active: root.isRecording || root.panelOpen
    activeColor: root.isRecording ? "#ff3b30" : Commons.Color.accent
    useActiveColor: true
    tooltipText: root.isRecording
      ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : Enregistrement..."
      : (root.whisperState === "idle"
          ? "Blood Whisper (" + root.currentLang.toUpperCase() + ") : Clic pour réglages"
          : "Blood Whisper : Démon arrêté (Clic pour démarrer)")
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
    contentWidth: 250
    contentHeight: contentCol.implicitHeight + Style.space(26)
    onOpenChanged: {
      if (!open && root.panelOpen) root.panelOpen = false
    }

    ColumnLayout {
      id: contentCol
      anchors.left: parent.left
      anchors.right: parent.right
      spacing: Style.space(8)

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
          text: root.whisperState === "recording" ? "En écoute" : (root.whisperState === "idle" ? "Prêt" : "Arrêté")
          color: root.whisperState === "recording" ? "#ff3b30" : (root.whisperState === "idle" ? Commons.Color.accent : Commons.Color.foreground)
          font.pixelSize: 12
          font.bold: true
        }
      }

      PanelSeparator {
        Layout.fillWidth: true
      }

      PanelSectionHeader {
        text: "LANGUE DE DICTÉE"
      }

      Repeater {
        model: root.availableLangs
        delegate: PopupMenuRow {
          required property string modelData
          Layout.fillWidth: true
          text: modelData === "fr" ? "Français (fr)" : (modelData === "de" ? "Allemand (de)" : modelData.toUpperCase())
          checked: modelData === root.currentLang
          onTriggered: {
            if (root.bar) {
              root.bar.run("/home/ensy/.local/bin/blood-whisper set-lang " + modelData)
              root.currentLang = modelData
            }
          }
        }
      }

      PanelSeparator {
        Layout.fillWidth: true
      }

      PopupMenuRow {
        Layout.fillWidth: true
        text: root.whisperState === "offline" ? "\uf04b  Démarrer le démon" : (root.whisperState === "recording" ? "\uf04d  Arrêter l'enregistrement" : "\uf130  Dicter maintenant")
        onTriggered: {
          if (!root.bar) return
          if (root.whisperState === "offline") root.bar.run("hyprctl dispatch \"hl.dsp.exec_cmd('/home/ensy/.local/bin/blood-whisper daemon')\"")
          else if (root.whisperState === "recording") root.bar.run("/home/ensy/.local/bin/blood-whisper stop")
          else root.bar.run("/home/ensy/.local/bin/blood-whisper start")
          root.close()
        }
      }
    }
  }
}
