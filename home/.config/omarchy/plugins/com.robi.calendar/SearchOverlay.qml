import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Search across every cached calendar, including recurring masters. Results
// stay local and instant; no network round trip is needed to find an event.
Item {
  id: root

  property var api: null
  property bool opened: false
  property bool use24: true

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)
  readonly property color selectedFill: Style.selectedFillFor(foreground, accent)

  property string query: ""
  property var results: []
  property bool searching: false
  property string errorText: ""
  property int selectedIndex: 0
  property int requestSeq: 0

  signal eventChosen(var event)
  signal closed()

  visible: opened
  z: 110
  focus: opened

  function searchNow() {
    var text = String(query || "").trim()
    if (text === "") {
      results = []
      errorText = ""
      searching = false
      return
    }
    var seq = ++requestSeq
    searching = true
    errorText = ""
    api.request("events.search", { q: text, limit: 60 }, function(err, data) {
      if (seq !== root.requestSeq) return
      root.searching = false
      if (err) {
        root.results = []
        root.errorText = err.message
        return
      }
      root.results = data || []
      root.selectedIndex = 0
    })
  }

  function choose(index) {
    if (index < 0 || index >= results.length) return
    eventChosen(results[index])
  }

  onOpenedChanged: if (opened) {
    query = ""
    results = []
    errorText = ""
    selectedIndex = 0
    Qt.callLater(function() { input.forceActiveFocus() })
  }

  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(0, 0, 0, 0.56)

    MouseArea { anchors.fill: parent; onClicked: root.closed() }
  }

  Rectangle {
    id: card
    width: Math.min(parent.width - Style.space(28), Style.space(650))
    height: Math.min(parent.height - Style.space(28), Style.space(560))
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
        spacing: Style.space(8)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "SEARCH"
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          font.letterSpacing: 0.9
        }

        Item { width: parent.width - Style.space(120); height: 1 }

        Button {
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

      TextField {
        id: input
        width: parent.width
        foreground: root.foreground
        accent: root.accent
        font.family: root.fontFamily
        placeholderText: "Search titles, notes, locations…"
        text: root.query
        onTextChanged: {
          root.query = text
          debounce.restart()
        }
        Keys.onEscapePressed: root.closed()
        Keys.onDownPressed: {
          if (root.results.length > 0) {
            root.selectedIndex = Math.min(root.results.length - 1, root.selectedIndex + 1)
            resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
          }
        }
        Keys.onUpPressed: {
          if (root.results.length > 0) {
            root.selectedIndex = Math.max(0, root.selectedIndex - 1)
            resultList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
          }
        }
        Keys.onReturnPressed: root.choose(root.selectedIndex)
        Keys.onEnterPressed: root.choose(root.selectedIndex)
      }

      Row {
        width: parent.width
        height: Style.space(20)

        Text {
          text: root.searching ? "Searching…" : (root.results.length > 0
            ? Model.plural(root.results.length, "result", "results")
            : (root.query !== "" && root.errorText === "" ? "No matches" : "Type to search cached events"))
          color: root.errorText !== "" ? root.urgent : root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      ListView {
        id: resultList
        width: parent.width
        height: Math.max(Style.space(90), card.height - Style.space(168))
        clip: true
        model: root.results
        spacing: Style.space(2)
        boundsBehavior: Flickable.StopAtBounds

        Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

        delegate: Rectangle {
          id: resultRow
          required property var modelData
          required property int index

          width: resultList.width
          height: Style.space(48)
          radius: Math.min(Style.cornerRadius, Style.space(3))
          color: index === root.selectedIndex ? root.selectedFill
            : rowMouse.containsMouse ? root.hoverFill : "transparent"

          Rectangle {
            x: Style.space(3)
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(2)
            height: Style.space(28)
            radius: 1
            color: Model.eventColor(resultRow.modelData)
          }

          Column {
            anchors.left: parent.left
            anchors.leftMargin: Style.space(12)
            anchors.right: parent.right
            anchors.rightMargin: Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(1)

            Text {
              width: parent.width
              text: resultRow.modelData.summary
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
            }

            Text {
              width: parent.width
              text: Model.eventWhenText(resultRow.modelData, root.use24) + "  ·  " +
                    resultRow.modelData.calendar_name
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }
          }

          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
              root.selectedIndex = index
              root.choose(index)
            }
          }
        }
      }

      Text {
        visible: root.results.length === 0 && root.query !== "" && !root.searching && root.errorText !== ""
        width: parent.width
        text: root.errorText
        color: root.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
      }
    }
  }

  Timer {
    id: debounce
    interval: 220
    repeat: false
    onTriggered: root.searchNow()
  }
}
