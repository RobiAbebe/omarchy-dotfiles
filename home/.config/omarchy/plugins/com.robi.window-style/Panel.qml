import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons

// Window Style — a bar menu for live-editing Hyprland window appearance:
// tiling gaps, corner rounding, border thickness and border color. Changes are
// applied live as you drag and persisted to the sourced toggles file on release.
Panel {
  id: root
  moduleName: "com.robi.window-style"
  ipcTarget: "com.robi.window-style"

  // ------------------------------------------------------------------ state
  property int gapsIn: 0
  property int gapsOut: 0
  property int rounding: 0
  property int borderSize: 0
  property color activeBorder: "#7aa2f7"
  property color inactiveBorder: "#595959"

  // ------------------------------------------------------------------ palette
  property var activePresets: [
    { name: "Blue",   value: "#7aa2f7" },
    { name: "Green",  value: "#9ece6a" },
    { name: "Red",    value: "#f7768e" },
    { name: "Yellow", value: "#e0af68" },
    { name: "Purple", value: "#bb9af7" },
    { name: "Cyan",   value: "#7dcfff" },
    { name: "Orange", value: "#ff9e64" },
    { name: "White",  value: "#c0caf5" }
  ]
  property var inactivePresets: [
    { name: "Dim Gray",  value: "#595959" },
    { name: "Dark Blue", value: "#3b4261" },
    { name: "Charcoal",  value: "#414868" },
    { name: "Steel",     value: "#565f89" }
  ]

  // ------------------------------------------------------------------ helpers
  function fetchState() {
    if (!stateProc.running) stateProc.running = true
  }

    Process {
      id: stateProc
      command: ["bash", "-lc", "omarchy-window-style get"]
      stdout: SplitParser {
        onRead: function(line) {
          var text = String(line).trim()
          if (text === "" || text.charAt(0) !== "{") return
          var obj = ({})
          try { obj = JSON.parse(text) } catch (e) { return }
          root.gapsIn = Number(obj.gaps_in)
          root.gapsOut = Number(obj.gaps_out)
          root.rounding = Number(obj.rounding)
          root.borderSize = Number(obj.border_size)
          // State returns RRGGBBAA; take the RGB part for display.
          var ab = String(obj.active_border)
          var ib = String(obj.inactive_border)
          root.activeBorder = Qt.color("#" + ab.substring(0, 6))
          root.inactiveBorder = Qt.color("#" + ib.substring(0, 6))
        }
      }
    }

  function runLive(key, value) {
    liveProc.command = ["bash", "-lc", "omarchy-window-style", "live", String(key), String(value)]
    liveProc.running = true
  }

  Process {
    id: liveProc
  }

  function persist(key, value) {
    persistProc.command = ["bash", "-lc", "omarchy-window-style", "set", String(key), String(value)]
    persistProc.running = true
  }

  Process {
    id: persistProc
  }

  Component.onCompleted: fetchState()
  onOpenedChanged: if (root.opened) fetchState()

  // ------------------------------------------------------------------ icon
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    fontFamily: "Phosphor"
    tooltipText: "Window style — gaps, corners, border"
    active: root.opened
    onPressed: function(b) {
      if (b === Qt.LeftButton) root.toggle()
    }
  }

  // ------------------------------------------------------------------ popup
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(320))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Flickable {
        anchors.fill: parent
        clip: true
        contentHeight: column.implicitHeight
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
          id: column
          width: parent.width
          spacing: Style.space(12)

          // -------- header --------
          Row {
            width: parent.width
            spacing: Style.spacing.sm

            Column {
              width: parent.width - closeButton.width - parent.spacing
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)

              Text {
                text: "WINDOW STYLE"
                color: Color.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.heading
                font.bold: true
                font.letterSpacing: Style.space(1)
              }

              Text {
                text: "Live edits, saved on release"
                color: Color.muted
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
              }
            }

            Button {
              id: closeButton
              width: Style.space(28)
              height: Style.space(28)
              text: "✕"
              foreground: Color.muted
              fontSize: Style.font.caption
              onClicked: root.close()
            }
          }

          // -------- gaps --------
          PanelSectionHeader { text: "TILING GAPS"; foreground: Color.foreground }

          Text {
            text: "Gaps between windows"
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          PanelSlider {
            id: gapsInSlider
            bar: root.bar
            width: parent.width
            integer: true
            minimum: 0
            maximum: 40
            step: 1
            value: root.gapsIn
            onMoved: function(v) { root.gapsIn = v; root.runLive("gaps_in", v) }
            onReleased: function(v) { root.persist("gaps_in", v) }
          }

          Text {
            text: "Screen edge gaps"
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          PanelSlider {
            id: gapsOutSlider
            bar: root.bar
            width: parent.width
            integer: true
            minimum: 0
            maximum: 60
            step: 1
            value: root.gapsOut
            onMoved: function(v) { root.gapsOut = v; root.runLive("gaps_out", v) }
            onReleased: function(v) { root.persist("gaps_out", v) }
          }

          // -------- corners --------
          PanelSectionHeader { text: "CORNERS"; foreground: Color.foreground }

          Text {
            text: "Border radius"
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          PanelSlider {
            id: roundingSlider
            bar: root.bar
            width: parent.width
            integer: true
            minimum: 0
            maximum: 30
            step: 1
            value: root.rounding
            onMoved: function(v) { root.rounding = v; root.runLive("rounding", v) }
            onReleased: function(v) { root.persist("rounding", v) }
          }

          // -------- border --------
          PanelSectionHeader { text: "BORDER"; foreground: Color.foreground }

          Text {
            text: "Thickness"
            color: Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          PanelSlider {
            id: borderSlider
            bar: root.bar
            width: parent.width
            integer: true
            minimum: 0
            maximum: 8
            step: 1
            value: root.borderSize
            onMoved: function(v) { root.borderSize = v; root.runLive("border_size", v) }
            onReleased: function(v) { root.persist("border_size", v) }
          }

          ColorRow {
            label: "Active"
            bar: root.bar
            width: parent.width
            colors: root.activePresets
            selected: root.activeBorder
            onPicked: function(hex) { root.activeBorder = hex; root.persist("active_border", hex) }
          }

          ColorRow {
            label: "Inactive"
            bar: root.bar
            width: parent.width
            colors: root.inactivePresets
            selected: root.inactiveBorder
            onPicked: function(hex) { root.inactiveBorder = hex; root.persist("inactive_border", hex) }
          }
        }
      }
    }
  }

  function colorToHex(c) {
    function hex(v) {
      var s = Math.round(Util.clamp(v, 0, 1) * 255).toString(16)
      return s.length < 2 ? "0" + s : s
    }
    return "#" + hex(c.r) + hex(c.g) + hex(c.b)
  }

  component ColorRow: Row {
    id: colorRow

    property string label: ""
    property QtObject bar: null
    property var colors: []
    required property color selected
    signal picked(string hex)

    spacing: Style.spacing.sm

    Text {
      text: colorRow.label + " border"
      color: Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(86)
    }

    Repeater {
      model: colorRow.colors

      BorderSurface {
        required property var modelData
        readonly property bool isSelected: modelData.value === root.colorToHex(colorRow.selected)
        width: Style.space(20)
        height: Style.space(20)
        color: modelData.value
        anchors.verticalCenter: parent.verticalCenter
        borderSpec: Border.flat(
          isSelected ? Color.accent : Color.foreground,
          isSelected ? 2 : 1)
        radius: Style.space(2)

        HoverHandler {
          cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
          onTapped: colorRow.picked(modelData.value)
        }
      }
    }
  }
}

