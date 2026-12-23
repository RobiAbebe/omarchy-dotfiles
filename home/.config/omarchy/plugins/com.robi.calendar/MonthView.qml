import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Six-week month grid. Days stay legible at every density: the event chips
// shrink to a "+N more" row rather than being clipped without explanation.
Item {
  id: root

  property var events: []
  property var anchor: new Date()
  property var today: new Date()
  property var cursorDate: new Date()
  property int weekStart: 1
  property bool showWeekNumbers: true
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)
  readonly property color selectedFill: Style.selectedFillFor(foreground, accent)
  readonly property color gridLine: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.09)

  signal dateSelected(var date)
  signal dayOpenRequested(var date)
  signal eventActivated(var event)
  signal eventEditRequested(var event)
  signal newEventRequested(var date)

  readonly property var cells: Model.monthGrid(anchor.getFullYear(), anchor.getMonth(), weekStart)
  readonly property var orderedWeekdays: Model.weekdayOrder(weekStart)
  readonly property real gutterWidth: showWeekNumbers ? Style.space(30) : 0
  readonly property real headerHeight: Style.space(27)
  readonly property real rowHeight: Math.max(Style.space(64), (height - headerHeight) / 6)
  readonly property real cellWidth: (width - gutterWidth) / 7

  function chipLimit(cellHeight) {
    return Math.max(1, Math.floor((cellHeight - Style.space(31)) / Style.space(18)))
  }

  Column {
    anchors.fill: parent
    spacing: 0

    // ---------------------------------------------------------- weekday bar
    Row {
      width: parent.width
      height: root.headerHeight

      Item {
        width: root.gutterWidth
        height: parent.height

        Text {
          visible: root.showWeekNumbers
          anchors.centerIn: parent
          text: "W"
          color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.7)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Repeater {
        model: root.orderedWeekdays
        delegate: Item {
          required property string modelData
          required property int index
          width: root.cellWidth
          height: parent.height

          Text {
            anchors.left: parent.left
            anchors.leftMargin: Style.space(9)
            anchors.verticalCenter: parent.verticalCenter
            text: parent.modelData
            color: index >= 5 ? root.dim : Qt.darker(root.foreground, 1.18)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            font.bold: true
            font.letterSpacing: 0.8
          }
        }
      }
    }

    // --------------------------------------------------------------- weeks
    Column {
      width: parent.width
      height: parent.height - root.headerHeight

      Repeater {
        model: 6

        delegate: Row {
          id: weekRow
          required property int index
          width: parent.width
          height: root.rowHeight

          Item {
            width: root.gutterWidth
            height: parent.height

            Text {
              visible: root.showWeekNumbers
              anchors.top: parent.top
              anchors.topMargin: Style.space(5)
              anchors.horizontalCenter: parent.horizontalCenter
              text: root.cells[index * 7] ? root.cells[index * 7].week : ""
              color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.75)
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Repeater {
            model: 7

            delegate: Item {
              id: cell

              required property int index
              readonly property var cellData: root.cells[weekRow.index * 7 + index]
              readonly property var dayEvents: Model.eventsForDay(root.events, cellData.date)
              readonly property bool isToday: Model.sameDay(cellData.date, root.today)
              readonly property bool isCursor: Model.sameDay(cellData.date, root.cursorDate)
              readonly property bool inMonth: cellData.inMonth
              readonly property int limit: root.chipLimit(root.rowHeight)
              readonly property int shown: dayEvents.length > limit ? Math.max(1, limit - 1) : dayEvents.length
              readonly property int hidden: Math.max(0, dayEvents.length - shown)

              width: root.cellWidth
              height: parent.height
              z: isCursor ? 2 : 1

              Rectangle {
                anchors.fill: parent
                color: cellMouse.containsMouse ? root.hoverFill
                  : cell.isCursor ? root.selectedFill
                  : cell.cellData.weekend ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.025)
                  : "transparent"
              }

              Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: root.gridLine
              }

              Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: root.gridLine
              }

              Rectangle {
                visible: cell.isCursor
                anchors.left: parent.left
                anchors.top: parent.top
                width: parent.width
                height: Math.max(1, Style.space(2))
                color: root.accent
              }

              MouseArea {
                id: cellMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                onClicked: root.dateSelected(cell.cellData.date)
                onDoubleClicked: root.newEventRequested(cell.cellData.date)
              }

              // ------------------------------------------------------ date
              Item {
                id: dayHead
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: Style.space(26)

                Rectangle {
                  visible: cell.isToday
                  width: Style.space(21)
                  height: width
                  radius: height / 2
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(7)
                  anchors.verticalCenter: parent.verticalCenter
                  color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.10)
                  border.width: 1
                  border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
                }

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(7)
                  anchors.verticalCenter: parent.verticalCenter
                  width: Style.space(21)
                  horizontalAlignment: Text.AlignHCenter
                  text: cell.cellData.day
                  color: cell.isToday ? root.accent : (cell.inMonth ? root.foreground : Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.55))
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.bold: cell.isToday || cell.isCursor
                }

                Text {
                  visible: cell.cellData.day === 1
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(33)
                  anchors.verticalCenter: parent.verticalCenter
                  text: Model.monthShort(cell.cellData.date)
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
              }

              // ----------------------------------------------------- events
              Column {
                id: chips
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: dayHead.bottom
                anchors.leftMargin: Style.space(4)
                anchors.rightMargin: Style.space(4)
                spacing: Style.space(2)

                Repeater {
                  model: cell.shown

                  delegate: Rectangle {
                    id: chip
                    required property int index
                    readonly property var event: cell.dayEvents[index]

                    width: chips.width
                    height: Style.space(16)
                    radius: Math.min(Style.cornerRadius, Style.space(3))
                    color: {
                      var c = Qt.color(Model.eventColor(event))
                      return Qt.rgba(c.r, c.g, c.b, chipMouse.containsMouse ? 0.26 : 0.15)
                    }

                    Rectangle {
                      width: Math.max(2, Style.space(2))
                      height: parent.height - Style.space(4)
                      anchors.left: parent.left
                      anchors.verticalCenter: parent.verticalCenter
                      radius: width / 2
                      color: Model.eventColor(chip.event)
                    }

                    Text {
                      anchors.left: parent.left
                      anchors.leftMargin: Style.space(6)
                      anchors.right: parent.right
                      anchors.rightMargin: Style.space(3)
                      anchors.verticalCenter: parent.verticalCenter
                      text: {
                        if (chip.event.all_day) return chip.event.summary
                        return Model.shortEventTime(chip.event, root.use24) + "  " + chip.event.summary
                      }
                      color: chip.event.all_day ? root.foreground : Qt.darker(root.foreground, 1.08)
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }

                    MouseArea {
                      id: chipMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      acceptedButtons: Qt.LeftButton
                      onClicked: root.eventActivated(chip.event)
                      onDoubleClicked: root.eventEditRequested(chip.event)
                    }
                  }
                }

                Item {
                  visible: cell.hidden > 0
                  width: chips.width
                  height: Style.space(15)

                  Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(6)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "+" + cell.hidden + " more"
                    color: root.dim
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                  }

                  MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.dayOpenRequested(cell.cellData.date)
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
