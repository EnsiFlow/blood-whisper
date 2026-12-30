import QtQuick
import Quickshell.Io
import qs.Ui
import qs.Commons

BarWidget {
  id: root
  moduleName: "blood.whisper"

  property string whisperState: "offline"
  readonly property bool isRecording: whisperState === "recording"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: statusProc
    command: ["/home/ensy/.local/bin/blood-whisper", "status"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        var out = this.text.trim()
        if (out.indexOf("recording") !== -1) root.whisperState = "recording"
        else if (out.indexOf("idle") !== -1) root.whisperState = "idle"
        else root.whisperState = "offline"
      }
    }
    onExited: function(code) {
      if (code !== 0) root.whisperState = "offline"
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
    active: root.isRecording
    activeColor: "#ff3b30"
    useActiveColor: true
    tooltipText: root.isRecording
      ? "Blood Whisper : Enregistrement en cours..."
      : (root.whisperState === "idle"
          ? "Blood Whisper : Prêt (Maintenir Alt Droite)"
          : "Blood Whisper : Démon arrêté")
    onPressed: function() {
      if (!root.bar) return
      if (root.isRecording) {
        root.bar.run("/home/ensy/.local/bin/blood-whisper stop")
      } else if (root.whisperState === "idle") {
        root.bar.run("/home/ensy/.local/bin/blood-whisper start")
      } else {
        root.bar.run("uwsm app -- /home/ensy/.local/bin/blood-whisper daemon")
      }
    }
  }
}
