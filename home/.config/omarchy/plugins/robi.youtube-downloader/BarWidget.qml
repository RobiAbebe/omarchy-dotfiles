import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "robi.youtube-downloader"
  ipcTarget: "robi.youtube-downloader"

  property string mode: "video"
  property string choice: "1080p"
  property string state: "idle"
  property string title: "Ready for a YouTube link"
  property string progress: ""
  property string detail: ""
  property int queued: 0
  property var history: []
  readonly property real progressFraction: {
    var match = /([0-9]+(?:\.[0-9]+)?)%/.exec(root.progress)
    return match ? Math.max(0, Math.min(1, Number(match[1]) / 100)) : 0
  }
  readonly property string progressLabel: root.progress ? root.progress.replace(/\s/g, "") : "…"

  function open() {
    root.controller.show()
    root.refresh()
    if (!clipboardProc.running) clipboardProc.running = true
    Qt.callLater(function() { urlField.forceActiveFocus() })
  }
  function close() { root.controller.hide() }
  function toggle() { root.opened ? root.close() : root.open() }
  function switchPanel(direction) {
    return root.bar && root.bar.switchPanelFrom ? root.bar.switchPanelFrom(root, direction) : false
  }
  function selectMode(next) {
    root.mode = next
    if (next === "video" && (root.choice === "mp3" || root.choice === "m4a")) root.choice = "1080p"
    if (next === "audio" && (root.choice !== "mp3" && root.choice !== "m4a")) root.choice = "mp3"
  }
  function enqueue() {
    var link = String(urlField.text).trim()
    if (link === "") { message.text = "Paste a YouTube link first."; return }
    launchProc.command = ["/home/robi/.local/bin/omarchy-youtube-download", "enqueue", root.mode, root.choice, link]
    launchProc.running = true
    message.text = "Added to the download queue."
    urlField.text = ""
    refreshTimer.restart()
  }
  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }
  function parseStatus(text) {
    var rows = String(text).split("\n")
    var entries = []
    for (var i = 0; i < rows.length; i++) {
      var p = rows[i].split("\t")
      if (p[0] === "downloading" || p[0] === "idle" || p[0] === "failed") {
        root.state = p[0]; root.title = p[1] || "Ready for a YouTube link"; root.progress = p[2] || ""; root.detail = p[3] || ""
      } else if (p[0] === "queue") root.queued = Number(p[1]) || 0
      else if (p[0] === "history") entries.push({ result: p[1], title: p[2], stamp: p[3] })
    }
    root.history = entries
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Timer { id: refreshTimer; interval: 1000; repeat: true; running: root.opened; onTriggered: root.refresh() }
  Process {
    id: clipboardProc
    command: ["wl-paste", "-n"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: {
      var clip = String(text).trim()
      if (/^https:\/\/(www\.)?(youtube\.com|youtu\.be|music\.youtube\.com)\//.test(clip)) urlField.text = clip
    }}
  }
  Process {
    id: statusProc
    command: ["/home/robi/.local/bin/omarchy-youtube-download", "status"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.parseStatus(text) }
  }
  Process { id: launchProc; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.refresh() } }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Phosphor Duotone YouTube mark (duotone secondary fill + primary outline)
    text: ""
    slotSize: root.state === "downloading" ? Style.space(68) : Style.bar.iconSlot
    opticalSize: root.state === "downloading" ? Style.space(62) : Style.bar.iconCanvas
    tooltipText: root.state === "downloading" ? "YouTube download: " + root.progress : "YouTube Downloader"
    onPressed: function(b) { if (b === Qt.LeftButton) root.toggle() }

    iconComponent: Component {
      Item {
        anchors.fill: parent

        Item {
          id: youtubeMark
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: root.state === "downloading" ? parent.left : undefined
          anchors.horizontalCenter: root.state === "downloading" ? undefined : parent.horizontalCenter
          width: iconOutline.implicitWidth
          height: iconOutline.implicitHeight

          // Duotone fill layer
          Text {
            id: iconFill
            anchors.centerIn: parent
            text: "\ue4fc"
            color: root.state === "downloading" ? root.barForeground : "#ff0033"
            opacity: 0.35
            font.family: "Phosphor-Duotone"
            font.pixelSize: root.state === "downloading" ? Style.font.iconLarge : Style.font.icon
          }

          // Duotone outline/stroke layer
          Text {
            id: iconOutline
            anchors.centerIn: parent
            text: "\ue4fd"
            color: root.state === "downloading" ? root.barForeground : "#ff0033"
            opacity: 1.0
            font.family: "Phosphor-Duotone"
            font.pixelSize: root.state === "downloading" ? Style.font.iconLarge : Style.font.icon
          }
        }

        Item {
          visible: root.state === "downloading"
          anchors.left: youtubeMark.right
          anchors.leftMargin: Style.space(5)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          height: Style.space(16)

          Text {
            id: percent
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.progressLabel
            color: root.barForeground
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }

          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 3
            radius: 2
            color: Qt.rgba(root.barForeground.r, root.barForeground.g, root.barForeground.b, 0.22)

            Rectangle {
              width: parent.width * root.progressFraction
              height: parent.height
              radius: parent.radius
              color: "#ff0033"
            }
          }
        }
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: panel.fittedContentWidth(Style.space(390))
    contentHeight: panel.fittedContentHeight(content.implicitHeight, Style.space(540))

    Column {
      id: content
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      spacing: Style.space(10)

      Item {
        width: parent.width; height: heading.implicitHeight
        PanelSectionHeader { id: heading; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: "YOUTUBE DOWNLOADER"; foreground: root.barForeground; fontFamily: root.bar ? root.bar.fontFamily : Style.font.family }
        PanelActionButton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; iconText: "󰉍"; fontFamily: "Phosphor"; foreground: root.barForeground; tooltipText: "Open YouTube download folder"; onClicked: Quickshell.execDetached(["/home/robi/.local/bin/omarchy-youtube-download", "open-folder"]) }
      }

      TextField {
        id: urlField
        width: parent.width
        placeholderText: "YouTube link — clipboard is filled automatically"
        selectByMouse: true
        onAccepted: root.enqueue()
      }

      Row {
        spacing: Style.space(8)
        Button { text: root.mode === "video" ? "● Video" : "Video"; onClicked: root.selectMode("video") }
        Button { text: root.mode === "audio" ? "● Audio" : "Audio"; onClicked: root.selectMode("audio") }
        ComboBox {
          id: qualityPicker
          model: root.mode === "video" ? ["1080p", "720p", "480p", "Best available"] : ["MP3", "M4A"]
          currentIndex: root.mode === "video" ? (["1080p", "720p", "480p", "best"].indexOf(root.choice)) : (root.choice === "m4a" ? 1 : 0)
          onActivated: {
            if (root.mode === "video") root.choice = ["1080p", "720p", "480p", "best"][currentIndex]
            else root.choice = currentIndex === 1 ? "m4a" : "mp3"
          }
        }
        Button { text: "Download"; enabled: !launchProc.running; onClicked: root.enqueue() }
      }

      Text { id: message; width: parent.width; visible: text !== ""; color: root.barForeground; opacity: 0.7; font.pixelSize: Style.font.caption; elide: Text.ElideRight }
      PanelSeparator { width: parent.width; foreground: root.barForeground }

      Column {
        width: parent.width; spacing: Style.space(3)
        Text { text: root.state === "downloading" ? "DOWNLOADING" : (root.state === "failed" ? "DOWNLOAD FAILED" : "QUEUE"); color: root.barForeground; font.family: root.bar ? root.bar.fontFamily : Style.font.family; font.pixelSize: Style.font.caption; font.bold: true }
        Text { width: parent.width; text: root.title; color: root.barForeground; font.family: root.bar ? root.bar.fontFamily : Style.font.family; font.pixelSize: Style.font.body; elide: Text.ElideRight }
        Text { width: parent.width; text: root.progress + (root.detail ? (root.progress ? "  ·  " : "") + root.detail : "") + (root.queued > 0 ? "  ·  " + root.queued + " waiting" : ""); color: Qt.darker(root.barForeground, 1.45); font.pixelSize: Style.font.bodySmall; elide: Text.ElideRight }
      }

      Column {
        width: parent.width; visible: root.history.length > 0; spacing: Style.space(5)
        PanelSeparator { width: parent.width; foreground: root.barForeground }
        Text { text: "RECENT"; color: root.barForeground; font.pixelSize: Style.font.caption; font.bold: true }
        Repeater {
          model: root.history
          delegate: Text {
            required property var modelData
            width: parent.width
            text: (modelData.result === "done" ? "✓ " : "× ") + modelData.title + "  ·  " + modelData.stamp
            color: modelData.result === "done" ? root.barForeground : Color.urgent
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
          }
        }
      }
    }
  }
}
