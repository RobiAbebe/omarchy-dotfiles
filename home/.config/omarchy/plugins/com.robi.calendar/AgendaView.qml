import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Chronological agenda. It shows only days that have something on them, so an
// empty week reads as one calm sentence instead of five blank rows.
Item {
  id: root

  property var events: []
  property var anchor: new Date()
  property var today: new Date()
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)

  signal eventActivated(var event)
  signal eventEditRequested(var event)
  signal newEventRequested(var date)

  readonly property var groups: Model.groupByDay(events)

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: width
    contentHeight: agendaColumn.implicitHeight + Style.space(20)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

    Column {
      id: agendaColumn
      width: flick.width - Style.space(36)
      x: Style.space(18)
      topPadding: Style.space(8)
      spacing: Style.space(2)

      Text {
        visible: root.groups.length === 0
        width: parent.width
        topPadding: Style.space(60)
        horizontalAlignment: Text.AlignHCenter
        text: "Nothing scheduled.\nDouble-click a day in Month view, or press n."
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.subtitle
        lineHeight: 1.4
      }

      Repeater {
        model: root.groups

        delegate: Column {
          id: group
          required property var modelData
          width: agendaColumn.width
          spacing: 0

          readonly property bool isToday: Model.sameDay(group.modelData.date, root.today)

          Item {
            width: parent.width
            height: Style.space(48)

            Rectangle {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(3)
              height: Style.space(26)
              radius: 1.5
              color: group.isToday ? root.accent : Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.35)
            }

            Column {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(13)
              anchors.verticalCenter: parent.verticalCenter
              spacing: 0

              Text {
                text: Model.daySubtitle(group.modelData.date)
                color: group.isToday ? root.accent : root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
              }

              Text {
                text: group.isToday ? "TODAY" : (Model.relativeDay(group.modelData.date, root.today) || "")
                visible: text !== ""
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.letterSpacing: 0.7
              }
            }

            Text {
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: Model.plural(group.modelData.events.length, "event", "events")
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Repeater {
            model: group.modelData.events

            delegate: Rectangle {
              id: row
              required property var modelData

              width: group.width
              height: Math.max(Style.space(48), rowContent.implicitHeight + Style.space(12))
              color: rowMouse.containsMouse ? root.hoverFill : "transparent"
              radius: Math.min(Style.cornerRadius, Style.space(3))

              Rectangle {
                id: stripe
                x: Style.space(4)
                y: Style.space(5)
                width: Style.space(3)
                height: parent.height - Style.space(10)
                radius: 1.5
                color: Model.eventColor(row.modelData)
              }

              Item {
                id: rowContent
                anchors.left: stripe.right
                anchors.leftMargin: Style.space(10)
                anchors.right: parent.right
                anchors.rightMargin: Style.space(12)
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: textColumn.implicitHeight + Style.space(9)

                Column {
                  id: textColumn
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(1)

                  Row {
                    width: parent.width
                    spacing: Style.space(9)

                    Text {
                      width: Style.space(78)
                      text: row.modelData.all_day ? "All day" : Model.eventTimeText(row.modelData, root.use24)
                      color: root.dim
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }

                    Text {
                      width: parent.width - Style.space(87)
                      text: row.modelData.summary
                      color: root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.body
                      elide: Text.ElideRight
                    }
                  }

                  Row {
                    width: parent.width
                    spacing: Style.space(8)

                    Text {
                      visible: row.modelData.location !== ""
                      width: Math.min(parent.width * 0.55, implicitWidth)
                      text: row.modelData.location
                      color: root.dim
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }

                    Text {
                      text: row.modelData.calendar_name
                      color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.8)
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                      width: parent.width - (row.modelData.location !== "" ? Math.min(parent.width * 0.55, parent.width * 0.55) : 0)
                    }
                  }
                }

                Text {
                  visible: row.modelData.sync_state === "pending" || row.modelData.sync_state === "conflict"
                  anchors.right: parent.right
                  anchors.top: parent.top
                  text: row.modelData.sync_state === "conflict" ? "CONFLICT" : "PENDING"
                  color: row.modelData.sync_state === "conflict" ? root.urgent : root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                onClicked: root.eventActivated(row.modelData)
                onDoubleClicked: root.eventEditRequested(row.modelData)
              }
            }
          }
        }
      }
    }
  }
}
