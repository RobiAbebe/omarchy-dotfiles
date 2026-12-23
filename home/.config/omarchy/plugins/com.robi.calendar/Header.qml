import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Panel masthead: the period being viewed, the four view tabs, navigation,
// search/settings and the primary "new event" action. It deliberately reads
// as one quiet toolbar rather than a stack of cards.
Item {
  id: root

  property string title: ""
  property string subtitle: ""
  property string view: "month"
  property string syncLabel: ""
  property string syncTone: "local"
  property string accountLabel: ""
  property bool loading: false
  property int conflictCount: 0

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  signal previous()
  signal next()
  signal todayRequested()
  signal viewSelected(string view)
  signal searchRequested()
  signal settingsRequested()
  signal newRequested()
  signal conflictsRequested()

  implicitHeight: Style.space(68)

  function toneColor() {
    if (syncTone === "error") return urgent
    if (syncTone === "pending") return accent
    if (syncTone === "ok") return Qt.rgba(accent.r, accent.g, accent.b, 0.9)
    if (syncTone === "busy") return accent
    return dim
  }

  Row {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Style.space(20)
    anchors.rightMargin: Style.space(20)
    spacing: Style.space(14)

    // -------------------------------------------------------------- period
    Column {
      width: Math.max(Style.space(210), Math.min(Style.space(300), parent.width * 0.29))
      spacing: Style.space(2)
      anchors.verticalCenter: parent.verticalCenter

      Text {
        width: parent.width
        text: root.title
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.display
        font.bold: true
        elide: Text.ElideRight
      }

      Row {
        spacing: Style.space(7)
        width: parent.width

        Rectangle {
          width: Style.space(6)
          height: Style.space(6)
          radius: height / 2
          anchors.verticalCenter: parent.verticalCenter
          color: root.toneColor()
        }

        Text {
          text: root.subtitle !== "" ? root.subtitle : root.syncLabel
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
          width: parent.width - Style.space(13)
        }
      }
    }

    // -------------------------------------------------------------- views
    Row {
      spacing: Style.space(2)
      anchors.verticalCenter: parent.verticalCenter

      Repeater {
        model: [
          { key: "month", label: "MONTH" },
          { key: "week", label: "WEEK" },
          { key: "day", label: "DAY" },
          { key: "agenda", label: "AGENDA" }
        ]

        delegate: Button {
          required property var modelData
          text: modelData.label
          selected: root.view === modelData.key
          bordered: false
          foreground: root.foreground
          accent: root.accent
          fontSize: Style.font.caption
          horizontalPadding: Style.space(10)
          verticalPadding: Style.space(6)
          tooltipText: "Show " + modelData.label.toLowerCase() + " view"
          onClicked: root.viewSelected(modelData.key)
        }
      }
    }

    Item { width: 1; height: 1 }

    // ---------------------------------------------------------- navigation
    Row {
      spacing: Style.space(2)
      anchors.verticalCenter: parent.verticalCenter

      Button {
        text: "‹"
        fontSize: Style.font.heading
        horizontalPadding: Style.space(9)
        verticalPadding: Style.space(4)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Previous"
        onClicked: root.previous()
      }

      Button {
        text: "TODAY"
        fontSize: Style.font.caption
        horizontalPadding: Style.space(9)
        verticalPadding: Style.space(7)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Jump to today (t)"
        onClicked: root.todayRequested()
      }

      Button {
        text: "›"
        fontSize: Style.font.heading
        horizontalPadding: Style.space(9)
        verticalPadding: Style.space(4)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Next"
        onClicked: root.next()
      }
    }

    // ------------------------------------------------------ secondary tools
    Row {
      spacing: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter

      Button {
        visible: root.conflictCount > 0
        text: root.conflictCount + (root.conflictCount === 1 ? " CONFLICT" : " CONFLICTS")
        fontSize: Style.font.caption
        horizontalPadding: Style.space(8)
        verticalPadding: Style.space(7)
        foreground: root.urgent
        accent: root.urgent
        bordered: true
        tooltipText: "Review sync conflicts"
        onClicked: root.conflictsRequested()
      }

      Button {
        text: "FIND"
        fontSize: Style.font.caption
        horizontalPadding: Style.space(9)
        verticalPadding: Style.space(7)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Search events (/)"
        onClicked: root.searchRequested()
      }

      Button {
        text: "⚙"
        fontSize: Style.font.subtitle
        horizontalPadding: Style.space(9)
        verticalPadding: Style.space(5)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Calendar settings"
        onClicked: root.settingsRequested()
      }

      Button {
        text: "+ NEW"
        selected: true
        bordered: true
        fontSize: Style.font.caption
        horizontalPadding: Style.space(11)
        verticalPadding: Style.space(7)
        foreground: root.foreground
        accent: root.accent
        tooltipText: "Create an event (n)"
        onClicked: root.newRequested()
      }
    }
  }
}
