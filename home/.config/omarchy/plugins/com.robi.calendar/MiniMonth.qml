import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Sidebar month map: a compact navigation surface, not a second full calendar.
// The selected day, today, and days with events are all readable at a glance.
Item {
  id: root

  property var anchor: new Date()
  property var today: new Date()
  property var cursorDate: new Date()
  property var events: []
  property int weekStart: 1

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)
  readonly property color selectedFill: Style.selectedFillFor(foreground, accent)

  signal dateSelected(var date)
  signal dateOpened(var date)
  signal monthShifted(int delta)

  readonly property var cells: Model.monthGrid(anchor.getFullYear(), anchor.getMonth(), weekStart)
  readonly property var weekdays: Model.weekdayOrder(weekStart)
  readonly property real cellWidth: width / 7
  readonly property real cellHeight: Style.space(23)

  implicitHeight: Style.space(30) + cellHeight * 6 + Style.space(4)

  // -------------------------------------------------------------- month head
  Item {
    id: head
    width: parent.width
    height: Style.space(28)

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: Model.monthTitle(root.anchor)
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }

    Row {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Rectangle {
        width: Style.space(22)
        height: Style.space(22)
        radius: Math.min(Style.cornerRadius, Style.space(2))
        color: prevMouse.containsMouse ? root.hoverFill : "transparent"

        Text {
          anchors.centerIn: parent
          text: "‹"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }

        MouseArea {
          id: prevMouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: root.monthShifted(-1)
        }
      }

      Rectangle {
        width: Style.space(22)
        height: Style.space(22)
        radius: Math.min(Style.cornerRadius, Style.space(2))
        color: nextMouse.containsMouse ? root.hoverFill : "transparent"

        Text {
          anchors.centerIn: parent
          text: "›"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }

        MouseArea {
          id: nextMouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: root.monthShifted(1)
        }
      }
    }
  }

  // ---------------------------------------------------------------- weekdays
  Row {
    y: head.height
    width: parent.width
    height: Style.space(18)

    Repeater {
      model: root.weekdays

      delegate: Text {
        required property string modelData
        width: root.cellWidth
        horizontalAlignment: Text.AlignHCenter
        text: modelData
        color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.8)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }
  }

  // ------------------------------------------------------------------- days
  Column {
    y: head.height + Style.space(18)
    width: parent.width

    Repeater {
      model: 6

      delegate: Row {
        id: weekRow
        required property int index
        width: parent.width
        height: root.cellHeight

        Repeater {
          model: 7

          delegate: Item {
            id: cell
            required property int index
            readonly property var cellData: root.cells[weekRow.index * 7 + index]
            readonly property bool isToday: Model.sameDay(cellData.date, root.today)
            readonly property bool isCursor: Model.sameDay(cellData.date, root.cursorDate)
            readonly property int count: Model.dayEventCount(root.events, cellData.date)

            width: root.cellWidth
            height: root.cellHeight

            Rectangle {
              anchors.centerIn: parent
              width: Math.min(parent.width - 2, root.cellHeight - 1)
              height: width
              radius: height / 2
              color: cell.isCursor ? root.selectedFill
                : cellMouse.containsMouse ? root.hoverFill
                : "transparent"
              border.width: cell.isToday ? 1 : 0
              border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.verticalCenter: parent.verticalCenter
              anchors.verticalCenterOffset: cell.count > 0 ? -1 : 0
              text: cell.cellData.day
              color: cell.isToday ? root.accent
                : cell.cellData.inMonth ? root.foreground
                : Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.45)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: cell.isToday || cell.isCursor
            }

            Rectangle {
              visible: cell.count > 0
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: Style.space(2)
              width: Style.space(3)
              height: width
              radius: width / 2
              color: cell.isCursor ? root.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.65)
            }

            MouseArea {
              id: cellMouse
              anchors.fill: parent
              hoverEnabled: true
              onClicked: root.dateSelected(cell.cellData.date)
              onDoubleClicked: root.dateOpened(cell.cellData.date)
            }
          }
        }
      }
    }
  }
}
