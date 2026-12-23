import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// One-line natural-language capture. The daemon parses the phrase locally and
// the preview shows exactly what will be created before Enter commits it.
Item {
  id: root

  property var api: null
  property bool opened: false
  property string seed: ""
  property int seedRevision: 0
  property string defaultCalendarId: "local"
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  property var parsed: null
  property bool parsing: false
  property bool saving: false
  property string errorText: ""

  signal created(var event)
  signal closeRequested()

  height: opened ? Style.space(50) : 0
  visible: opened || height > 0
  clip: true

  function begin() {
    errorText = ""
    parsed = null
    if (seed !== "") input.text = seed
    Qt.callLater(function() { input.forceActiveFocus() })
  }

  function scheduleParse() {
    parseTimer.restart()
  }

  function parseNow() {
    var text = String(input.text || "").trim()
    errorText = ""
    if (text === "") {
      parsed = null
      parsing = false
      return
    }
    parsing = true
    var rev = seedRevision
    api.request("parse", { text: text }, function(err, result) {
      if (rev !== root.seedRevision) return
      root.parsing = false
      if (err) {
        root.parsed = null
        root.errorText = err.message
        return
      }
      root.parsed = result
    })
  }

  function submit() {
    if (saving) return
    var text = String(input.text || "").trim()
    if (text === "") return
    saving = true
    errorText = ""
    api.request("events.create", {
      natural_language: text,
      calendar_id: root.defaultCalendarId
    }, function(err, result) {
      root.saving = false
      if (err) {
        root.errorText = err.message
        return
      }
      input.text = ""
      root.parsed = null
      root.created(result)
    })
  }

  function previewText() {
    if (errorText !== "") return errorText
    if (parsing) return "Reading…"
    if (!parsed) return ""
    if (!parsed.ok) return String(parsed.error || "Keep typing a date or time")
    var when = parsed.all_day
      ? parsed.start
      : Model.whenText({ all_day: false, start_wall: parsed.start }, use24)
    return parsed.title + "  ·  " + when
  }

  onOpenedChanged: if (opened) begin()
  onSeedRevisionChanged: if (opened) {
    input.text = seed
    input.forceActiveFocus()
    scheduleParse()
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.035)
    border.width: 1
    border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.10)
  }

  Row {
    anchors.fill: parent
    anchors.leftMargin: Style.space(20)
    anchors.rightMargin: Style.space(20)
    anchors.topMargin: Style.space(6)
    anchors.bottomMargin: Style.space(6)
    spacing: Style.space(10)

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: "QUICK ADD"
      color: root.dim
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      font.letterSpacing: 0.7
    }

    TextField {
      id: input
      width: Math.min(Style.space(430), parent.width * 0.48)
      height: parent.height
      verticalPadding: Style.space(5)
      foreground: root.foreground
      accent: root.accent
      font.family: root.fontFamily
      placeholderText: "Lunch with Ana tomorrow at 12:30"
      onTextChanged: root.scheduleParse()
      onAccepted: root.submit()
      Keys.onEscapePressed: root.closeRequested()
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - input.width - closeBtn.width - Style.space(90)
      text: root.previewText()
      color: root.errorText !== "" ? root.urgent : root.dim
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
    }

    Button {
      id: closeBtn
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.saving
      text: "×"
      fontSize: Style.font.subtitle
      horizontalPadding: Style.space(8)
      verticalPadding: Style.space(3)
      foreground: root.dim
      accent: root.accent
      tooltipText: "Close quick add (esc)"
      onClicked: root.closeRequested()
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.saving
      text: "Saving…"
      color: root.accent
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
  }

  Timer {
    id: parseTimer
    interval: 260
    repeat: false
    onTriggered: root.parseNow()
  }
}
