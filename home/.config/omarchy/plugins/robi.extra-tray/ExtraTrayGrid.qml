pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: gridRoot

  required property var controller
  required property var trayRoot

  readonly property color foreground: trayRoot ? trayRoot.foreground : Commons.Color.foreground
  readonly property color dimmed: Qt.darker(foreground, 1.45)
  readonly property color accentColor: Commons.Color.accent
  readonly property string fontFamily: trayRoot ? trayRoot.fontFamily : Style.font.family
  readonly property var slots: controller ? controller.managedSlots : []
  readonly property int slotCount: slots.length
  readonly property int maxCols: controller ? controller.gridColumns : 4
  readonly property int gridColumns: Math.min(maxCols, Math.max(1, slotCount))
  readonly property int tileExtent: Style.bar.iconSlot
  readonly property int tileSpacing: Style.space(6)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  visible: !!controller && controller.showPopupGrid && slotCount > 0
  spacing: Style.space(8)

  RowLayout {
    width: parent.width
    spacing: Style.space(6)

    Text {
      textFormat: Text.PlainText
      text: strings.t("section.title")
      color: gridRoot.foreground
      font.family: gridRoot.fontFamily
      font.pixelSize: Style.font.body
      font.bold: true
      Layout.alignment: Qt.AlignVCenter
    }

    Rectangle {
      Layout.alignment: Qt.AlignVCenter
      height: Style.space(16)
      width: countLabel.implicitWidth + Style.space(10)
      radius: Style.space(8)
      color: Util.alpha(gridRoot.foreground, 0.10)

      Text {
        id: countLabel
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: Commons.I18n.formatNumber(gridRoot.slotCount)
        color: gridRoot.dimmed
        font.family: gridRoot.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
      }
    }

    Item { Layout.fillWidth: true }

    Rectangle {
      id: modePill
      Layout.alignment: Qt.AlignVCenter
      height: Style.space(20)
      width: modeText.implicitWidth + Style.space(12)
      radius: Style.space(6)
      color: modeHover.hovered ? Util.alpha(gridRoot.foreground, 0.14) : Util.alpha(gridRoot.foreground, 0.08)

      Text {
        id: modeText
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: gridRoot.controller ? strings.t("mode." + gridRoot.controller.mode) : ""
        color: gridRoot.dimmed
        font.family: gridRoot.fontFamily
        font.pixelSize: Style.font.caption
      }

      HoverHandler { id: modeHover }
      TapHandler {
        onTapped: {
          if (gridRoot.controller) gridRoot.controller.cycleMode()
        }
      }
    }
  }

  Grid {
    id: iconGrid
    columns: gridRoot.gridColumns
    spacing: gridRoot.tileSpacing
    anchors.horizontalCenter: parent.horizontalCenter

    Repeater {
      model: gridRoot.slots

      delegate: Item {
        id: tileRoot
        required property var modelData
        required property int index

        readonly property var slot: modelData
        readonly property bool hasOpenPanel: !!slot && (slot.panelOpen === true || (slot.activeItem && slot.activeItem.opened === true))
        readonly property string itemIcon: gridRoot.controller ? gridRoot.controller.slotIcon(slot) : "󰇄"
        readonly property string itemFont: gridRoot.controller ? gridRoot.controller.slotFontFamily(slot) : Style.font.family
        readonly property string itemTitle: gridRoot.controller ? gridRoot.controller.slotTitle(slot) : ""

        width: gridRoot.tileExtent
        height: gridRoot.tileExtent

        Rectangle {
          anchors.fill: parent
          radius: Style.space(6)
          color: tileMouse.pressed
            ? Util.alpha(gridRoot.foreground, 0.18)
            : (tileMouse.containsMouse ? Util.alpha(gridRoot.foreground, 0.10) : "transparent")
          border.color: tileMouse.containsMouse
            ? Util.alpha(gridRoot.foreground, 0.22)
            : (tileRoot.hasOpenPanel ? Util.alpha(gridRoot.accentColor, 0.5) : "transparent")
          border.width: 1
          scale: tileMouse.pressed ? 0.95 : (tileMouse.containsMouse ? 1.04 : 1.0)

          Behavior on scale {
            NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
          }
          Behavior on color {
            ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
          }

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: tileRoot.itemIcon
            font.family: tileRoot.itemFont
            font.pixelSize: Style.bar.iconFont
            color: gridRoot.foreground
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }

          Rectangle {
            visible: tileRoot.hasOpenPanel
            width: Style.space(4)
            height: Style.space(4)
            radius: Style.space(2)
            color: gridRoot.accentColor
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.space(2)
            anchors.horizontalCenter: parent.horizontalCenter
          }

          PanelToolTip {
            visible: tileMouse.containsMouse
            text: tileRoot.itemTitle
          }

          MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor

            onClicked: function(mouse) {
              if (!gridRoot.controller) return
              gridRoot.controller.triggerSlot(tileRoot.slot, mouse.button)
              if (mouse.button === Qt.LeftButton && gridRoot.trayRoot) {
                gridRoot.trayRoot.managePopupOpen = false
              }
            }
          }
        }
      }
    }
  }

  PanelSeparator {
    width: parent.width
    foreground: gridRoot.foreground
  }
}
