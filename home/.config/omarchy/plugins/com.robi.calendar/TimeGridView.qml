import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Shared week/day time grid. Day view is simply this component with one
// column, which keeps all the hour-line, overlap and now-line behaviour in a
// single place instead of two near-identical views.
Item {
  id: root

  property var days: []
  property var events: []
  property var today: new Date()
  property var cursorDate: new Date()
  property double nowMs: Date.now()
  property bool use24: true
  property int weekStart: 1
  property bool showWeekNumbers: false
  property bool singleDay: false

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color gridLine: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.08)
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)
  readonly property color selectedFill: Style.selectedFillFor(foreground, accent)
  readonly property real hourHeight: Style.space(46)
  readonly property real gutterWidth: Style.space(52)
  readonly property real headerHeight: Style.space(43)
  readonly property real allDayHeight: Style.space(29)
  readonly property real columnWidth: Math.max(1, (width - gutterWidth) / Math.max(1, days.length))

  signal dateSelected(var date)
  signal dayOpenRequested(var date)
  signal eventActivated(var event)
  signal eventEditRequested(var event)
  signal newEventRequested(var date, int minutes)

  function allDayFor(day) {
    var out = []
    var list = Model.eventsForDay(events, day)
    for (var i = 0; i < list.length; i++) if (list[i].all_day) out.push(list[i])
    return out
  }

  function timedFor(day) {
    var out = []
    var list = Model.eventsForDay(events, day)
    for (var i = 0; i < list.length; i++) if (!list[i].all_day) out.push(list[i])
    return Model.layoutDayEvents(out)
  }

  function minutesAt(y) {
    var raw = Math.floor((y / hourHeight) * 60 / 15) * 15
    return Math.max(0, Math.min(23 * 60 + 45, raw))
  }

  Column {
    anchors.fill: parent

    // ---------------------------------------------------------- day headers
    Row {
      width: parent.width
      height: root.headerHeight

      Item {
        width: root.gutterWidth
        height: parent.height

        Text {
          visible: root.showWeekNumbers && root.days.length > 0
          anchors.left: parent.left
          anchors.leftMargin: Style.space(7)
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Style.space(5)
          text: "W" + (root.days[0] ? root.days[0].week : "")
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Repeater {
        model: root.days

        delegate: Item {
          id: dayHeader
          required property var modelData
          required property int index
          readonly property bool isToday: Model.sameDay(modelData.date, root.today)
          readonly property bool isCursor: Model.sameDay(modelData.date, root.cursorDate)

          width: root.columnWidth
          height: parent.height

          Rectangle {
            anchors.fill: parent
            color: headerMouse.containsMouse ? root.hoverFill
              : dayHeader.isCursor ? root.selectedFill : "transparent"
          }

          Column {
            anchors.centerIn: parent
            spacing: Style.space(1)

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: root.singleDay ? Model.weekdayLong(dayHeader.modelData.date)
                                   : Model.weekdayShort(dayHeader.modelData.date)
              color: dayHeader.isToday ? root.accent : root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 0.6
            }

            Row {
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: Style.space(5)

              Text {
                text: dayHeader.modelData.date.getDate()
                color: dayHeader.isToday ? root.accent : root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.heading
                font.bold: dayHeader.isToday || dayHeader.isCursor
              }

              Text {
                visible: root.singleDay
                anchors.verticalCenter: parent.verticalCenter
                text: Model.monthTitle(dayHeader.modelData.date)
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }

          Rectangle {
            visible: dayHeader.isCursor
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width - Style.space(12), Style.space(46))
            height: 2
            radius: 1
            color: root.accent
          }

          MouseArea {
            id: headerMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            onClicked: root.dateSelected(dayHeader.modelData.date)
            onDoubleClicked: root.dayOpenRequested(dayHeader.modelData.date)
          }
        }
      }
    }

    // ----------------------------------------------------------- all-day row
    Row {
      width: parent.width
      height: root.allDayHeight

      Item {
        width: root.gutterWidth
        height: parent.height

        Text {
          anchors.right: parent.right
          anchors.rightMargin: Style.space(7)
          anchors.verticalCenter: parent.verticalCenter
          text: "ALL DAY"
          color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.72)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Repeater {
        model: root.days

        delegate: Item {
          id: allDayCell
          required property var modelData
          readonly property var items: root.allDayFor(modelData.date)

          width: root.columnWidth
          height: parent.height

          Rectangle {
            anchors.fill: parent
            color: root.gridLine
            opacity: 0.45
          }

          Rectangle {
            visible: allDayCell.items.length > 0
            anchors.fill: parent
            anchors.margins: Style.space(2)
            radius: Math.min(Style.cornerRadius, Style.space(2))
            color: {
              var c = Qt.color(Model.eventColor(allDayCell.items[0]))
              return Qt.rgba(c.r, c.g, c.b, allDayMouse.containsMouse ? 0.28 : 0.17)
            }

            Rectangle {
              width: 2
              height: parent.height - 6
              anchors.left: parent.left
              anchors.leftMargin: 3
              anchors.verticalCenter: parent.verticalCenter
              radius: 1
              color: allDayCell.items.length > 0 ? Model.eventColor(allDayCell.items[0]) : "transparent"
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(8)
              anchors.right: parent.right
              anchors.rightMargin: Style.space(4)
              anchors.verticalCenter: parent.verticalCenter
              text: {
                if (allDayCell.items.length === 0) return ""
                var first = allDayCell.items[0].summary
                return allDayCell.items.length > 1 ? first + "  +" + (allDayCell.items.length - 1) : first
              }
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }

            MouseArea {
              id: allDayMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton
              onClicked: {
                if (allDayCell.items.length === 1) root.eventActivated(allDayCell.items[0])
                else root.dayOpenRequested(allDayCell.modelData.date)
              }
              onDoubleClicked: {
                if (allDayCell.items.length === 1) root.eventEditRequested(allDayCell.items[0])
                else root.dayOpenRequested(allDayCell.modelData.date)
              }
            }
          }
        }
      }
    }

    // ------------------------------------------------------------ time grid
    Flickable {
      id: grid
      width: parent.width
      height: parent.height - root.headerHeight - root.allDayHeight
      contentWidth: width
      contentHeight: root.hourHeight * 24
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

      Item {
        width: grid.width
        height: grid.contentHeight

        // Hour labels.
        Repeater {
          model: 24

          delegate: Text {
            required property int index
            x: 0
            y: index * root.hourHeight - height / 2
            width: root.gutterWidth - Style.space(8)
            horizontalAlignment: Text.AlignRight
            text: index === 0 ? "" : Model.timeText(index * 60, root.use24)
            color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.78)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        // Hour rules.
        Repeater {
          model: 25

          delegate: Rectangle {
            required property int index
            x: root.gutterWidth
            y: index * root.hourHeight
            width: parent.width - root.gutterWidth
            height: 1
            color: index % 6 === 0
              ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.16)
              : root.gridLine
          }
        }

        Row {
          x: root.gutterWidth
          width: parent.width - root.gutterWidth
          height: parent.height

          Repeater {
            model: root.days

            delegate: Item {
              id: dayColumn
              required property var modelData
              required property int index
              readonly property var laidOut: root.timedFor(modelData.date)
              readonly property bool isToday: Model.sameDay(modelData.date, root.today)
              readonly property bool isCursor: Model.sameDay(modelData.date, root.cursorDate)
              readonly property color dayFill: isToday
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.025)
                : (isCursor ? root.selectedFill : "transparent")

              width: root.columnWidth
              height: parent.height

              Rectangle {
                anchors.fill: parent
                color: dayColumn.dayFill
              }

              Rectangle {
                anchors.right: parent.right
                width: 1
                height: parent.height
                color: root.gridLine
              }

              MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onClicked: root.dateSelected(dayColumn.modelData.date)
                onDoubleClicked: function(mouse) {
                  root.dateSelected(dayColumn.modelData.date)
                  root.newEventRequested(dayColumn.modelData.date, root.minutesAt(mouse.y))
                }
              }

              // Events. The overlap layout returns the column and column count
              // for each event, so side-by-side blocks stay side by side.
              Repeater {
                model: dayColumn.laidOut

                delegate: Rectangle {
                  id: block
                  required property var modelData

                  readonly property int columns: Math.max(1, Number(modelData._columns) || 1)
                  readonly property int column: Math.max(0, Number(modelData._column) || 0)
                  readonly property real gap: Style.space(2)

                  x: column * (dayColumn.width / columns) + gap
                  width: dayColumn.width / columns - gap * 2
                  y: Model.eventTop(modelData, root.hourHeight)
                  height: Math.max(Style.space(17), Model.eventHeight(modelData, root.hourHeight) - gap)
                  radius: Math.min(Style.cornerRadius, Style.space(3))
                  color: {
                    var c = Qt.color(Model.eventColor(modelData))
                    return Qt.rgba(c.r, c.g, c.b, eventMouse.containsMouse ? 0.30 : 0.20)
                  }
                  clip: true
                  z: eventMouse.containsMouse ? 5 : 2

                  Rectangle {
                    width: 2
                    height: parent.height - 4
                    anchors.left: parent.left
                    anchors.leftMargin: 1
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 1
                    color: Model.eventColor(block.modelData)
                  }

                  Column {
                    anchors.fill: parent
                    anchors.leftMargin: Style.space(7)
                    anchors.rightMargin: Style.space(3)
                    anchors.topMargin: Style.space(2)
                    spacing: 0

                    Text {
                      width: parent.width
                      text: block.modelData.summary
                      color: root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      font.bold: true
                      elide: Text.ElideRight
                    }

                    Text {
                      width: parent.width
                      visible: block.height > Style.space(27)
                      text: {
                        if (block.modelData.all_day) return "All day"
                        return Model.eventTimeText(block.modelData, root.use24)
                      }
                      color: root.dim
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }
                  }

                  MouseArea {
                    id: eventMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.eventActivated(block.modelData)
                    onDoubleClicked: root.eventEditRequested(block.modelData)
                  }
                }
              }

              // Current-time rule, only on today.
              Item {
                visible: dayColumn.isToday
                x: 0
                width: dayColumn.width
                y: Math.max(0, Math.min(parent.height - 2, (root.nowMs - Model.startOfDay(dayColumn.modelData.date).getTime()) / 3600000 * root.hourHeight))
                height: Style.space(9)

                Rectangle {
                  anchors.verticalCenter: parent.verticalCenter
                  x: 0
                  width: parent.width
                  height: 1
                  color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.85)
                }

                Rectangle {
                  anchors.verticalCenter: parent.verticalCenter
                  x: -3
                  width: Style.space(6)
                  height: width
                  radius: width / 2
                  color: root.urgent
                }
              }
            }
          }
        }
      }
    }
  }

  Component.onCompleted: Qt.callLater(function() {
    var hour = Math.max(0, new Date().getHours() - 1)
    grid.contentY = Math.max(0, Math.min(grid.contentHeight - grid.height,
                                          hour * root.hourHeight - Style.space(12)))
  })
}
