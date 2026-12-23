import QtQuick
import Quickshell
import Quickshell.Io

// Thin JSON-RPC client for the local omarchy-calendar daemon.
//
// One persistent Unix socket carries all requests. If the daemon is not up yet
// we ask systemd to start it, keep the requests queued, and retry the socket
// with a small backoff. No credentials ever cross this boundary: the daemon
// owns OAuth and returns only presentation data.
QtObject {
  id: root

  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || (Quickshell.env("HOME") + "/.local/share/omarchy-calendar/runtime")
  readonly property string socketPath: runtimeDir + "/omarchy-calendar/daemon.sock"

  property bool connected: socket.connected
  property bool starting: false
  property string lastError: ""
  property int connectionRevision: 0

  property var pending: ({})
  property var queue: []
  property int nextId: 1
  property int retryDelay: 600

  signal connectionChanged(bool connected)

  function request(method, params, callback) {
    var id = root.nextId++
    root.pending[id] = {
      method: method,
      callback: callback || null,
      sentMs: Date.now()
    }
    var message = JSON.stringify({ id: id, method: method, params: params || {} }) + "\n"
    if (socket.connected) {
      socket.write(message)
      socket.flush()
    } else {
      root.queue.push(message)
      root.ensureDaemon()
      root.connectSocket()
    }
    return id
  }

  function connectSocket() {
    if (socket.connected) return
    socket.connected = true
  }

  function ensureDaemon() {
    if (root.starting) return
    root.starting = true
    startTimer.start()
  }

  function handleLine(line) {
    var text = String(line || "").trim()
    if (!text) return
    var payload
    try { payload = JSON.parse(text) } catch (e) {
      root.lastError = "Malformed daemon response"
      return
    }
    var record = root.pending[payload.id]
    if (!record) return
    delete root.pending[payload.id]
    root.lastError = payload.ok ? "" : String((payload.error && payload.error.message) || "Request failed")
    if (record.callback) {
      if (payload.ok) record.callback(null, payload.result)
      else record.callback({
        message: root.lastError,
        code: String((payload.error && payload.error.code) || "error")
      }, null)
    }
  }

  function flushQueue() {
    var copy = root.queue
    root.queue = []
    for (var i = 0; i < copy.length; i++) {
      socket.write(copy[i])
    }
    socket.flush()
  }

  function expirePending() {
    var now = Date.now()
    var next = ({})
    var changed = false
    for (var key in root.pending) {
      var record = root.pending[key]
      if (now - record.sentMs > 45000) {
        changed = true
        if (record.callback) record.callback({ message: "Calendar service timed out", code: "timeout" }, null)
      } else {
        next[key] = record
      }
    }
    if (changed) root.pending = next
  }

  property Socket socket: Socket {
    id: socket
    path: root.socketPath
    parser: SplitParser {
      onRead: function(line) { root.handleLine(line) }
    }
    onConnectionStateChanged: {
      root.connectionRevision++
      root.connected = socket.connected
      if (socket.connected) {
        root.retryDelay = 600
        root.lastError = ""
        root.flushQueue()
      } else {
        reconnectTimer.interval = root.retryDelay
        root.retryDelay = Math.min(8000, Math.round(root.retryDelay * 1.7))
        reconnectTimer.restart()
      }
      root.connectionChanged(socket.connected)
    }
    onError: function(error) {
      root.lastError = "Calendar service is not reachable"
    }
  }

  property Timer reconnectTimer: Timer {
    interval: 600
    repeat: false
    onTriggered: {
      if (!socket.connected) {
        root.connectSocket()
        root.ensureDaemon()
      }
    }
  }

  property Timer startTimer: Timer {
    interval: 1500
    repeat: false
    onTriggered: {
      serviceProc.running = true
    }
  }

  property Process serviceProc: Process {
    id: serviceProc
    command: ["systemctl", "--user", "start", "omarchy-calendar.service"]
    onExited: function(code) {
      root.starting = false
      reconnectTimer.interval = root.retryDelay
      reconnectTimer.restart()
    }
  }

  property Timer watchdog: Timer {
    interval: 5000
    running: true
    repeat: true
    onTriggered: root.expirePending()
  }

  Component.onCompleted: {
    root.connectSocket()
    root.ensureDaemon()
  }
}
