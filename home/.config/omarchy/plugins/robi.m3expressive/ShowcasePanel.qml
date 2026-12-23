import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "M3Shapes.js" as M3Shapes

KeyboardPanel {
  id: root

  contentWidth: Style.space(560)
  contentHeight: Style.space(640)

  property int activeTab: 3 // 0: Shapes, 1: Loaders, 2: Springs, 3: Themes & Colors
  property string selectedShape: "clover4Leaf"
  property real testProgress: 0.65
  property real testStiffness: 420
  property real testDamping: 0.72

  property string currentPalette: "violet"
  property string currentOmarchyTheme: "Material Expressive"
  property string themeSection: "palette" // "palette" or "themes"

  property FileView paletteFile: FileView {
    id: paletteFile
    path: Quickshell.env("HOME") + "/.config/omarchy/themes/material-expressive/current-palette.txt"
    watchChanges: true
    onLoaded: {
      var txt = String(text() || "").trim();
      if (txt) root.currentPalette = txt;
    }
    onFileChanged: reload()
  }

  property FileView themeFile: FileView {
    id: themeFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    onLoaded: {
      var t = String(text() || "").trim();
      if (t) root.currentOmarchyTheme = t;
    }
    onFileChanged: reload()
  }

  // Background acrylic frosted glass
  Rectangle {
    anchors.fill: parent
    radius: 20
    color: "#211F26"
    opacity: 0.98
    border.color: "#938F99"
    border.width: 1

    Rectangle {
      anchors.fill: parent
      radius: 20
      color: "transparent"
      border.color: "#D0BCFF"
      border.width: 1
      opacity: 0.35
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: Style.space(16)
      spacing: Style.space(12)

      // ── Header ──────────────────────────────────────────────────────────
      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(10)

        // Mini morph icon
        M3MorphLoader {
          size: Style.space(28)
          color: "#D0BCFF"
          secondaryColor: "#EFB8C8"
        }

        ColumnLayout {
          spacing: 1
          Text {
            text: "Material 3 Expressive"
            font.family: "Google Sans Flex"
            font.pixelSize: Style.space(16)
            font.bold: true
            color: "#E6E0E9"
          }
          Text {
            text: "Shapes · Morphing · Bouncy Springs · Glass"
            font.family: "Google Sans Flex"
            font.pixelSize: Style.space(11)
            color: "#CAC4D0"
          }
        }

        Item { Layout.fillWidth: true }

        // Close button
        Rectangle {
          width: Style.space(28)
          height: Style.space(28)
          radius: 14
          color: closeMouse.containsMouse ? "#4F378B" : "#2B2930"
          border.color: "#49454F"
          border.width: 1

          Text {
            anchors.centerIn: parent
            text: "✕"
            color: "#E6E0E9"
            font.pixelSize: Style.space(12)
          }

          MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.owner.close()
          }
        }
      }

      // ── Tab Bar ─────────────────────────────────────────────────────────
      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(6)

        Repeater {
          model: [
            { title: "35 Shapes", icon: "❖" },
            { title: "Loaders", icon: "⟳" },
            { title: "Springs", icon: "🪀" },
            { title: "Themes & Colors", icon: "🎨" }
          ]

          Rectangle {
            Layout.fillWidth: true
            height: Style.space(32)
            radius: 10
            color: root.activeTab === index ? "#4F378B" : tabMouse.containsMouse ? "#2B2930" : "#1D1B20"
            border.color: root.activeTab === index ? "#D0BCFF" : "#49454F"
            border.width: root.activeTab === index ? 1.5 : 1

            scale: tabMouse.pressed ? 0.96 : 1.0
            Behavior on scale {
              NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

            RowLayout {
              anchors.centerIn: parent
              spacing: Style.space(6)

              Text {
                text: modelData.icon
                font.pixelSize: Style.space(12)
                color: root.activeTab === index ? "#D0BCFF" : "#CAC4D0"
              }
              Text {
                text: modelData.title
                font.family: "Google Sans Flex"
                font.pixelSize: Style.space(12)
                font.bold: root.activeTab === index
                color: root.activeTab === index ? "#FFFFFF" : "#CAC4D0"
              }
            }

            MouseArea {
              id: tabMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.activeTab = index
            }
          }
        }
      }

      // ── Content Area ────────────────────────────────────────────────────
      StackLayout {
        id: stack
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: root.activeTab

        // ════════════════════════════════════════════════════════════════════
        // TAB 0: 35 Material 3 Expressive Shapes
        // ════════════════════════════════════════════════════════════════════
        Item {
          ColumnLayout {
            anchors.fill: parent
            spacing: Style.space(8)

            // Selected shape inspector card
            Rectangle {
              Layout.fillWidth: true
              height: Style.space(72)
              radius: 14
              color: "#1D1B20"
              border.color: "#49454F"
              border.width: 1

              RowLayout {
                anchors.fill: parent
                anchors.margins: Style.space(10)
                spacing: Style.space(12)

                M3Shape {
                  width: Style.space(52)
                  height: Style.space(52)
                  shapeName: root.selectedShape
                  fillColor: "#D0BCFF"
                  strokeColor: "#EFB8C8"
                  strokeWidth: 1.5
                  interactive: true
                }

                ColumnLayout {
                  spacing: 2
                  Text {
                    text: M3Shapes.getShapeName(root.selectedShape)
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(14)
                    font.bold: true
                    color: "#FFFFFF"
                  }
                  Text {
                    text: "Category: " + M3Shapes.getShapeCategory(root.selectedShape) + " · ID: " + root.selectedShape
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(11)
                    color: "#CAC4D0"
                  }
                  Text {
                    text: "Cubic bezier geometry with spring responsiveness"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(10)
                    color: "#938F99"
                  }
                }

                Item { Layout.fillWidth: true }
              }
            }

            // Scrollable Grid of all 35 Shapes
            ScrollView {
              Layout.fillWidth: true
              Layout.fillHeight: true
              clip: true

              Flow {
                width: parent.width
                spacing: Style.space(8)

                Repeater {
                  model: M3Shapes.getShapeNames()

                  Rectangle {
                    width: Style.space(66)
                    height: Style.space(66)
                    radius: 12
                    color: root.selectedShape === modelData ? "#4F378B" : shapeCardMouse.containsMouse ? "#2B2930" : "#1D1B20"
                    border.color: root.selectedShape === modelData ? "#D0BCFF" : shapeCardMouse.containsMouse ? "#938F99" : "#49454F"
                    border.width: root.selectedShape === modelData ? 1.5 : 1

                    scale: shapeCardMouse.pressed ? 0.90 : shapeCardMouse.containsMouse ? 1.10 : 1.0
                    Behavior on scale {
                      NumberAnimation {
                        duration: 350
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.8
                      }
                    }

                    ColumnLayout {
                      anchors.centerIn: parent
                      spacing: 3

                      M3Shape {
                        Layout.alignment: Qt.AlignHCenter
                        width: Style.space(32)
                        height: Style.space(32)
                        shapeName: modelData
                        fillColor: root.selectedShape === modelData ? "#FFFFFF" : "#D0BCFF"
                        interactive: false
                      }

                      Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: M3Shapes.getShapeName(modelData)
                        font.family: "Google Sans Flex"
                        font.pixelSize: Style.space(8.5)
                        color: root.selectedShape === modelData ? "#FFFFFF" : "#CAC4D0"
                        elide: Text.ElideRight
                        Layout.maximumWidth: Style.space(60)
                      }
                    }

                    MouseArea {
                      id: shapeCardMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: root.selectedShape = modelData
                    }
                  }
                }
              }
            }
          }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 1: Material 3 Expressive Loading & Morphing
        // ════════════════════════════════════════════════════════════════════
        Item {
          ColumnLayout {
            anchors.fill: parent
            spacing: Style.space(14)

            // Large Morphing Showcase
            Rectangle {
              Layout.fillWidth: true
              Layout.fillHeight: true
              radius: 16
              color: "#1D1B20"
              border.color: "#49454F"
              border.width: 1

              ColumnLayout {
                anchors.centerIn: parent
                spacing: Style.space(16)

                M3MorphLoader {
                  Layout.alignment: Qt.AlignHCenter
                  size: Style.space(100)
                  color: "#D0BCFF"
                  secondaryColor: "#EFB8C8"
                  determinate: loaderModeSwitch.checked
                  progress: root.testProgress
                }

                Text {
                  Layout.alignment: Qt.AlignHCenter
                  text: loaderModeSwitch.checked ? "Determinate: " + Math.round(root.testProgress * 100) + "%" : "Indeterminate 14-Keyframe Morph + 1080° Spin"
                  font.family: "Google Sans Flex"
                  font.pixelSize: Style.space(13)
                  font.bold: true
                  color: "#FFFFFF"
                }

                Text {
                  Layout.alignment: Qt.AlignHCenter
                  text: "Cycle: Soft Burst → Circle → Clover → Boom → Cookie → Arch → Gem → Soft Burst"
                  font.family: "Google Sans Flex"
                  font.pixelSize: Style.space(10)
                  color: "#CAC4D0"
                }
              }
            }

            // Controls card
            Rectangle {
              Layout.fillWidth: true
              height: Style.space(130)
              radius: 14
              color: "#1D1B20"
              border.color: "#49454F"
              border.width: 1

              ColumnLayout {
                anchors.fill: parent
                anchors.margins: Style.space(12)
                spacing: Style.space(10)

                RowLayout {
                  Layout.fillWidth: true
                  Text {
                    text: "Determinate Progress Mode"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    color: "#E6E0E9"
                  }
                  Item { Layout.fillWidth: true }
                  Switch {
                    id: loaderModeSwitch
                    checked: false
                  }
                }

                // Wavy Progress Indicator
                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 4

                  RowLayout {
                    Layout.fillWidth: true
                    Text {
                      text: "M3 Expressive Wavy Progress"
                      font.family: "Google Sans Flex"
                      font.pixelSize: Style.space(11)
                      color: "#CAC4D0"
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                      text: Math.round(root.testProgress * 100) + "%"
                      font.pixelSize: Style.space(11)
                      font.bold: true
                      color: "#D0BCFF"
                    }
                  }

                  M3WavyProgress {
                    Layout.fillWidth: true
                    height: Style.space(22)
                    progress: root.testProgress
                    activeColor: "#D0BCFF"
                    trackColor: "#4A4458"
                  }
                }

                // Progress slider
                Slider {
                  Layout.fillWidth: true
                  from: 0.0
                  to: 1.0
                  value: root.testProgress
                  onValueChanged: root.testProgress = value
                }
              }
            }
          }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 2: Bouncy Spring Motion Playground
        // ════════════════════════════════════════════════════════════════════
        Item {
          ColumnLayout {
            anchors.fill: parent
            spacing: Style.space(12)

            Text {
              text: "M3 Expressive Motion Specs: Spatial Overshoot vs Effects Springs"
              font.family: "Google Sans Flex"
              font.pixelSize: Style.space(12)
              font.bold: true
              color: "#E6E0E9"
            }

            // Interactive Bouncy Buttons Row
            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(10)

              // Fast Spatial Spring (350ms, overshoot 1.67)
              Rectangle {
                Layout.fillWidth: true
                height: Style.space(70)
                radius: 16
                color: fastBtnMouse.pressed ? "#4F378B" : fastBtnMouse.containsMouse ? "#3B383E" : "#2B2930"
                border.color: "#D0BCFF"
                border.width: 1.5

                scale: fastBtnMouse.pressed ? 0.86 : fastBtnMouse.containsMouse ? 1.08 : 1.0
                Behavior on scale {
                  NumberAnimation {
                    duration: 350
                    easing.type: Easing.OutBack
                    easing.overshoot: 2.2
                  }
                }

                ColumnLayout {
                  anchors.centerIn: parent
                  spacing: 2
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Fast Spatial"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    font.bold: true
                    color: "#FFFFFF"
                  }
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "350ms · Click to Bounce!"
                    font.pixelSize: Style.space(9.5)
                    color: "#D0BCFF"
                  }
                }

                MouseArea {
                  id: fastBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                }
              }

              // Medium Spatial Spring (500ms, overshoot 1.21)
              Rectangle {
                Layout.fillWidth: true
                height: Style.space(70)
                radius: 16
                color: medBtnMouse.pressed ? "#633B48" : medBtnMouse.containsMouse ? "#3B383E" : "#2B2930"
                border.color: "#EFB8C8"
                border.width: 1.5

                scale: medBtnMouse.pressed ? 0.88 : medBtnMouse.containsMouse ? 1.06 : 1.0
                Behavior on scale {
                  NumberAnimation {
                    duration: 500
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.5
                  }
                }

                ColumnLayout {
                  anchors.centerIn: parent
                  spacing: 2
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Medium Spatial"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    font.bold: true
                    color: "#FFFFFF"
                  }
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "500ms · Smooth Float"
                    font.pixelSize: Style.space(9.5)
                    color: "#EFB8C8"
                  }
                }

                MouseArea {
                  id: medBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                }
              }

              // Slow Spatial Spring (650ms, overshoot 1.29)
              Rectangle {
                Layout.fillWidth: true
                height: Style.space(70)
                radius: 16
                color: slowBtnMouse.pressed ? "#332D41" : slowBtnMouse.containsMouse ? "#3B383E" : "#2B2930"
                border.color: "#CCC2DC"
                border.width: 1.5

                scale: slowBtnMouse.pressed ? 0.88 : slowBtnMouse.containsMouse ? 1.05 : 1.0
                Behavior on scale {
                  NumberAnimation {
                    duration: 650
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.3
                  }
                }

                ColumnLayout {
                  anchors.centerIn: parent
                  spacing: 2
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Slow Spatial"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    font.bold: true
                    color: "#FFFFFF"
                  }
                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "650ms · Expressive"
                    font.pixelSize: Style.space(9.5)
                    color: "#CCC2DC"
                  }
                }

                MouseArea {
                  id: slowBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                }
              }
            }

            // Interactive Morphing Shape Toggle
            Rectangle {
              Layout.fillWidth: true
              height: Style.space(110)
              radius: 16
              color: "#1D1B20"
              border.color: "#49454F"
              border.width: 1

              RowLayout {
                anchors.fill: parent
                anchors.margins: Style.space(14)
                spacing: Style.space(16)

                M3Shape {
                  width: Style.space(64)
                  height: Style.space(64)
                  shapeName: shapeMorphToggle.checked ? "flower" : "clover4Leaf"
                  fillColor: shapeMorphToggle.checked ? "#EFB8C8" : "#D0BCFF"
                  interactive: true
                  rotationAngle: shapeMorphToggle.checked ? 180 : 0
                }

                ColumnLayout {
                  spacing: 4
                  Text {
                    text: "Interactive Morph & Rotation"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(13)
                    font.bold: true
                    color: "#FFFFFF"
                  }
                  Text {
                    text: "Tap the switch to morph 4-Leaf Clover ⇄ Flower with 180° bouncy spin"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(11)
                    color: "#CAC4D0"
                  }
                }

                Item { Layout.fillWidth: true }

                Switch {
                  id: shapeMorphToggle
                  checked: false
                }
              }
            }

            // Specs Card
            Rectangle {
              Layout.fillWidth: true
              Layout.fillHeight: true
              radius: 16
              color: "#1D1B20"
              border.color: "#49454F"
              border.width: 1

              ColumnLayout {
                anchors.fill: parent
                anchors.margins: Style.space(14)
                spacing: Style.space(6)

                Text {
                  text: "Hyprland Spring Curve Mappings:"
                  font.family: "Google Sans Flex"
                  font.pixelSize: Style.space(12)
                  font.bold: true
                  color: "#D0BCFF"
                }
                Text {
                  text: "• m3_spatial_fast: bezier(0.42, 1.67, 0.21, 0.90) → Popin windows (speed 5.0)"
                  font.family: "monospace"
                  font.pixelSize: Style.space(10)
                  color: "#E6E0E9"
                }
                Text {
                  text: "• m3_spatial_default: bezier(0.38, 1.21, 0.22, 1.00) → Movement & workspaces"
                  font.family: "monospace"
                  font.pixelSize: Style.space(10)
                  color: "#E6E0E9"
                }
                Text {
                  text: "• m3_effects_fast: bezier(0.31, 0.94, 0.34, 1.00) → Opacity & fades"
                  font.family: "monospace"
                  font.pixelSize: Style.space(10)
                  color: "#E6E0E9"
                }
                Text {
                  text: "• Rounded corners: 16px (M3 Large shape token)"
                  font.family: "monospace"
                  font.pixelSize: Style.space(10)
                  color: "#E6E0E9"
                }
              }
            }
          }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 3: Themes & Colors Picker
        // ════════════════════════════════════════════════════════════════════
        Item {
          ColumnLayout {
            anchors.fill: parent
            spacing: Style.space(8)

            // Sub-navigation bar: M3 Expressive Palettes vs All Omarchy Themes
            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(8)

              Rectangle {
                Layout.fillWidth: true
                height: Style.space(32)
                radius: 10
                color: root.themeSection === "palette" ? "#4F378B" : paletteBtnMouse.containsMouse ? "#2B2930" : "#1D1B20"
                border.color: root.themeSection === "palette" ? "#D0BCFF" : "#49454F"
                border.width: root.themeSection === "palette" ? 1.5 : 1

                RowLayout {
                  anchors.centerIn: parent
                  spacing: Style.space(6)
                  Text {
                    text: "🎨"
                    font.pixelSize: Style.space(12)
                  }
                  Text {
                    text: "M3 Expressive Palettes"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    font.bold: root.themeSection === "palette"
                    color: root.themeSection === "palette" ? "#FFFFFF" : "#CAC4D0"
                  }
                }

                MouseArea {
                  id: paletteBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.themeSection = "palette"
                }
              }

              Rectangle {
                Layout.fillWidth: true
                height: Style.space(32)
                radius: 10
                color: root.themeSection === "themes" ? "#4F378B" : themesBtnMouse.containsMouse ? "#2B2930" : "#1D1B20"
                border.color: root.themeSection === "themes" ? "#D0BCFF" : "#49454F"
                border.width: root.themeSection === "themes" ? 1.5 : 1

                RowLayout {
                  anchors.centerIn: parent
                  spacing: Style.space(6)
                  Text {
                    text: "🗂"
                    font.pixelSize: Style.space(12)
                  }
                  Text {
                    text: "All Omarchy Themes"
                    font.family: "Google Sans Flex"
                    font.pixelSize: Style.space(12)
                    font.bold: root.themeSection === "themes"
                    color: root.themeSection === "themes" ? "#FFFFFF" : "#CAC4D0"
                  }
                }

                MouseArea {
                  id: themesBtnMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.themeSection = "themes"
                }
              }
            }

            StackLayout {
              Layout.fillWidth: true
              Layout.fillHeight: true
              currentIndex: root.themeSection === "palette" ? 0 : 1

              // Section 1: M3 Expressive Palettes View
              Item {

              ScrollView {
                anchors.fill: parent
                clip: true

                ColumnLayout {
                  width: parent.width
                  spacing: Style.space(8)

                  Repeater {
                    model: [
                      { id: "violet", name: "Baseline Violet", primary: "#D0BCFF", container: "#4F378B", tertiary: "#EFB8C8", surface: "#141218", desc: "Canonical Google M3E Violet & Soft Pink" },
                      { id: "sapphire", name: "Ocean Sapphire", primary: "#A1C9FF", container: "#00497D", tertiary: "#8BD6DE", surface: "#10141A", desc: "Vibrant Cobalt Blue & Ocean Teal" },
                      { id: "emerald", name: "Emerald Forest", primary: "#84D99C", container: "#005232", tertiary: "#7CD9D7", surface: "#0F1511", desc: "Fresh Botanical Green & Cyan Mint" },
                      { id: "amber", name: "Sunset Amber", primary: "#FFBA38", container: "#5C4200", tertiary: "#FFB787", surface: "#17130B", desc: "Warm Golden Honey & Sunset Apricot" },
                      { id: "ruby", name: "Ruby Coral", primary: "#FFB3B8", container: "#733338", tertiary: "#E8C376", surface: "#1A1112", desc: "Expressive Crimson Coral & Champagne" },
                      { id: "amethyst", name: "Amethyst Glow", primary: "#F2B0FF", container: "#6E2E82", tertiary: "#BCC2FF", surface: "#161118", desc: "Neon Magenta & Electric Periwinkle" },
                      { id: "cyan", name: "Cyan Aurora", primary: "#80D5E4", container: "#004F58", tertiary: "#9BD0F5", surface: "#0B1517", desc: "Arctic Turquoise & Sky Blue" },
                      { id: "monochrome", name: "Monochrome", primary: "#C7C5D0", container: "#46464F", tertiary: "#B9C7D4", surface: "#121316", desc: "Sophisticated Tonal Grey & Steel" }
                    ]

                    Rectangle {
                      Layout.fillWidth: true
                      height: Style.space(64)
                      radius: 14
                      color: root.currentPalette === modelData.id ? "#2B2930" : palMouse.containsMouse ? "#24222A" : "#1D1B20"
                      border.color: root.currentPalette === modelData.id ? modelData.primary : palMouse.containsMouse ? "#938F99" : "#49454F"
                      border.width: root.currentPalette === modelData.id ? 2 : 1

                      scale: palMouse.pressed ? 0.98 : palMouse.containsMouse ? 1.01 : 1.0
                      Behavior on scale {
                        NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                      }

                      RowLayout {
                        anchors.fill: parent
                        anchors.margins: Style.space(10)
                        spacing: Style.space(12)

                        // 4-Color Swatch Preview
                        Row {
                          spacing: Style.space(4)
                          Layout.alignment: Qt.AlignVCenter

                          Rectangle {
                            width: Style.space(24)
                            height: Style.space(36)
                            radius: 6
                            color: modelData.primary
                            border.color: "#FFFFFF"
                            border.width: 0.5
                          }
                          Rectangle {
                            width: Style.space(24)
                            height: Style.space(36)
                            radius: 6
                            color: modelData.container
                            border.color: "#FFFFFF"
                            border.width: 0.5
                          }
                          Rectangle {
                            width: Style.space(24)
                            height: Style.space(36)
                            radius: 6
                            color: modelData.tertiary
                            border.color: "#FFFFFF"
                            border.width: 0.5
                          }
                          Rectangle {
                            width: Style.space(24)
                            height: Style.space(36)
                            radius: 6
                            color: modelData.surface
                            border.color: "#FFFFFF"
                            border.width: 0.5
                          }
                        }

                        // Title & Description
                        ColumnLayout {
                          Layout.fillWidth: true
                          spacing: 2
                          Layout.alignment: Qt.AlignVCenter

                          Text {
                            text: modelData.name
                            font.family: "Google Sans Flex"
                            font.pixelSize: Style.space(13)
                            font.bold: true
                            color: "#FFFFFF"
                          }
                          Text {
                            text: modelData.desc
                            font.family: "Google Sans Flex"
                            font.pixelSize: Style.space(10)
                            color: "#CAC4D0"
                            elide: Text.ElideRight
                          }
                        }

                        // Active Indicator or Apply Badge
                        Rectangle {
                          height: Style.space(28)
                          width: root.currentPalette === modelData.id ? Style.space(80) : Style.space(66)
                          radius: 14
                          color: root.currentPalette === modelData.id ? modelData.container : "#2B2930"
                          border.color: root.currentPalette === modelData.id ? modelData.primary : "#49454F"
                          border.width: 1

                          RowLayout {
                            anchors.centerIn: parent
                            spacing: Style.space(4)

                            Text {
                              visible: root.currentPalette === modelData.id
                              text: "✓"
                              font.pixelSize: Style.space(11)
                              color: modelData.primary
                            }
                            Text {
                              text: root.currentPalette === modelData.id ? "ACTIVE" : "Apply"
                              font.family: "Google Sans Flex"
                              font.pixelSize: Style.space(11)
                              font.bold: root.currentPalette === modelData.id
                              color: root.currentPalette === modelData.id ? "#FFFFFF" : "#E6E0E9"
                            }
                          }
                        }
                      }

                      MouseArea {
                        id: palMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                          root.currentPalette = modelData.id;
                          Quickshell.execDetached([Quickshell.env("HOME") + "/.config/omarchy/bin/m3e-set-palette", modelData.id]);
                        }
                      }
                    }
                  }
                }
              }
            }

            // Section 2: All Omarchy Themes View
            Item {
              visible: root.themeSection === "themes"
              Layout.fillWidth: true
              Layout.fillHeight: true

              ScrollView {
                anchors.fill: parent
                clip: true

                Flow {
                  width: parent.width
                  spacing: Style.space(8)

                  Repeater {
                    model: [
                      "Material Expressive", "Tokyo Night", "Catppuccin", "Catppuccin Latte",
                      "Everforest", "Gruvbox", "Kanagawa", "Rose Pine",
                      "Nord", "Matte Black", "Aether", "Solitude",
                      "Retro 82", "Vantablack", "White", "Flexoki Light"
                    ]

                    Rectangle {
                      width: (parent.width - Style.space(8)) / 2
                      height: Style.space(46)
                      radius: 12
                      readonly property bool isCurrent: root.currentOmarchyTheme.toLowerCase() === modelData.toLowerCase()
                      color: isCurrent ? "#4F378B" : thmMouse.containsMouse ? "#2B2930" : "#1D1B20"
                      border.color: isCurrent ? "#D0BCFF" : thmMouse.containsMouse ? "#938F99" : "#49454F"
                      border.width: isCurrent ? 1.5 : 1

                      scale: thmMouse.pressed ? 0.97 : thmMouse.containsMouse ? 1.02 : 1.0
                      Behavior on scale {
                        NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                      }

                      RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Style.space(12)
                        anchors.rightMargin: Style.space(12)
                        spacing: Style.space(8)

                        Text {
                          text: modelData
                          font.family: "Google Sans Flex"
                          font.pixelSize: Style.space(12)
                          font.bold: isCurrent
                          color: isCurrent ? "#FFFFFF" : "#E6E0E9"
                          Layout.fillWidth: true
                          elide: Text.ElideRight
                        }

                        Rectangle {
                          visible: isCurrent
                          width: Style.space(20)
                          height: Style.space(20)
                          radius: 10
                          color: "#D0BCFF"

                          Text {
                            anchors.centerIn: parent
                            text: "✓"
                            font.pixelSize: Style.space(11)
                            font.bold: true
                            color: "#381E72"
                          }
                        }
                      }

                      MouseArea {
                        id: thmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                          root.currentOmarchyTheme = modelData;
                          Quickshell.execDetached(["omarchy-theme-set", modelData]);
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
      }

      // ── Footer ──────────────────────────────────────────────────────────
      Rectangle {
        Layout.fillWidth: true
        height: Style.space(28)
        radius: 8
        color: "#1D1B20"

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: Style.space(10)
          anchors.rightMargin: Style.space(10)

          Text {
            text: "Font: Google Sans Flex Variable · Theme: Material 3 Expressive"
            font.family: "Google Sans Flex"
            font.pixelSize: Style.space(10)
            color: "#938F99"
          }

          Item { Layout.fillWidth: true }

          Text {
            text: "Quickshell 0.3.1"
            font.family: "Google Sans Flex"
            font.pixelSize: Style.space(10)
            color: "#D0BCFF"
          }
        }
      }
    }
  }
}
