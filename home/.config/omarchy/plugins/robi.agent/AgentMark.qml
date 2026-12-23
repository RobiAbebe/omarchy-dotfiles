import QtQuick
import QtQuick.Effects
import qs.Commons

// A coding agent's mark, in one of three states:
//
//   idle       the agent's own logo
//   working    a circle grows from the middle, uncovering it, then shrinks back
//   needs you  tinted yellow
//
// Claude's is drawn from its official outline (ClaudeLogo); the others use
// the logos Omarchy ships for its agents panel, picking the light-surface
// version on light themes, with a sparkle for agents that have none.
Item {
  id: root

  property string agent: "claude"
  property real size: 16
  property bool working: false
  property bool needs: false
  property real motion: 1

  // The notch's status colours, resolved for the shell's own theme: fixed
  // system colours, so "needs you" stays yellow and "working" stays green
  // whatever the wallpaper does to the rest of the bar.
  readonly property bool dark: {
    var c = Color.background
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  }
  property color textColor: Color.foreground
  property color yellow: dark ? "#ffd60a" : "#b8860b"
  property color green: dark ? "#30d158" : "#24a148"
  property color surface: Color.background

  readonly property string assets: "file:///usr/share/omarchy/shell/plugins/agents/assets/"
  readonly property var known: ["agy", "codex", "copilot", "cursor", "devin", "grok", "hermes", "kimi", "muse", "opencode", "qwen", "deepseek", "minimax"]
  readonly property bool hasLogo: known.indexOf(agent) !== -1
  property bool lightFailed: false
  onAgentChanged: lightFailed = false
  readonly property string source: !hasLogo ? ""
    : assets + agent + (!dark && !lightFailed ? "-light" : "") + ".svg"

  property real reveal: 1
  readonly property bool revealing: working && !needs && motion > 0 && Motion.ambient && agent !== "claude"

  width: size
  height: size

  ClaudeLogo {
    visible: root.agent === "claude"
    anchors.fill: parent
    size: root.size
    working: root.working
    needs: root.needs
    motion: root.motion
  }

  Item {
    anchors.fill: parent
    visible: root.agent !== "claude"

    Image {
      id: logo
      anchors.fill: parent
      source: root.source
      sourceSize.width: Math.ceil(root.size * 2)
      sourceSize.height: Math.ceil(root.size * 2)
      fillMode: Image.PreserveAspectFit
      smooth: true
      mipmap: true
      visible: false
      onStatusChanged: if (status === Image.Error && !root.dark && !root.lightFailed) root.lightFailed = true
    }
    // The growing circle, as a mask.
    Item {
      id: circle
      anchors.fill: parent
      visible: false
      layer.enabled: true
      Rectangle {
        anchors.centerIn: parent
        width: parent.width * 1.45 * root.reveal
        height: width
        radius: width / 2
      }
    }
    // A faint copy underneath while the circle works.
    MultiEffect {
      anchors.fill: parent
      source: logo
      visible: logo.status === Image.Ready && root.revealing
      opacity: 0.2
    }
    MultiEffect {
      anchors.fill: parent
      source: logo
      visible: logo.status === Image.Ready
      maskEnabled: root.revealing
      maskSource: circle
      maskThresholdMin: 0.5
      maskSpreadAtMin: 0.3
      colorization: root.needs ? 1 : 0
      colorizationColor: root.yellow
    }
    // No logo of its own: a sparkle.
    Text {
      anchors.centerIn: parent
      visible: !root.hasLogo || logo.status === Image.Error
      text: String.fromCodePoint(0xF0674)
      textFormat: Text.PlainText
      color: root.needs ? root.yellow : root.textColor
      opacity: root.revealing ? (0.35 + 0.65 * root.reveal) : 1
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: root.size * 0.9
    }
  }

  // A quick, continuous reveal: the circle grows over the mark, holds for a
  // beat, shrinks away, holds again. Animated every frame (rather than sampled
  // on the shared beat) so it stays smooth at this size.
  SequentialAnimation {
    running: root.revealing
    loops: Animation.Infinite

    NumberAnimation {
      target: root
      property: "reveal"
      from: 0
      to: 1
      duration: 380
      easing.type: Easing.OutCubic
    }
    PauseAnimation { duration: 110 }
    NumberAnimation {
      target: root
      property: "reveal"
      from: 1
      to: 0
      duration: 340
      easing.type: Easing.InOutCubic
    }
    PauseAnimation { duration: 110 }
  }
  onRevealingChanged: if (!revealing) reveal = 1
  // Still (Motion at Light or Off): a small dot says it's at work.
  Rectangle {
    visible: root.working && !root.needs && !Motion.ambient
    width: Math.max(4, Math.round(root.size * 0.3))
    height: width
    radius: width / 2
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: -width / 3
    anchors.bottomMargin: -width / 3
    color: root.green
    border.width: 1
    border.color: root.surface
  }
}
