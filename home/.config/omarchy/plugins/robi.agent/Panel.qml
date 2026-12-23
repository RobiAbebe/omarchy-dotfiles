import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Ui

// The agent at work, in the bar: the mark from mike.notch, animated the same
// way. Idle shows the agent's own logo; working grows a circle over it; a
// session waiting on you turns it yellow and writes "needs you" beside it.
//
// agents.py is the notch's own session collector, bundled here so this widget
// stands on its own: Claude Code from ~/.claude/sessions, Codex from its
// rollout logs, the other CLIs by watching their terminals. It prints one
// JSON line per change.
BarWidget {
  id: root
  moduleName: "robi.agent"

  readonly property string script: Qt.resolvedUrl("agents.py").toString().replace(/^file:\/\//, "")
  // `omarchy default agent <name>` writes this file; watch its folder so a
  // change moves the leading mark straight away.
  readonly property string defaultsDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/defaults"

  property var raw: ({ sessions: [], counts: {} })
  // The agent `omarchy agent` starts: its mark stands in when nothing runs.
  property string defaultAgent: "claude"

  readonly property var sessions: Array.isArray(raw.sessions) ? raw.sessions : []
  readonly property var counts: raw.counts || ({})
  // Terminals whose window rang the bell (Hyprland's urgent flag): a non-Claude
  // agent that doesn't say what it's doing is waiting on you when it rings.
  readonly property var urgentWindows: {
    var out = ({})
    var list = Hyprland.toplevels ? Hyprland.toplevels.values : []
    for (var i = 0; i < list.length; i++) {
      var t = list[i]
      if (t && t.urgent && t.address) out["0x" + String(t.address).replace(/^0x/, "")] = true
    }
    return out
  }

  // Sessions with the bell folded in, most urgent first.
  readonly property var live: {
    var out = []
    for (var i = 0; i < sessions.length; i++) {
      var s = sessions[i]
      // Claude normally reports "needs you" itself; a process-detected Claude
      // (one that hasn't written a session file yet) still uses the bell.
      var genericClaude = s.agent === "claude" && String(s.id || "").indexOf("claude:") === 0
      if (s.agent && (s.agent !== "claude" || genericClaude) && s.window && urgentWindows[s.window]) {
        var copy = {}
        for (var k in s) copy[k] = s[k]
        copy.state = "needs"
        copy.reason = "bell"
        s = copy
      }
      out.push(s)
    }
    out.sort(function(a, b) {
      var order = { needs: 0, done: 1, working: 2, watching: 3, idle: 4 }
      return (a.state in order ? order[a.state] : 9) - (b.state in order ? order[b.state] : 9)
    })
    return out
  }

  // The session that matters most: one waiting on you, then one at work.
  readonly property var lead: {
    for (var i = 0; i < live.length; i++) if (live[i].state === "needs") return live[i]
    for (var j = 0; j < live.length; j++) {
      if (live[j].state === "working" || live[j].state === "watching") return live[j]
    }
    return { agent: defaultAgent, state: "idle" }
  }
  readonly property int liveNeeds: {
    var n = 0
    for (var i = 0; i < live.length; i++) if (live[i].state === "needs") n++
    return n
  }

  // Every running agent, one mark each: grouped by agent, waiting-on-you
  // first, then the ones at work, then the idle ones. An agent that is open
  // but sitting still still counts as running, so it gets a mark too.
  readonly property var agentGroups: {
    var order = { needs: 0, working: 1, watching: 1, done: 2, idle: 3 }
    var byAgent = ({})
    var out = []
    for (var i = 0; i < live.length; i++) {
      var s = live[i]
      if (!s || !(s.state in order)) continue
      var a = String(s.agent || "claude")
      if (!byAgent[a]) {
        byAgent[a] = { agent: a, name: String(s.agentName || a), state: s.state, count: 0 }
        out.push(byAgent[a])
      }
      byAgent[a].count++
      if (order[s.state] < order[byAgent[a].state]) byAgent[a].state = s.state
    }
    out.sort(function(x, y) { return order[x.state] - order[y.state] })
    return out
  }

  // The default agent's mark leads — the one `omarchy agent` starts, so the
  // bar always says which agent this machine runs — then every other agent
  // with a session, side by side. On a vertical bar only one mark fits.
  readonly property var shownMarks: {
    if (root.vertical)
      return [{ agent: root.lead.agent || root.defaultAgent, name: "", state: root.lead.state || "idle", count: 0 }]
    var groups = agentGroups
    var defaultGroup = null
    for (var i = 0; i < groups.length; i++)
      if (groups[i].agent === root.defaultAgent) defaultGroup = groups[i]
    var out = [defaultGroup || { agent: root.defaultAgent, name: "", state: "idle", count: 0 }]
    for (var j = 0; j < groups.length; j++)
      if (groups[j].agent !== root.defaultAgent) out.push(groups[j])
    return out
  }

  // Fixed status colours, resolved for the shell's own theme: "needs you"
  // stays yellow whatever the wallpaper does to the rest of the bar.
  readonly property bool dark: {
    var c = Color.background
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  }
  readonly property color yellow: dark ? "#ffd60a" : "#b8860b"

  // Hover: every running session, one line each — which agent, which session,
  // and what it is doing. Waiting-on-you first, then the ones at work.
  readonly property string tooltipText: {
    if (live.length === 0) return ""
    var lines = []
    var shown = Math.min(live.length, 8)
    for (var i = 0; i < shown; i++) {
      var s = live[i]
      var name = String(s.agentName || s.agent || "Agent")
      var label = String(s.label || "").replace(/\s+/g, " ").trim()
      if (label.length > 64) label = label.substring(0, 63).trim() + "…"
      // The collector's fallback label just repeats the agent and folder.
      var lower = label.toLowerCase()
      if (lower === name.toLowerCase() || lower.indexOf(name.toLowerCase() + " in ") === 0) label = ""
      var state = s.state === "needs" ? "needs you"
        : s.state === "done" ? "done"
        : (s.state === "working" || s.state === "watching") ? "working"
        : "idle"
      var line = name
      if (label) line += " · " + label
      line += " — " + state
      if (s.reason === "permission") line += " (permission)"
      lines.push(line)
    }
    if (live.length > shown) lines.push("+" + (live.length - shown) + " more")
    return lines.join("\n")
  }

  function openAgentsPanel() {
    if (root.bar && typeof root.bar.summonBarWidget === "function")
      root.bar.summonBarWidget("omarchy.agents")
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: sessionsProc
    running: true
    command: ["python3", "-I", "-B", root.script, "--interval", "1"]
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var data = JSON.parse(line)
          if (data && Array.isArray(data.sessions)) root.raw = data
        } catch (e) {}
      }
    }
    onExited: restartTimer.start()
  }
  Timer {
    id: restartTimer
    interval: 5000
    onTriggered: sessionsProc.running = true
  }

  function applyDefaultAgent(value) {
    var id = String(value || "").trim()
    if (id === "cursor-agent") id = "cursor"
    if (/^[a-z0-9-]{1,32}$/.test(id)) root.defaultAgent = id
  }

  // The file itself: `omarchy default agent <name>` rewrites it, which leaves
  // the folder's mtime alone. The folder is watched too, for the first time
  // it's set (or when it's removed and put back).
  FileView {
    id: defaultAgentFile
    path: root.defaultsDir + "/agent"
    watchChanges: true
    printErrors: false
    onLoaded: root.applyDefaultAgent(text())
    onFileChanged: reload()
  }
  FileView {
    path: root.defaultsDir
    watchChanges: true
    printErrors: false
    onFileChanged: defaultAgentFile.reload()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    hasVisualContent: true
    fixedWidth: root.vertical ? Style.bar.iconSlot : content.implicitWidth + Style.space(16)
    tooltipText: root.tooltipText
    onPressed: function(b) {
      if (b === Qt.LeftButton) root.openAgentsPanel()
    }
  }

  Row {
    id: content
    anchors.centerIn: button
    spacing: Style.space(7)

    // One mark per agent: the default agent first, then every other agent
    // with a session, waiting-on-you ones first.
    Repeater {
      model: root.shownMarks

      Row {
        required property var modelData
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(3)

        AgentMark {
          anchors.verticalCenter: parent.verticalCenter
          size: 16
          agent: parent.modelData.agent
          working: parent.modelData.state === "working" || parent.modelData.state === "watching"
          needs: parent.modelData.state === "needs"
        }

        // How many sessions of this agent, when more than one.
        Text {
          visible: parent.modelData.count > 1
          anchors.verticalCenter: parent.verticalCenter
          text: String(parent.modelData.count)
          textFormat: Text.PlainText
          color: root.bar ? root.bar.barForeground : Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.weight: Font.DemiBold
          font.features: { "tnum": 1 }
        }
      }
    }

    Text {
      visible: root.liveNeeds > 0 && !root.vertical
      anchors.verticalCenter: parent.verticalCenter
      text: root.liveNeeds === 1 ? "needs you" : root.liveNeeds + " need you"
      textFormat: Text.PlainText
      color: root.yellow
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.weight: Font.DemiBold
    }
  }
}
