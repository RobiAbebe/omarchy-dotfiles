import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// The selected event, in the sidebar. Keeping details here instead of in a
// modal means the calendar stays visible while you read or decide to edit.
Item {
  id: root

  property var event: null
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)

  signal closeRequested()
  signal editRequested(var event)
  signal duplicateRequested(var event)
  signal deleteRequested(var event, string scope)

  readonly property bool readOnly: !!event && !!event.read_only
  readonly property bool recurring: !!event && !!event.recurring
  readonly property bool occurrence: recurring && event.occurrence_start_ms !== null && event.occurrence_start_ms !== undefined

  function visibilityLabel(value) {
    if (value === "public") return "Public"
    if (value === "private") return "Private"
    return "Default"
  }

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: width
    contentHeight: detail.implicitHeight + Style.space(16)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

    Column {
      id: detail
      width: flick.width
      spacing: Style.space(9)

      // ------------------------------------------------------------- header
      Row {
        width: parent.width
        height: Style.space(24)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "EVENT"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 0.9
        }

        Item { width: parent.width - Style.space(80); height: 1 }

        Button {
          anchors.verticalCenter: parent.verticalCenter
          text: "×"
          fontSize: Style.font.heading
          horizontalPadding: Style.space(8)
          verticalPadding: Style.space(1)
          foreground: root.dim
          accent: root.accent
          tooltipText: "Back to calendar"
          onClicked: root.closeRequested()
        }
      }

      Rectangle {
        width: Style.space(30)
        height: Style.space(3)
        radius: 1.5
        color: root.event ? Model.eventColor(root.event) : root.accent
      }

      Text {
        width: parent.width
        text: root.event ? root.event.summary : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.heading
        font.bold: true
        wrapMode: Text.WordWrap
        lineHeight: 1.15
      }

      Text {
        width: parent.width
        text: root.event ? Model.eventWhenText(root.event, root.use24) : ""
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
      }

      Row {
        width: parent.width
        spacing: Style.space(6)

        Rectangle {
          width: Style.space(7)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: root.event ? Model.eventColor(root.event) : root.dim
        }

        Text {
          width: parent.width - Style.space(13)
          text: root.event ? root.event.calendar_name : ""
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
        }
      }

      Rectangle {
        visible: root.readOnly || (root.event && root.event.conflict)
        width: parent.width
        height: visible ? notice.implicitHeight + Style.space(10) : 0
        radius: Math.min(Style.cornerRadius, Style.space(2))
        color: root.event && root.event.conflict
          ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.10)
          : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.04)

        Text {
          id: notice
          anchors.fill: parent
          anchors.margins: Style.space(6)
          text: root.readOnly
            ? "Read-only calendar. You can view this event but not change it here."
            : "This event has a sync conflict. Review it in the conflict list before editing."
          color: root.event && root.event.conflict ? root.urgent : root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ------------------------------------------------------------- details
      Column {
        width: parent.width
        spacing: Style.space(7)

        Repeater {
          model: {
            var rows = []
            if (!root.event) return rows
            if (root.event.location) rows.push({ label: "WHERE", value: root.event.location })
            if (root.event.rrule) rows.push({ label: "REPEATS", value: Model.recurrenceLabel(root.event.rrule) })
            rows.push({ label: "REMINDERS", value: Model.reminderText(root.event.reminders) })
            rows.push({ label: "TIMEZONE", value: root.event.timezone || "" })
            if (root.event.transparency === "transparent") rows.push({ label: "SHOWS AS", value: "Free" })
            if (root.event.visibility && root.event.visibility !== "default")
              rows.push({ label: "PRIVACY", value: root.visibilityLabel(root.event.visibility) })
            if (root.event.sync_state === "pending") rows.push({ label: "SYNC", value: "Waiting to upload" })
            if (root.event.is_local) rows.push({ label: "SYNC", value: "On this device only" })
            return rows
          }

          delegate: Column {
            required property var modelData
            width: detail.width
            spacing: Style.space(1)

            Text {
              text: modelData.label
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 0.7
            }

            Text {
              width: parent.width
              text: modelData.value
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              wrapMode: Text.WordWrap
            }
          }
        }
      }

      Text {
        visible: root.event && root.event.description !== ""
        width: parent.width
        topPadding: Style.space(2)
        text: root.event ? root.event.description : ""
        color: Qt.darker(root.foreground, 1.15)
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
        lineHeight: 1.35
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ------------------------------------------------------------- actions
      Button {
        width: parent.width
        visible: !root.readOnly
        text: "EDIT EVENT"
        selected: true
        bordered: true
        fontSize: Style.font.caption
        foreground: root.foreground
        accent: root.accent
        onClicked: root.editRequested(root.event)
      }

      Row {
        width: parent.width
        spacing: Style.space(5)
        visible: !root.readOnly && (!root.recurring || !root.occurrence)

        Button {
          width: (parent.width - Style.space(5)) / 2
          text: "DUPLICATE"
          fontSize: Style.font.caption
          horizontalPadding: Style.space(4)
          foreground: root.foreground
          accent: root.accent
          onClicked: root.duplicateRequested(root.event)
        }

        Button {
          width: (parent.width - Style.space(5)) / 2
          visible: !root.recurring || !root.occurrence
          text: "DELETE"
          fontSize: Style.font.caption
          horizontalPadding: Style.space(4)
          foreground: root.urgent
          accent: root.urgent
          onClicked: root.deleteRequested(root.event, "series")
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(5)
        visible: !root.readOnly && root.recurring && root.occurrence

        Button {
          width: (parent.width - Style.space(5)) / 2
          text: "THIS EVENT"
          fontSize: Style.font.caption
          horizontalPadding: Style.space(3)
          foreground: root.urgent
          accent: root.urgent
          tooltipText: "Delete only this occurrence"
          onClicked: root.deleteRequested(root.event, "single")
        }

        Button {
          width: (parent.width - Style.space(5)) / 2
          text: "ENTIRE SERIES"
          fontSize: Style.font.caption
          horizontalPadding: Style.space(3)
          foreground: root.urgent
          accent: root.urgent
          tooltipText: "Delete every occurrence"
          onClicked: root.deleteRequested(root.event, "series")
        }
      }

      Text {
        visible: !root.readOnly && root.recurring
        width: parent.width
        text: "Deleting a repeating event removes one occurrence or the whole series."
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
      }
    }
  }
}
