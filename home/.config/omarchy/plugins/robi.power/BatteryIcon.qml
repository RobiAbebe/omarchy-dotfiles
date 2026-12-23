import QtQuick
import QtQuick.Shapes
import qs.Commons as Commons

// The battery, drawn like a phone's: a rounded body that fills to the charge
// level with the percentage inside. Green while charging, red when low.
// Cloned and adapted from mike.notch plugin.
Item {
  id: root

  property var bar: null
  property real level: 1           // 0..1
  property bool charging: false
  property bool present: true
  property bool showNumber: true
  property bool powerSaver: false
  property real size: 28           // width; height follows
  property string fontFamily: "Adwaita Sans"

  // The bolt sits after the battery while charging, inside this item's width.
  width: size + (charging ? boltW + size * 0.08 : 0)
  height: Math.round(size * 0.48)

  readonly property real bodyW: size - size * 0.1
  readonly property real boltW: size * 0.3
  readonly property real boltH: height * 1.15

  readonly property bool dark: {
    var bg = bar && bar.background ? bar.background : (Commons.Color && Commons.Color.background ? Commons.Color.background : "#101315")
    var col = Qt.color(bg)
    return (0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b) < 0.5
  }

  readonly property color textColor: bar && bar.foreground ? bar.foreground : (Commons.Color && Commons.Color.foreground ? Commons.Color.foreground : "#cacccc")
  readonly property color greenColor: dark ? "#30d158" : "#24a148"
  readonly property color redColor: dark ? "#ff453a" : "#d70015"
  readonly property color yellowColor: dark ? "#ffd60a" : "#d97706"

  readonly property color fill: powerSaver
    ? yellowColor
    : (charging ? greenColor : (level <= 0.2 ? redColor : textColor))
  readonly property color shell: dark ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(0, 0, 0, 0.18)

  function contrastOn(c) {
    var col = Qt.color(c)
    var lum = 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b
    return lum > 0.6 ? "#000000" : "#ffffff"
  }

  FontMetrics {
    id: fontMetrics
    font.family: root.fontFamily
    font.pixelSize: Math.round(root.height * 0.82)
    font.weight: Font.Bold
  }

  readonly property real opticalVerticalOffset: {
    var tightH = fontMetrics.tightBoundingRect("0").height
    return (fontMetrics.descent - fontMetrics.ascent + tightH) / 2
  }

  // Body.
  Rectangle {
    id: body
    width: root.bodyW
    height: root.height
    radius: height * 0.32
    color: root.shell
    clip: true

    Rectangle {
      id: fillBar
      height: parent.height
      width: Math.max(parent.radius, parent.width * Math.max(0, Math.min(1, root.level)))
      radius: parent.radius
      color: root.fill

      Behavior on width {
        NumberAnimation {
          duration: Commons.Style.duration(280)
          easing.type: Easing.OutCubic
        }
      }
      Behavior on color {
        ColorAnimation {
          duration: Commons.Style.duration(200)
        }
      }
    }

    // The number, drawn twice and cut where the fill ends: the part over the
    // fill in a colour that reads on it, the rest in the text colour. At 44%
    // the "4" over the fill and the "4" past it would otherwise lose one of
    // them, whichever colour the number had.
    Item {
      visible: root.showNumber && root.present
      anchors.fill: parent

      Item {
        x: fillBar.width
        width: Math.max(0, parent.width - fillBar.width)
        height: parent.height
        clip: true
        BatteryNumber {
          x: -parent.x
          y: root.opticalVerticalOffset
          width: body.width
          height: body.height
          level: root.level
          color: root.powerSaver ? root.yellowColor : root.textColor
        }
      }

      Item {
        width: fillBar.width
        height: parent.height
        clip: true
        BatteryNumber {
          y: root.opticalVerticalOffset
          width: body.width
          height: body.height
          level: root.level
          color: root.contrastOn(root.fill)
        }
      }
    }
  }

  component BatteryNumber: Text {
    property real level: 1
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: Math.round(Math.max(0, Math.min(1, level)) * 100)
    textFormat: Text.PlainText
    font.family: root.fontFamily
    font.pixelSize: Math.round(height * 0.82)
    font.weight: Font.Bold
    font.features: { "tnum": 1 }
    renderType: Text.NativeRendering
  }

  // Terminal nub.
  Rectangle {
    x: root.bodyW + root.size * 0.025
    anchors.verticalCenter: body.verticalCenter
    width: root.size * 0.06
    height: root.height * 0.38
    radius: width / 2
    color: root.shell
  }

  // A bolt beside it while charging.
  Shape {
    visible: root.charging
    x: root.size + root.size * 0.06
    anchors.verticalCenter: body.verticalCenter
    width: root.size * 0.3
    height: root.height * 1.15
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      fillColor: root.powerSaver ? root.yellowColor : root.greenColor
      strokeWidth: -1
      strokeColor: "transparent"
      startX: root.boltW * 0.62; startY: 0
      PathLine { x: 0; y: root.boltH * 0.58 }
      PathLine { x: root.boltW * 0.45; y: root.boltH * 0.58 }
      PathLine { x: root.boltW * 0.36; y: root.boltH }
      PathLine { x: root.boltW; y: root.boltH * 0.4 }
      PathLine { x: root.boltW * 0.55; y: root.boltH * 0.4 }
      PathLine { x: root.boltW * 0.62; y: 0 }
    }
  }
}
