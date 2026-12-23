pragma Singleton
import QtQuick

// How much the widget moves. Bar.qml sets `level` from the editor's Motion
// choice (Auto picks Light on a machine with 4 GB of memory or less, or 2
// processor threads or fewer, and Off when Omarchy's animations are off).
//
//   smooth  the working agent's reveal runs every frame
//   light   shorter opening and closing; the mark stays still
//   off     no motion at all: everything changes at once
QtObject {
  property string level: "smooth"

  // Multiplies every duration: 0 turns animations off.
  readonly property real scale: level === "off" ? 0 : (level === "light" ? 0.6 : 1)
  // The notch and corners opening, and closing (ms).
  readonly property int open: Math.round(180 * scale)
  readonly property int close: Math.round(140 * scale)
  // Things that move on their own: the working agent's reveal.
  readonly property bool ambient: level === "smooth"
}
