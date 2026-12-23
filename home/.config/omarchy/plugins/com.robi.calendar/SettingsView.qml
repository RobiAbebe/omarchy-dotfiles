import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Everything that is configuration rather than calendar: account, OAuth app,
// display preferences, defaults, polling, and the escape hatches. Preferences
// are edited as a draft and committed with one button, so a half-typed value
// never changes live behaviour.
Item {
  id: root

  property var api: null
  property var appSettings: ({})
  property var auth: ({})
  property var sync: ({})
  property var calendars: []
  property bool opened: false
  property string logPath: ""

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  readonly property color hoverFill: Style.hoverFillFor(foreground, accent)

  property string weekStartValue: "1"
  property string timeFormatValue: "24h"
  property bool weekNumbersValue: true
  property bool notificationsValue: true
  property bool declinedValue: false
  property string timezoneValue: ""
  property string defaultCalendarValue: "local"
  property string durationValue: "30"
  property string reminderValue: "10"
  property string pollValue: "120"
  property string activePollValue: "20"
  property string clientIdValue: ""
  property string clientSecretValue: ""

  property bool prefsBusy: false
  property bool credentialsBusy: false
  property bool syncBusy: false
  property bool authPending: false
  property bool flash: false
  property string errorText: ""
  property string noticeText: ""

  signal changed()
  signal closed()
  signal disconnectRequested()

  focus: opened
  Keys.onEscapePressed: root.closed()

  readonly property var weekOptions: [
    { value: "1", label: "Monday" },
    { value: "0", label: "Sunday" },
    { value: "6", label: "Saturday" }
  ]
  readonly property var timeOptions: [
    { value: "24h", label: "24-hour (18:30)" },
    { value: "12h", label: "12-hour (6:30 PM)" }
  ]
  readonly property var durationOptions: [
    { value: "15", label: "15 minutes" },
    { value: "30", label: "30 minutes" },
    { value: "45", label: "45 minutes" },
    { value: "60", label: "1 hour" },
    { value: "90", label: "1.5 hours" },
    { value: "120", label: "2 hours" }
  ]
  readonly property var reminderOptions: [
    { value: "0", label: "At start" },
    { value: "5", label: "5 minutes before" },
    { value: "10", label: "10 minutes before" },
    { value: "15", label: "15 minutes before" },
    { value: "30", label: "30 minutes before" },
    { value: "60", label: "1 hour before" },
    { value: "1440", label: "1 day before" }
  ]
  readonly property var pollOptions: [
    { value: "60", label: "Every minute" },
    { value: "120", label: "Every 2 minutes" },
    { value: "300", label: "Every 5 minutes" },
    { value: "600", label: "Every 10 minutes" }
  ]
  readonly property var activePollOptions: [
    { value: "15", label: "Every 15 seconds" },
    { value: "20", label: "Every 20 seconds" },
    { value: "30", label: "Every 30 seconds" },
    { value: "60", label: "Every minute" }
  ]
  readonly property var calendarOptions: {
    var out = []
    for (var i = 0; i < (calendars || []).length; i++) {
      var cal = calendars[i]
      if (cal.access_role === "owner" || cal.access_role === "writer")
        out.push({ value: cal.id, label: cal.summary })
    }
    return out
  }

  function setting(key, fallback) {
    var value = appSettings ? appSettings[key] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function load() {
    weekStartValue = String(setting("week_start", 1))
    timeFormatValue = String(setting("time_format", "24h"))
    weekNumbersValue = setting("show_week_numbers", true) !== false
    notificationsValue = setting("notifications_enabled", true) !== false
    declinedValue = setting("show_declined", false) === true
    timezoneValue = String(setting("display_timezone", ""))
    defaultCalendarValue = String(setting("default_calendar_id", "local"))
    durationValue = String(setting("default_duration_minutes", 30))
    reminderValue = String(setting("default_reminder_minutes", 10))
    pollValue = String(setting("poll_interval_seconds", 120))
    activePollValue = String(setting("active_poll_interval_seconds", 20))
    var google = (appSettings && appSettings.google) ? appSettings.google : {}
    clientIdValue = String(google.client_id || "")
    clientSecretValue = ""
    authPending = !!(auth && auth.flow_pending)
    errorText = ""
    noticeText = ""
    flash = false
  }

  function ago(ms) {
    var value = Number(ms || 0)
    if (!value) return "never"
    var delta = Math.max(0, Date.now() - value) / 1000
    if (delta < 60) return Math.floor(delta) + "s ago"
    if (delta < 3600) return Math.floor(delta / 60) + "m ago"
    if (delta < 86400) return Math.floor(delta / 3600) + "h ago"
    return Math.floor(delta / 86400) + "d ago"
  }

  function syncSummary() {
    if (!auth || !auth.connected) return "Not connected · events stay on this device"
    var state = String((sync && sync.state) || "idle")
    if (state === "syncing") return "Syncing with Google…"
    if (sync && sync.error) return String(sync.error)
    var pending = Number((sync && sync.pending) || 0)
    var conflicts = Number((sync && sync.conflicts) || 0)
    var text = "Last synced " + ago(sync ? sync.last_success_ms : 0)
    if (pending > 0) text += " · " + pending + " pending"
    if (conflicts > 0) text += " · " + conflicts + " conflicts"
    return text
  }

  function savePreferences() {
    if (prefsBusy) return
    prefsBusy = true
    errorText = ""
    noticeText = ""
    api.request("settings.update", {
      week_start: Number(weekStartValue),
      time_format: timeFormatValue,
      show_week_numbers: weekNumbersValue,
      show_declined: declinedValue,
      notifications_enabled: notificationsValue,
      display_timezone: timezoneValue.trim(),
      default_calendar_id: defaultCalendarValue,
      default_duration_minutes: Number(durationValue),
      default_reminder_minutes: Number(reminderValue),
      poll_interval_seconds: Number(pollValue),
      active_poll_interval_seconds: Number(activePollValue)
    }, function(err, result) {
      root.prefsBusy = false
      if (err) {
        root.errorText = err.message
        return
      }
      root.noticeText = "Preferences saved."
      root.flash = true
      flashTimer.restart()
      root.changed()
    })
  }

  function saveCredentials(callback) {
    if (credentialsBusy) return
    var clientId = String(clientIdValue || "").trim()
    if (clientId === "") {
      errorText = "Paste the Google OAuth client ID first."
      if (callback) callback(false)
      return
    }
    credentialsBusy = true
    errorText = ""
    api.request("settings.update", {
      client_id: clientId,
      client_secret: String(clientSecretValue || "")
    }, function(err, result) {
      root.credentialsBusy = false
      if (err) {
        root.errorText = err.message
        if (callback) callback(false)
        return
      }
      root.clientSecretValue = ""
      root.noticeText = "Google OAuth credentials saved."
      root.flash = true
      flashTimer.restart()
      root.changed()
      if (callback) callback(true)
    })
  }

  function startAuth() {
    errorText = ""
    authPending = true
    api.request("auth.start", {}, function(err, result) {
      if (err) {
        root.authPending = false
        root.errorText = err.message
        return
      }
      root.noticeText = "Finish the sign-in in your browser."
    })
  }

  function connectGoogle() {
    if (String(clientIdValue || "").trim() === "") {
      errorText = "Paste a Google OAuth client ID below, then save it."
      return
    }
    saveCredentials(function(ok) { if (ok) root.startAuth() })
  }

  function checkAuth() {
    api.request("auth.status", {}, function(err, result) {
      if (err || !result) return
      if (result.connected) {
        root.authPending = false
        root.errorText = ""
        root.noticeText = "Google account connected."
        root.flash = true
        flashTimer.restart()
        root.changed()
        return
      }
      if (result.flow_error) {
        root.authPending = false
        root.errorText = String(result.flow_error)
      }
    })
  }

  function syncNow(full) {
    if (syncBusy) return
    syncBusy = true
    errorText = ""
    api.request("sync.now", { full: !!full }, function(err, result) {
      root.syncBusy = false
      if (err) {
        root.errorText = err.message
        return
      }
      var payload = (result && result.result) ? result.result : {}
      if (payload.ok === false) {
        root.errorText = payload.error || payload.reason || "Sync did not finish."
        return
      }
      root.noticeText = full ? "Full resync finished." : "Sync finished."
      root.flash = true
      flashTimer.restart()
      root.changed()
    })
  }

  onOpenedChanged: {
    if (!opened) return
    load()
    Qt.callLater(function() { root.forceActiveFocus() })
  }

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: width
    contentHeight: page.implicitHeight + Style.space(32)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

    Column {
      id: page
      width: flick.width - Style.space(48)
      x: Style.space(24)
      topPadding: Style.space(8)
      spacing: Style.space(11)

      Row {
        width: parent.width
        height: Style.space(34)

        Column {
          width: parent.width - backBtn.width - Style.space(8)

          Text {
            text: "SETTINGS"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            font.bold: true
          }

          Text {
            text: "Account, Google access, display and defaults"
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        Button {
          id: backBtn
          anchors.verticalCenter: parent.verticalCenter
          text: "BACK TO CALENDAR"
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.closed()
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ------------------------------------------------------------- account
      FieldLabel { text: "GOOGLE ACCOUNT"; tint: root.dim; family: root.fontFamily }

      Row {
        width: parent.width
        spacing: Style.space(9)

        Rectangle {
          width: Style.space(8)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: (root.auth && root.auth.connected)
            ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.9)
            : Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.55)
        }

        Column {
          width: parent.width - Style.space(18)
          spacing: Style.space(1)

          Text {
            text: (root.auth && root.auth.connected)
              ? (root.auth.name || root.auth.email || "Connected")
              : "No Google account connected"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.subtitle
            font.bold: true
            elide: Text.ElideRight
            width: parent.width
          }

          Text {
            width: parent.width
            text: {
              if (root.auth && root.auth.connected)
                return (root.auth.email ? root.auth.email + " · " : "") + root.syncSummary()
              return root.syncSummary()
            }
            color: (root.sync && root.sync.error) ? root.urgent : root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(6)

        Button {
          visible: !!(root.auth && root.auth.connected)
          text: root.syncBusy ? "SYNCING…" : "SYNC NOW"
          selected: true
          bordered: true
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.syncNow(false)
        }

        Button {
          visible: !!(root.auth && root.auth.connected)
          text: "FULL RESYNC"
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          tooltipText: "Discard sync tokens and download every selected calendar again"
          onClicked: root.syncNow(true)
        }

        Button {
          visible: !!(root.auth && root.auth.connected)
          text: "DISCONNECT"
          fontSize: Style.font.caption
          foreground: root.urgent
          accent: root.urgent
          onClicked: root.disconnectRequested()
        }

        Button {
          visible: !(root.auth && root.auth.connected)
          text: root.authPending ? "WAITING FOR BROWSER…" : "CONNECT GOOGLE"
          selected: true
          bordered: true
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.connectGoogle()
        }
      }

      Text {
        visible: root.authPending
        width: parent.width
        text: "A browser window opened for Google sign-in. This panel will notice as soon as the callback completes."
        color: root.accent
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ---------------------------------------------------------- oauth app
      FieldLabel { text: "GOOGLE OAUTH APP"; tint: root.dim; family: root.fontFamily }

      Text {
        width: parent.width
        text: "Create an OAuth client of type “Desktop app” in Google Cloud, enable the Google Calendar API, and paste its ID and secret here. Credentials live in ~/.config/omarchy-calendar/client.json with 0600 permissions. See SETUP-GOOGLE.md for the exact steps."
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        lineHeight: 1.35
      }

      Column {
        width: parent.width
        spacing: Style.space(3)

        FieldLabel { text: "CLIENT ID"; tint: root.dim; family: root.fontFamily }

        TextField {
          width: parent.width
          foreground: root.foreground
          accent: root.accent
          font.family: root.fontFamily
          placeholderText: "1234567890-…apps.googleusercontent.com"
          text: root.clientIdValue
          onTextChanged: root.clientIdValue = text
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(3)

        FieldLabel { text: "CLIENT SECRET"; tint: root.dim; family: root.fontFamily }

        TextField {
          width: parent.width
          password: true
          foreground: root.foreground
          accent: root.accent
          font.family: root.fontFamily
          placeholderText: root.auth && root.auth.configured ? "Saved — leave blank to keep" : "GOCSPX-…"
          text: root.clientSecretValue
          onTextChanged: root.clientSecretValue = text
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(6)

        Button {
          text: root.credentialsBusy ? "SAVING…" : "SAVE CREDENTIALS"
          selected: true
          bordered: true
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.saveCredentials(null)
        }

        Button {
          visible: !!(root.auth && root.auth.connected)
          text: "RECONNECT"
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.connectGoogle()
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ---------------------------------------------------------- preferences
      FieldLabel { text: "DISPLAY"; tint: root.dim; family: root.fontFamily }

      Row {
        width: parent.width
        spacing: Style.space(10)

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "WEEK STARTS ON"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.weekStartValue
            options: root.weekOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.weekStartValue = value }
          }
        }

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "TIME FORMAT"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.timeFormatValue
            options: root.timeOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.timeFormatValue = value }
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(10)

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "DISPLAY TIMEZONE"; tint: root.dim; family: root.fontFamily }
          TextField {
            width: parent.width
            foreground: root.foreground
            accent: root.accent
            font.family: root.fontFamily
            placeholderText: "Europe/Berlin"
            text: root.timezoneValue
            onTextChanged: root.timezoneValue = text
          }
        }

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "DEFAULT CALENDAR"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.defaultCalendarValue
            options: root.calendarOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.defaultCalendarValue = value }
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(10)

        Toggle {
          width: (parent.width - Style.space(10)) / 2
          label: "ISO week numbers"
          description: "Show W01 beside each month row."
          checked: root.weekNumbersValue
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: root.weekNumbersValue = !root.weekNumbersValue
        }

        Toggle {
          width: (parent.width - Style.space(10)) / 2
          label: "Omarchy notifications"
          description: "Send event reminders through the shell."
          checked: root.notificationsValue
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onClicked: root.notificationsValue = !root.notificationsValue
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ------------------------------------------------------------- defaults
      FieldLabel { text: "NEW EVENT DEFAULTS"; tint: root.dim; family: root.fontFamily }

      Row {
        width: parent.width
        spacing: Style.space(10)

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "DURATION"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.durationValue
            options: root.durationOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.durationValue = value }
          }
        }

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "REMINDER"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.reminderValue
            options: root.reminderOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.reminderValue = value }
          }
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // ------------------------------------------------------------- advanced
      FieldLabel { text: "SYNC CADENCE"; tint: root.dim; family: root.fontFamily }

      Text {
        width: parent.width
        text: "Google Calendar has no push webhook without a public server, so this client polls incrementally with sync tokens. Background polls are cheap; the active interval applies while the panel is open."
        color: root.dim
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        lineHeight: 1.35
      }

      Row {
        width: parent.width
        spacing: Style.space(10)

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "BACKGROUND POLL"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.pollValue
            options: root.pollOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.pollValue = value }
          }
        }

        Column {
          width: (parent.width - Style.space(10)) / 2
          spacing: Style.space(3)
          FieldLabel { text: "ACTIVE POLL"; tint: root.dim; family: root.fontFamily }
          Dropdown {
            width: parent.width
            showLabel: false
            value: root.activePollValue
            options: root.activePollOptions
            foreground: root.foreground
            accent: root.accent
            fontFamily: root.fontFamily
            onChanged: function(value) { root.activePollValue = value }
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Button {
          text: root.prefsBusy ? "SAVING…" : "SAVE PREFERENCES"
          selected: true
          bordered: true
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.savePreferences()
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - Style.space(180)
          text: root.flash ? root.noticeText : "Changes apply after saving."
          color: root.flash ? root.accent : root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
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

      Text {
        width: parent.width
        topPadding: Style.space(4)
        text: "Daemon log: " + (root.logPath || "~/.local/state/omarchy-calendar/calendar.log") +
              "\nTokens: libsecret when available, otherwise a 0600 file. Nothing is ever sent anywhere except Google's API."
        color: Qt.rgba(root.dim.r, root.dim.g, root.dim.b, 0.8)
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        lineHeight: 1.35
      }
    }
  }

  Timer {
    id: flashTimer
    interval: 4500
    repeat: false
    onTriggered: root.flash = false
  }

  Timer {
    interval: 1400
    repeat: true
    running: root.opened && root.authPending
    onTriggered: root.checkAuth()
  }
}
