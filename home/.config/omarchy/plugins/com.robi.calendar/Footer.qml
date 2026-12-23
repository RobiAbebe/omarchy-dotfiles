import QtQuick
import qs.Commons
import qs.Commons as Commons

// Quiet bottom strip: sync truth on the left, keyboard vocabulary on the right.
Item {
  id: root

  property string syncLabel: ""
  property string syncTone: "local"
  property string accountLabel: ""
  property string hint: "n new · / search · t today · m w d a views"
  property bool loading: false

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  implicitHeight: Style.space(30)

  function toneColor() {
    if (syncTone === "error") return urgent
    if (syncTone === "pending" || syncTone === "busy") return accent
    if (syncTone === "ok") return Qt.rgba(accent.r, accent.g, accent.b, 0.9)
    return dim
  }

  Rectangle {
    anchors.top: parent.top
    width: parent.width
    height: 1
    color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.09)
  }

  Row {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(20)
    anchors.rightMargin: Style.space(20)
    spacing: Style.space(7)

    Rectangle {
      width: Style.space(5)
      height: width
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      color: root.toneColor()

      SequentialAnimation on opacity {
        running: root.syncTone === "busy"
        loops: Animation.Infinite
        NumberAnimation { to: 0.25; duration: 650; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
      }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.syncLabel
      color: root.syncTone === "error" ? root.urgent : root.dim
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
      width: Math.min(implicitWidth, parent.width * 0.36)
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.accountLabel !== ""
      text: "·"
      color: root.dim
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.accountLabel !== ""
      text: root.accountLabel
      color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.8)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
      width: Math.min(implicitWidth, parent.width * 0.22)
    }

    Item { width: Math.max(1, parent.width - Style.space(560)); height: 1 }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.loading ? "refreshing…" : root.hint
      color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.78)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
    }
  }
}
