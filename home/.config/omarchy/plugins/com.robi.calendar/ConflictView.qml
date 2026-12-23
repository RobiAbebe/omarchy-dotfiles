import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Explicit three-way conflict resolution. The sync engine refuses to guess:
// what is here is the same decision the CLI exposes, with both versions shown.
Item {
  id: root

  property var api: null
  property bool opened: false
  property var conflicts: []
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  property var items: []
  property bool loading: false
  property string busyKey: ""
  property string errorText: ""

  signal changed()
  signal closed()

  visible: opened
  z: 115
  focus: opened

  Keys.onEscapePressed: root.closed()

  function load() {
    loading = true
    errorText = ""
    api.request("conflicts.list", {}, function(err, data) {
      root.loading = false
      if (err) {
        root.errorText = err.message
        return
      }
      root.items = data || []
    })
  }

  function resolve(eventId, choice) {
    busyKey = String(eventId) + ":" + choice
    errorText = ""
    api.request("conflicts.resolve", { event_id: eventId, choice: choice }, function(err, data) {
      root.busyKey = ""
      if (err) {
        root.errorText = err.message
        return
      }
      var out = []
      for (var i = 0; i < root.items.length; i++) {
        if (Number(root.items[i].event_id) !== Number(eventId)) out.push(root.items[i])
      }
      root.items = out
      root.changed()
    })
  }

  onOpenedChanged: {
    if (!opened) return
    load()
    Qt.callLater(function() { root.forceActiveFocus() })
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(0, 0, 0, 0.56)

    MouseArea { anchors.fill: parent; onClicked: root.closed() }
  }

  Rectangle {
    id: card
    width: Math.min(parent.width - Style.space(28), Style.space(720))
    height: Math.min(parent.height - Style.space(20), Style.space(640))
    anchors.centerIn: parent
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: 1
    border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.22)

    MouseArea { anchors.fill: parent; onClicked: {} }

    Keys.onEscapePressed: root.closed()

    Column {
      anchors.fill: parent
      anchors.margins: Style.space(16)
      spacing: Style.space(10)

      Row {
        width: parent.width
        height: Style.space(30)

        Column {
          width: parent.width - closeBtn.width - Style.space(8)

          Text {
            text: "SYNC CONFLICTS"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            font.bold: true
          }

          Text {
            text: "Choose the version to keep. Nothing is overwritten until you do."
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        Button {
          id: closeBtn
          anchors.verticalCenter: parent.verticalCenter
          text: "×"
          fontSize: Style.font.heading
          horizontalPadding: Style.space(8)
          verticalPadding: Style.space(1)
          foreground: root.dim
          accent: root.accent
          onClicked: root.closed()
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      Flickable {
        id: listFlick
        width: parent.width
        height: card.height - Style.space(126)
        contentWidth: width
        contentHeight: listColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

        Column {
          id: listColumn
          width: listFlick.width
          spacing: Style.space(10)

          Text {
            visible: root.loading
            width: parent.width
            topPadding: Style.space(24)
            horizontalAlignment: Text.AlignHCenter
            text: "Checking conflicts…"
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.subtitle
          }

          Text {
            visible: !root.loading && root.items.length === 0
            width: parent.width
            topPadding: Style.space(40)
            horizontalAlignment: Text.AlignHCenter
            text: "Everything is in sync."
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
          }

          Repeater {
            model: root.items

            delegate: Rectangle {
              id: conflictCard
              required property var modelData
              required property int index

              width: listColumn.width
              height: inner.implicitHeight + Style.space(22)
              radius: Math.min(Style.cornerRadius, Style.space(3))
              color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.035)
              border.width: 1
              border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.11)

              Column {
                id: inner
                x: Style.space(12)
                y: Style.space(10)
                width: parent.width - Style.space(24)
                spacing: Style.space(7)

                Text {
                  width: parent.width
                  text: conflictCard.modelData.summary || "(No title)"
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.subtitle
                  font.bold: true
                  elide: Text.ElideRight
                }

                Text {
                  width: parent.width
                  text: Model.conflictReason(conflictCard.modelData.reason)
                  color: root.urgent
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  wrapMode: Text.WordWrap
                }

                Row {
                  width: parent.width
                  spacing: Style.space(8)

                  Column {
                    width: (parent.width - Style.space(8)) / 2
                    spacing: Style.space(1)

                    FieldLabel { text: "YOUR COPY"; tint: root.dim; family: root.fontFamily }

                    Text {
                      width: parent.width
                      text: Model.whenText(conflictCard.modelData.local, root.use24)
                      color: root.foreground
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      wrapMode: Text.WordWrap
                    }

                    Text {
                      width: parent.width
                      text: conflictCard.modelData.local ? (conflictCard.modelData.local.summary || "") : ""
                      color: root.dim
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }
                  }

                  Column {
                    width: (parent.width - Style.space(8)) / 2
                    spacing: Style.space(1)

                    FieldLabel { text: "GOOGLE COPY"; tint: root.dim; family: root.fontFamily }

                    Text {
                      width: parent.width
                      text: conflictCard.modelData.remote
                        ? Model.whenText(conflictCard.modelData.remote, root.use24)
                        : "Deleted in Google Calendar"
                      color: conflictCard.modelData.remote ? root.foreground : root.urgent
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      wrapMode: Text.WordWrap
                    }

                    Text {
                      width: parent.width
                      text: conflictCard.modelData.remote ? (conflictCard.modelData.remote.summary || "") : ""
                      color: root.dim
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }
                  }
                }

                Row {
                  width: parent.width
                  spacing: Style.space(5)

                  Button {
                    text: root.busyKey === String(conflictCard.modelData.event_id) + ":local" ? "KEEPING…" : "KEEP MINE"
                    bordered: true
                    fontSize: Style.font.caption
                    foreground: root.foreground
                    accent: root.accent
                    onClicked: root.resolve(conflictCard.modelData.event_id, "local")
                  }

                  Button {
                    text: root.busyKey === String(conflictCard.modelData.event_id) + ":google" ? "KEEPING…" : "KEEP GOOGLE"
                    bordered: true
                    fontSize: Style.font.caption
                    foreground: root.foreground
                    accent: root.accent
                    onClicked: root.resolve(conflictCard.modelData.event_id, "google")
                  }

                  Button {
                    visible: !!conflictCard.modelData.remote
                    text: root.busyKey === String(conflictCard.modelData.event_id) + ":duplicate" ? "COPYING…" : "KEEP BOTH"
                    fontSize: Style.font.caption
                    foreground: root.foreground
                    accent: root.accent
                    tooltipText: "Keep your copy as a new event and accept the Google version here"
                    onClicked: root.resolve(conflictCard.modelData.event_id, "duplicate")
                  }
                }
              }
            }
          }
        }
      }

      Text {
        visible: root.errorText !== ""
        width: parent.width
        text: root.errorText
        color: root.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
      }
    }
  }
}
