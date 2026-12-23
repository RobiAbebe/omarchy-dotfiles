import QtQuick
import QtQuick.Effects
import "M3Shapes.js" as M3Shapes

Item {
  id: root

  property string shapeName: "clover4Leaf"
  property color fillColor: "#D0BCFF"
  property color strokeColor: "transparent"
  property real strokeWidth: 0
  property real rotationAngle: 0

  property bool interactive: false
  property bool bounceOnHover: true
  property bool bounceOnPress: true
  readonly property bool hovered: mouseArea.containsMouse
  readonly property bool pressed: mouseArea.pressed

  signal clicked()

  implicitWidth: 48
  implicitHeight: 48

  scale: (interactive && pressed && bounceOnPress) ? 0.88 :
         (interactive && hovered && bounceOnHover) ? 1.12 : 1.0

  Behavior on scale {
    NumberAnimation {
      duration: 350
      easing.type: Easing.OutBack
      easing.overshoot: 1.8
    }
  }

  rotation: rotationAngle
  Behavior on rotation {
    NumberAnimation {
      duration: 500
      easing.type: Easing.OutBack
      easing.overshoot: 1.5
    }
  }

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true

    onPaint: {
      var ctx = canvas.getContext("2d");
      ctx.clearRect(0, 0, width, height);
      if (width <= 0 || height <= 0) return;
      M3Shapes.drawShape(ctx, root.shapeName, 0, 0, width, height, root.fillColor.toString(), root.strokeColor.toString(), root.strokeWidth);
    }
  }

  onShapeNameChanged: canvas.requestPaint()
  onFillColorChanged: canvas.requestPaint()
  onStrokeColorChanged: canvas.requestPaint()
  onStrokeWidthChanged: canvas.requestPaint()
  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    enabled: root.interactive
    hoverEnabled: root.interactive
    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: root.clicked()
  }
}
