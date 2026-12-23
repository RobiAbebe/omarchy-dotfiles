import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Sidebar: quick capture, a month map, the next few events, and calendar
// visibility. It is the same information at every zoom level, so switching
// views never removes the context you were using.
Item {
  id: root

  property var calendars: []
  property var events: []
  property var today: new Date()
  property var cursorDate: new Date()
  property int weekStart: 1
  property bool use24: true
  property double nowMs: Date.now()

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)
  readonly property var nextEvents: Model.upcomingEvents(events, nowMs, 4)

  signal dateSelected(var date)
  signal dateOpened(var date)
  signal monthShifted(int delta)
  signal eventActivated(var event)
  signal eventEditRequested(var event)
  signal calendarToggled(string id, bool selected)
  signal quickAddRequested()
  signal settingsRequested()

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: width
    contentHeight: content.implicitHeight + Style.space(10)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

    Column {
      id: content
      width: flick.width
      spacing: Style.space(10)

      // ---------------------------------------------------------- quick add
      Rectangle {
        width: parent.width
        height: Style.space(32)
        radius: Math.min(Style.cornerRadius, Style.space(3))
        color: quickMouse.containsMouse ? root.hoverFill : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.035)
        border.width: 1
        border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.11)

        Row {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(9)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(7)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "+"
            color: root.accent
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            font.bold: true
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "QUICK ADD"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            font.bold: true
            font.letterSpacing: 0.6
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "type a phrase"
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        MouseArea {
          id: quickMouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: root.quickAddRequested()
        }
      }

      MiniMonth {
        width: parent.width
        anchor: root.cursorDate
        today: root.today
        cursorDate: root.cursorDate
        events: root.events
        weekStart: root.weekStart
        foreground: root.foreground
        dim: root.dim
        accent: root.accent
        fontFamily: root.fontFamily
        onDateSelected: function(date) { root.dateSelected(date) }
        onDateOpened: function(date) { root.dateOpened(date) }
        onMonthShifted: function(delta) { root.monthShifted(delta) }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ----------------------------------------------------------- up next
      Text {
        width: parent.width
        text: "UP NEXT"
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.letterSpacing: 0.8
      }

      Text {
        visible: root.nextEvents.length === 0
        width: parent.width
        text: "Nothing on the horizon."
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Repeater {
        model: root.nextEvents

        delegate: Rectangle {
          id: nextRow
          required property var modelData
          readonly property var day: Model.startOfDay(Model.dateFromMs(modelData.start_ms))

          width: content.width
          height: Style.space(38)
          radius: Math.min(Style.cornerRadius, Style.space(3))
          color: nextMouse.containsMouse ? root.hoverFill : "transparent"

          Rectangle {
            x: Style.space(2)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(2)
            height: Style.space(24)
            radius: 1
            color: Model.eventColor(nextRow.modelData)
          }

          Column {
            anchors.left: parent.left
            anchors.leftMargin: Style.space(10)
            anchors.right: parent.right
            anchors.rightMargin: Style.space(2)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
              width: parent.width
              text: nextRow.modelData.summary
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
            }

            Text {
              width: parent.width
              text: (Model.relativeDay(nextRow.day, root.today) || Model.daySubtitle(nextRow.day)) +
                    " · " + (nextRow.modelData.all_day ? "All day" : Model.shortEventTime(nextRow.modelData, root.use24))
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }
          }

          MouseArea {
            id: nextMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            onClicked: root.eventActivated(nextRow.modelData)
            onDoubleClicked: root.eventEditRequested(nextRow.modelData)
          }
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ---------------------------------------------------------- calendars
      Row {
        width: parent.width
        spacing: Style.space(4)

        Text {
          text: "CALENDARS"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 0.8
          width: parent.width - gear.width
        }

        Text {
          id: gear
          text: root.calendars.length === 0 ? "" : "edit"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          visible: text !== ""
          MouseArea {
            anchors.fill: parent
            anchors.margins: -Style.space(3)
            onClicked: root.settingsRequested()
          }
        }
      }

      Repeater {
        model: root.calendars

        delegate: Rectangle {
          id: calRow
          required property var modelData

          width: content.width
          height: Style.space(25)
          radius: Math.min(Style.cornerRadius, Style.space(2))
          color: calMouse.containsMouse ? root.hoverFill : "transparent"

          Rectangle {
            id: check
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(12)
            height: Style.space(12)
            radius: Math.min(Style.cornerRadius, Style.space(2))
            border.width: 1
            border.color: calRow.modelData.selected
              ? Model.eventColor({ calendar_color: calRow.modelData.color })
              : Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.65)
            color: calRow.modelData.selected
              ? Qt.rgba(Qt.color(Model.eventColor({ calendar_color: calRow.modelData.color })).r,
                        Qt.color(Model.eventColor({ calendar_color: calRow.modelData.color })).g,
                        Qt.color(Model.eventColor({ calendar_color: calRow.modelData.color })).b, 0.85)
              : "transparent"

            Text {
              anchors.centerIn: parent
              visible: calRow.modelData.selected
              text: "✓"
              color: Commons.Color.background
              font.family: root.fontFamily
              font.pixelSize: Math.max(7, Style.font.caption - 2)
              font.bold: true
            }
          }

          Text {
            anchors.left: check.right
            anchors.leftMargin: Style.space(7)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: calRow.modelData.summary
            color: calRow.modelData.selected ? root.foreground : root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }

          MouseArea {
            id: calMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.calendarToggled(calRow.modelData.id, !calRow.modelData.selected)
          }
        }
      }
    }
  }
}
