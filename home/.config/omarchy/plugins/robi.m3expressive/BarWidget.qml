import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "M3Shapes.js" as M3Shapes

Panel {
  id: root
  moduleName: "robi.m3expressive"
  ipcTarget: "robi.m3expressive"

  property string currentBarShape: "clover4Leaf"
  readonly property var commonShapes: ["clover4Leaf", "flower", "burst", "sunny", "gem", "heart", "arch", "softBurst"]
  property int shapeIndex: 0

  function cycleShape() {
    shapeIndex = (shapeIndex + 1) % commonShapes.length;
    currentBarShape = commonShapes[shapeIndex];
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    tooltipText: "Material 3 Expressive Design"
    onPressed: function(b) {
      if (b === Qt.LeftButton) root.toggle()
      else if (b === Qt.RightButton) root.cycleShape()
    }

    iconComponent: Component {
      Item {
        anchors.fill: parent
        anchors.margins: Style.space(3)

        scale: button.pressed ? 0.85 : button.hovered ? 1.15 : 1.0
        Behavior on scale {
          NumberAnimation {
            duration: 350
            easing.type: Easing.OutBack
            easing.overshoot: 2.0
          }
        }

        rotation: button.hovered ? 180 : 0
        Behavior on rotation {
          NumberAnimation {
            duration: 600
            easing.type: Easing.OutBack
            easing.overshoot: 1.5
          }
        }

        M3Shape {
          anchors.fill: parent
          shapeName: root.currentBarShape
          fillColor: root.opened ? "#EFB8C8" : button.hovered ? "#FFFFFF" : "#D0BCFF"
          strokeColor: root.opened ? "#D0BCFF" : "transparent"
          strokeWidth: root.opened ? 1.0 : 0
          interactive: false
        }
      }
    }
  }

  ShowcasePanel {
    id: showcasePanel
    owner: root
    anchorItem: button
    bar: root.bar
    open: root.opened
  }
}
