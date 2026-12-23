import QtQuick
import QtQuick.Shapes
import "M3Shapes.js" as M3Shapes

Item {
  id: root

  property real size: 48
  property color color: "#D0BCFF"
  property color secondaryColor: "#EFB8C8"
  property bool running: true
  property bool determinate: false
  property real progress: 0.0 // 0.0 to 1.0 when determinate

  implicitWidth: size
  implicitHeight: size

  // 14 keyframe paths for M3 morphing
  readonly property var keyframes: M3Shapes.morphKeyframes
  property int currentFrameIndex: 0
  property real morphProgress: 0.0

  // 6000ms full cycle (M3 Expressive spec)
  NumberAnimation on morphProgress {
    from: 0.0
    to: 14.0
    duration: 6000
    loops: Animation.Infinite
    running: root.running && !root.determinate
  }

  onMorphProgressChanged: {
    if (!root.determinate && keyframes && keyframes.length > 0) {
      var idx = Math.floor(morphProgress) % keyframes.length;
      if (idx !== currentFrameIndex) {
        currentFrameIndex = idx;
      }
    }
  }

  // Rotation: 1080 deg over 6000ms with ease-in-out wave
  property real rotationAngle: 0
  NumberAnimation on rotationAngle {
    from: 0
    to: 1080
    duration: 6000
    loops: Animation.Infinite
    running: root.running && !root.determinate
  }

  // Continuous subtle pulse
  property real pulseScale: 1.0
  SequentialAnimation on pulseScale {
    loops: Animation.Infinite
    running: root.running
    NumberAnimation {
      to: 1.06
      duration: 750
      easing.type: Easing.OutQuad
    }
    NumberAnimation {
      to: 0.96
      duration: 750
      easing.type: Easing.InOutQuad
    }
  }

  Item {
    id: container
    anchors.centerIn: parent
    width: 48
    height: 48
    scale: (Math.min(root.width, root.height) / 48) * (root.running ? root.pulseScale : 1.0)
    rotation: root.determinate ? (root.progress * 360) : root.rotationAngle

    Shape {
      id: shapeItem
      anchors.fill: parent
      anchors.centerIn: parent
      asynchronous: false

      ShapePath {
        id: shapePath
        fillColor: root.color
        strokeColor: root.secondaryColor
        strokeWidth: 0.5
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap

        PathSvg {
          id: svgPath
          path: {
            if (root.determinate) {
              // Determinate: morphs from soft burst at 0 to circle at 1.0
              var frames = root.keyframes;
              if (frames && frames.length > 0) {
                var pIdx = Math.min(frames.length - 1, Math.floor(root.progress * (frames.length - 1)));
                return frames[pIdx];
              }
              return "M24 7 C34.49 7 41 13.51 41 24 C41 34.49 34.49 41 24 41 C13.51 41 7 34.49 7 24 C7 13.51 13.51 7 24 7 Z";
            }
            if (root.keyframes && root.keyframes.length > root.currentFrameIndex) {
              return root.keyframes[root.currentFrameIndex];
            }
            return "";
          }
        }
      }
    }
  }
}
