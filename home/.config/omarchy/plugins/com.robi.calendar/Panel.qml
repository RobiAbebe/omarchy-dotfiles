import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Omarchy Calendar.
//
// The QML side is presentation only: every event, calendar, reminder and sync
// decision lives in the local daemon. This panel talks to it over a private
// Unix socket and never sees a Google token.
Panel {
  id: root

  moduleName: "com.robi.calendar"
  ipcTarget: "com.robi.calendar"
  manageIpc: false

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color urgent: bar ? bar.urgent : Commons.Color.urgent
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property color accent: Commons.Color.accent
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  // ------------------------------------------------------------------- state
  property var status: ({})
  property var events: []
  property var calendars: []
  property var selectedEvent: null

  property string view: "month"
  property var cursorDate: new Date()
  property var today: new Date()
  property double nowMs: Date.now()
  property int todayEventCount: 0

  property bool editorOpened: false
  property var editorEvent: null
  property var editorDate: new Date()
  property int editorMinutes: -1

  property bool quickAddOpened: false
  property string quickAddSeed: ""
  property int quickAddRevision: 0

  property bool searchOpened: false
  property bool settingsOpened: false
  property bool conflictsOpened: false

  property var pendingDelete: null
  property bool deleteOpened: false
  property bool disconnectOpened: false

  property int pendingEventId: 0
  property string errorText: ""
  property bool loadingEvents: false
  property int loadSeq: 0
  property int loadedStartMs: 0
  property int loadedEndMs: 0

  readonly property var auth: status.auth || ({})
  readonly property var sync: status.sync || ({})
  readonly property var appSettings: status.settings || ({})
  readonly property bool accountConnected: !!(auth && auth.connected)
  readonly property bool use24: String(appSettings.time_format || "24h") !== "12h"
  readonly property int weekStart: {
    var value = appSettings.week_start
    return value === undefined || value === null ? 1 : Number(value)
  }
  readonly property bool showWeekNumbers: appSettings.show_week_numbers !== false
  readonly property string timezone: String(appSettings.display_timezone || "")
  readonly property int defaultReminderMinutes: {
    var value = appSettings.default_reminder_minutes
    return value === undefined || value === null ? 10 : Number(value)
  }
  readonly property string defaultCalendarId: String(appSettings.default_calendar_id || "local")
  readonly property string logPath: String(status.log_path || "")

  readonly property var weekDayList: Model.weekDays(cursorDate, weekStart)
  readonly property var dayList: [{
    date: cursorDate,
    key: Model.dateKey(cursorDate),
    week: Model.isoWeek(cursorDate)
  }]

  readonly property string periodTitle: {
    if (view === "week") {
      var days = weekDayList
      return Model.rangeTitle(days[0].date, days[6].date) + ", " + days[6].date.getFullYear()
    }
    if (view === "day") return Model.dayTitle(cursorDate)
    if (view === "agenda") return "Agenda"
    return Model.monthTitle(cursorDate)
  }

  readonly property string periodSubtitle: {
    var unit = events.length === 1 ? "event" : "events"
    if (view === "month") return "W" + Model.isoWeek(cursorDate) + " · " + events.length + " " + unit + " in view"
    if (view === "week") return "W" + Model.isoWeek(cursorDate) + " · " + events.length + " " + unit
    if (view === "day") return "W" + Model.isoWeek(cursorDate) + " · " + events.length + " " + unit
    return events.length + " " + unit + " ahead"
  }

  readonly property string syncTone: accountConnected
    ? Model.syncTone(sync.state, sync.error, sync.pending)
    : "local"

  readonly property string accountLabel: {
    if (!accountConnected) return "local-first"
    return String(auth.email || auth.name || "Google")
  }

  readonly property string syncLabel: {
    if (!accountConnected) return "Local only · Google not connected"
    if (sync.state === "syncing") return "Syncing with Google…"
    if (sync.error) return "Sync problem · " + String(sync.error)
    var pending = Number(sync.pending || 0)
    if (pending > 0) return pending + (pending === 1 ? " change pending" : " changes pending")
    if (sync.last_success_ms) return "Synced " + ago(sync.last_success_ms)
    return "Ready to sync"
  }

  readonly property bool anyOverlay: editorOpened || searchOpened || quickAddOpened ||
    settingsOpened || conflictsOpened || deleteOpened || disconnectOpened

  function setting(name, fallback) {
    var value = appSettings ? appSettings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function ago(ms) {
    var value = Number(ms || 0)
    if (!value) return "never"
    var delta = Math.max(0, Number(nowMs) - value) / 1000
    if (delta < 60) return Math.floor(delta) + "s ago"
    if (delta < 3600) return Math.floor(delta / 60) + "m ago"
    if (delta < 86400) return Math.floor(delta / 3600) + "h ago"
    return Math.floor(delta / 86400) + "d ago"
  }

  function showError(message) {
    errorText = String(message || "")
    errorTimer.restart()
  }

  // ------------------------------------------------------------------- data
  function refreshAll(spinner) {
    api.request("status", {}, function(err, result) {
      if (err) {
        root.showError(err.message)
        root.loadEvents(spinner)
        return
      }
      root.status = result || ({})
      root.calendars = (result && result.calendars) ? result.calendars : []
      root.loadEvents(spinner)
    })
  }

  function loadEvents(spinner) {
    var range = Model.viewRange(view, cursorDate, weekStart)
    var seq = ++loadSeq
    if (spinner) loadingEvents = true
    api.request("events.range", { start: range.startMs, end: range.endMs }, function(err, result) {
      if (seq !== root.loadSeq) return
      root.loadingEvents = false
      if (err) {
        root.showError(err.message)
        return
      }
      root.events = (result && result.events) ? result.events : []
      root.loadedStartMs = range.startMs
      root.loadedEndMs = range.endMs
      root.refreshSelected()
    })
  }

  function refreshSelected() {
    if (!selectedEvent) return
    var found = null
    for (var i = 0; i < events.length; i++) {
      var event = events[i]
      if (Number(event.id) !== Number(selectedEvent.id)) continue
      if (selectedEvent.occurrence_start_ms !== null && selectedEvent.occurrence_start_ms !== undefined) {
        if (Number(event.occurrence_start_ms) === Number(selectedEvent.occurrence_start_ms)) {
          found = event
          break
        }
      } else if (event.occurrence_start_ms === null || event.occurrence_start_ms === undefined) {
        found = event
        break
      } else {
        found = event
        break
      }
    }
    if (found) selectedEvent = found
  }

  function loadTodayCount() {
    var start = Model.startOfDay(new Date()).getTime()
    api.request("events.range", { start: start, end: start + 86400000 }, function(err, result) {
      if (err) return
      root.todayEventCount = (result && result.events) ? result.events.length : 0
    })
  }

  function ensureRange(spinner) {
    var range = Model.viewRange(view, cursorDate, weekStart)
    if (range.startMs !== loadedStartMs || range.endMs !== loadedEndMs) loadEvents(!!spinner)
  }

  // ------------------------------------------------------------- navigation
  function setView(next) {
    if (view === next) return
    view = next
    loadEvents(true)
  }

  function selectDate(date) {
    cursorDate = date
    ensureRange(false)
  }

  function dayOpen(date) {
    cursorDate = date
    view = "day"
    loadEvents(true)
  }

  function shiftPeriod(delta) {
    if (view === "month") cursorDate = Model.addMonths(cursorDate, delta)
    else if (view === "week") cursorDate = Model.addDays(cursorDate, delta * 7)
    else if (view === "day") cursorDate = Model.addDays(cursorDate, delta)
    else cursorDate = Model.addDays(cursorDate, delta * 30)
    loadEvents(true)
  }

  function shiftMonth(delta) {
    cursorDate = Model.addMonths(cursorDate, delta)
    loadEvents(true)
  }

  function moveCursor(dx, dy) {
    if (view === "month") cursorDate = Model.addDays(cursorDate, dx + dy * 7)
    else if (view === "week") cursorDate = Model.addDays(cursorDate, dx * 7 + dy * 7)
    else cursorDate = Model.addDays(cursorDate, dx + dy)
    ensureRange(false)
  }

  function goToday() {
    cursorDate = new Date()
    today = new Date()
    ensureRange(false)
  }

  // ----------------------------------------------------------------- panels
  function closeTransient() {
    searchOpened = false
    quickAddOpened = false
    settingsOpened = false
    conflictsOpened = false
    editorOpened = false
    deleteOpened = false
    disconnectOpened = false
  }

  function openSearch() {
    closeTransient()
    searchOpened = true
  }

  function openSettings() {
    closeTransient()
    settingsOpened = true
  }

  function openConflicts() {
    closeTransient()
    conflictsOpened = true
  }

  function beginQuickAdd(text) {
    closeTransient()
    quickAddSeed = String(text || "")
    quickAddRevision++
    quickAddOpened = true
  }

  function toggleQuickAdd() {
    if (quickAddOpened) {
      quickAddOpened = false
      return
    }
    beginQuickAdd("")
  }

  function newEvent(date, minutes) {
    var day = date || cursorDate
    closeTransient()
    editorEvent = null
    editorDate = day
    editorMinutes = (minutes === undefined || minutes === null) ? -1 : Number(minutes)
    cursorDate = day
    editorOpened = true
  }

  function editEvent(event) {
    if (!event) return
    if (event.read_only) {
      showError("This calendar is read-only.")
      return
    }
    closeTransient()
    editorEvent = event
    editorDate = Model.dateFromMs(event.start_ms)
    editorMinutes = -1
    editorOpened = true
  }

  function openEventById(value) {
    var id = Number(value)
    if (!id || !isFinite(id)) return
    pendingEventId = id
    root.open()
    if (root.opened) Qt.callLater(loadPendingEvent)
  }

  function loadPendingEvent() {
    if (!pendingEventId) return
    var id = pendingEventId
    api.request("events.get", { id: id }, function(err, event) {
      root.pendingEventId = 0
      if (err) {
        root.showError(err.message)
        return
      }
      root.selectedEvent = event
      root.cursorDate = Model.dateFromMs(event.start_ms)
      root.ensureRange(false)
    })
  }

  function duplicateEvent(event) {
    if (!event) return
    api.request("events.duplicate", { id: event.id }, function(err, result) {
      if (err) {
        root.showError(err.message)
        return
      }
      root.selectedEvent = result
      root.refreshAll(false)
    })
  }

  function requestDelete(event, scope) {
    if (!event) return
    pendingDelete = { event: event, scope: scope || "series" }
    deleteOpened = true
  }

  function performDelete() {
    var pending = pendingDelete
    deleteOpened = false
    pendingDelete = null
    if (!pending || !pending.event) return
    var params = {
      id: pending.event.id,
      scope: pending.scope
    }
    if (pending.scope === "single") {
      params.occurrence_start_ms = pending.event.occurrence_start_ms
      params.instance_id = pending.event.instance_id || ""
    }
    api.request("events.delete", params, function(err, result) {
      if (err) {
        root.showError(err.message)
        return
      }
      if (root.selectedEvent && Number(root.selectedEvent.id) === Number(pending.event.id)) root.selectedEvent = null
      root.refreshAll(false)
      root.loadTodayCount()
    })
  }

  function toggleCalendar(id, selected) {
    api.request("calendars.update", { id: id, selected: selected }, function(err, result) {
      if (err) {
        root.showError(err.message)
        return
      }
      root.refreshAll(false)
      root.loadTodayCount()
    })
  }

  function performDisconnect() {
    disconnectOpened = false
    api.request("auth.disconnect", {}, function(err, result) {
      if (err) {
        root.showError(err.message)
        return
      }
      root.selectedEvent = null
      root.refreshAll(true)
      root.loadTodayCount()
    })
  }

  function syncNow() {
    api.request("sync.now", { full: false }, function(err, result) {
      if (err) {
        root.showError(err.message)
        return
      }
      root.refreshAll(true)
    })
  }

  // ---------------------------------------------------------------- lifecycle
  onOpenedChanged: {
    if (opened) {
      cursorDate = new Date()
      today = new Date()
      nowMs = Date.now()
      errorText = ""
      refreshAll(true)
      loadTodayCount()
      if (pendingEventId) Qt.callLater(loadPendingEvent)
      Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    } else {
      closeTransient()
      selectedEvent = null
      pendingEventId = 0
    }
  }

  onAnyOverlayChanged: if (!anyOverlay && opened) Qt.callLater(function() { keyCatcher.forceActiveFocus() })

  // Bar surface -------------------------------------------------------------
  visible: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Api {
    id: api
    onLastErrorChanged: if (api.lastError !== "" && root.opened) {
      root.showError(api.lastError)
    }
  }

  Rectangle {
    anchors.centerIn: button
    width: Style.space(18)
    height: Style.space(16)
    radius: Math.min(Style.cornerRadius, Style.space(3))
    color: "transparent"
    border.width: 1
    border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.42)
    opacity: root.todayEventCount > 0 ? 1 : 0.55
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: Model.pad(root.today.getDate())
    fontFamily: root.fontFamily
    fontSize: Style.font.bodySmall
    tooltipText: root.todayEventCount === 0
      ? "Omarchy Calendar"
      : "Omarchy Calendar · " + root.todayEventCount +
        (root.todayEventCount === 1 ? " event today" : " events today")
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) {
        root.open()
        root.openSettings()
      } else if (buttonCode === Qt.MiddleButton) {
        root.open()
        root.beginQuickAdd("")
      } else {
        root.toggle()
      }
    }
  }

  Rectangle {
    visible: root.todayEventCount > 0
    anchors.horizontalCenter: button.horizontalCenter
    anchors.bottom: button.bottom
    anchors.bottomMargin: Style.space(1)
    width: Style.space(3)
    height: width
    radius: width / 2
    color: root.accent
  }

  IpcHandler {
    target: root.ipcTarget

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function openEvent(id: string): string { root.openEventById(id); return "ok" }
    function quickAdd(text: string): string {
      root.open()
      Qt.callLater(function() { root.beginQuickAdd(text) })
      return "ok"
    }
    function newEvent(): string {
      root.open()
      Qt.callLater(function() { root.newEvent(new Date(), -1) })
      return "ok"
    }
    function state(): string {
      return JSON.stringify({
        opened: root.opened,
        view: root.view,
        editor: root.editorOpened,
        quickAdd: root.quickAddOpened,
        settings: root.settingsOpened,
        selected: root.selectedEvent ? root.selectedEvent.id : 0,
        editorVisible: editorSheet.visible,
        editorSize: String(editorSheet.width) + "x" + String(editorSheet.height)
      })
    }
    function syncNow(): string {
      root.syncNow()
      return "ok"
    }
    function view(name: string): string {
      if (name === "month" || name === "week" || name === "day" || name === "agenda")
        root.setView(name)
      return "ok"
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: root.editorOpened ? null : keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(1080))
    contentHeight: panel.fittedContentHeight(Style.space(744), Style.space(820))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: root.anyOverlay

      onMoveRequested: function(dx, dy) { root.moveCursor(dx, dy) }
      onActivateRequested: root.selectedEvent ? root.editEvent(root.selectedEvent) : root.newEvent(root.cursorDate, -1)
      onCloseRequested: {
        if (root.selectedEvent) root.selectedEvent = null
        else root.close()
      }
      onDeleteRequested: {
        var event = root.selectedEvent
        if (!event) return
        var single = event.recurring && event.occurrence_start_ms !== null && event.occurrence_start_ms !== undefined
        root.requestDelete(event, single ? "single" : "series")
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text) {
        if (text === "m" || text === "M") root.setView("month")
        else if (text === "w" || text === "W") root.setView("week")
        else if (text === "d" || text === "D") root.setView("day")
        else if (text === "a" || text === "A") root.setView("agenda")
        else if (text === "t" || text === "T") root.goToday()
        else if (text === "/") root.openSearch()
        else if (text === "n" || text === "N") root.newEvent(root.cursorDate, -1)
        else if (text === "q" || text === "Q") root.toggleQuickAdd()
        else if (text === "s" || text === "S") root.openSettings()
        else if (text === "r" || text === "R") root.refreshAll(true)
        else if (text === "c" || text === "C") root.openConflicts()
      }

      Column {
        id: shell
        width: parent.width
        height: parent.height

        Header {
          id: header
          width: parent.width
          height: implicitHeight
          title: root.periodTitle
          subtitle: root.periodSubtitle
          view: root.view
          syncLabel: root.syncLabel
          syncTone: root.syncTone
          accountLabel: root.accountLabel
          loading: root.loadingEvents
          conflictCount: Number(root.sync.conflicts || 0)
          foreground: root.foreground
          dim: root.dim
          accent: root.accent
          urgent: root.urgent
          fontFamily: root.fontFamily
          onPrevious: root.shiftPeriod(-1)
          onNext: root.shiftPeriod(1)
          onTodayRequested: root.goToday()
          onViewSelected: function(next) { root.setView(next) }
          onSearchRequested: root.openSearch()
          onSettingsRequested: root.openSettings()
          onNewRequested: root.newEvent(root.cursorDate, -1)
          onConflictsRequested: root.openConflicts()
        }

        QuickAddBar {
          id: quickAdd
          width: parent.width
          api: api
          opened: root.quickAddOpened
          seed: root.quickAddSeed
          seedRevision: root.quickAddRevision
          defaultCalendarId: root.defaultCalendarId
          use24: root.use24
          foreground: root.foreground
          dim: root.dim
          accent: root.accent
          urgent: root.urgent
          fontFamily: root.fontFamily
          onCreated: function(event) {
            root.quickAddOpened = false
            root.refreshAll(false)
            root.loadTodayCount()
            root.selectedEvent = event
          }
          onCloseRequested: root.quickAddOpened = false
        }

        Item {
          id: body
          width: parent.width
          height: parent.height - header.height - quickAdd.height - errorBar.height - footer.height

          Row {
            anchors.fill: parent
            anchors.leftMargin: Style.space(18)
            anchors.rightMargin: Style.space(18)
            anchors.topMargin: Style.space(2)
            anchors.bottomMargin: Style.space(2)
            spacing: Style.space(14)

            Item {
              id: mainArea
              width: root.settingsOpened ? parent.width : parent.width - sidebar.width - parent.spacing
              height: parent.height

              MonthView {
                anchors.fill: parent
                visible: root.view === "month" && !root.settingsOpened
                events: root.events
                anchor: root.cursorDate
                today: root.today
                cursorDate: root.cursorDate
                weekStart: root.weekStart
                showWeekNumbers: root.showWeekNumbers
                use24: root.use24
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onDateSelected: function(date) { root.selectDate(date) }
                onDayOpenRequested: function(date) { root.dayOpen(date) }
                onEventActivated: function(event) { root.selectedEvent = event }
                onEventEditRequested: function(event) { root.editEvent(event) }
                onNewEventRequested: function(date) { root.newEvent(date, -1) }
              }

              TimeGridView {
                anchors.fill: parent
                visible: root.view === "week" && !root.settingsOpened
                days: root.weekDayList
                events: root.events
                today: root.today
                cursorDate: root.cursorDate
                nowMs: root.nowMs
                use24: root.use24
                showWeekNumbers: true
                singleDay: false
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onDateSelected: function(date) { root.selectDate(date) }
                onDayOpenRequested: function(date) { root.dayOpen(date) }
                onEventActivated: function(event) { root.selectedEvent = event }
                onEventEditRequested: function(event) { root.editEvent(event) }
                onNewEventRequested: function(date, minutes) { root.newEvent(date, minutes) }
              }

              TimeGridView {
                anchors.fill: parent
                visible: root.view === "day" && !root.settingsOpened
                days: root.dayList
                events: root.events
                today: root.today
                cursorDate: root.cursorDate
                nowMs: root.nowMs
                use24: root.use24
                showWeekNumbers: false
                singleDay: true
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onDateSelected: function(date) { root.selectDate(date) }
                onDayOpenRequested: function(date) { root.dayOpen(date) }
                onEventActivated: function(event) { root.selectedEvent = event }
                onEventEditRequested: function(event) { root.editEvent(event) }
                onNewEventRequested: function(date, minutes) { root.newEvent(date, minutes) }
              }

              AgendaView {
                anchors.fill: parent
                visible: root.view === "agenda" && !root.settingsOpened
                events: root.events
                anchor: root.cursorDate
                today: root.today
                use24: root.use24
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onEventActivated: function(event) { root.selectedEvent = event }
                onEventEditRequested: function(event) { root.editEvent(event) }
                onNewEventRequested: function(date) { root.newEvent(date, -1) }
              }

              SettingsView {
                anchors.fill: parent
                visible: root.settingsOpened
                api: api
                appSettings: root.appSettings
                auth: root.auth
                sync: root.sync
                calendars: root.calendars
                opened: root.settingsOpened
                logPath: root.logPath
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onChanged: {
                  root.refreshAll(false)
                  root.loadTodayCount()
                }
                onClosed: root.settingsOpened = false
                onDisconnectRequested: {
                  root.settingsOpened = false
                  root.disconnectOpened = true
                }
              }
            }

            Item {
              id: sidebar
              visible: !root.settingsOpened
              width: Style.space(266)
              height: parent.height

              Sidebar {
                anchors.fill: parent
                visible: root.selectedEvent === null
                calendars: root.calendars
                events: root.events
                today: root.today
                cursorDate: root.cursorDate
                weekStart: root.weekStart
                use24: root.use24
                nowMs: root.nowMs
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onDateSelected: function(date) { root.selectDate(date) }
                onDateOpened: function(date) { root.dayOpen(date) }
                onMonthShifted: function(delta) { root.shiftMonth(delta) }
                onEventActivated: function(event) { root.selectedEvent = event }
                onEventEditRequested: function(event) { root.editEvent(event) }
                onCalendarToggled: function(id, selected) { root.toggleCalendar(id, selected) }
                onQuickAddRequested: root.toggleQuickAdd()
                onSettingsRequested: root.openSettings()
              }

              DetailPanel {
                anchors.fill: parent
                visible: root.selectedEvent !== null
                event: root.selectedEvent
                use24: root.use24
                foreground: root.foreground
                dim: root.dim
                accent: root.accent
                urgent: root.urgent
                fontFamily: root.fontFamily
                onCloseRequested: root.selectedEvent = null
                onEditRequested: function(event) { root.editEvent(event) }
                onDuplicateRequested: function(event) { root.duplicateEvent(event) }
                onDeleteRequested: function(event, scope) { root.requestDelete(event, scope) }
              }
            }
          }
        }

        Item {
          id: errorBar
          width: parent.width
          height: root.errorText !== "" ? Style.space(26) : 0
          visible: height > 0
          clip: true

          Rectangle {
            anchors.fill: parent
            color: Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.08)
          }

          Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Style.space(20)
            anchors.rightMargin: Style.space(20)
            anchors.verticalCenter: parent.verticalCenter
            text: root.errorText
            color: root.urgent
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }

        Footer {
          id: footer
          width: parent.width
          height: implicitHeight
          syncLabel: root.syncLabel
          syncTone: root.syncTone
          accountLabel: root.accountLabel
          loading: root.loadingEvents
          foreground: root.foreground
          dim: root.dim
          accent: root.accent
          urgent: root.urgent
          fontFamily: root.fontFamily
        }
      }
    }
  }

  // ---------------------------------------------------------------- overlays
  EventSheet {
    id: editorSheet
    parent: keyCatcher
    anchors.fill: parent
    z: 130
    opened: root.editorOpened
    api: api
    event: root.editorEvent
    defaultDate: root.editorDate
    defaultMinutes: root.editorMinutes
    calendars: root.calendars
    defaultCalendarId: root.defaultCalendarId
    defaultReminderMinutes: root.defaultReminderMinutes
    use24: root.use24
    timezone: root.timezone
    foreground: root.foreground
    dim: root.dim
    accent: root.accent
    urgent: root.urgent
    fontFamily: root.fontFamily
    onSaved: function(result) {
      root.editorOpened = false
      root.editorEvent = null
      root.selectedEvent = result
      root.refreshAll(false)
      root.loadTodayCount()
    }
    onClosed: {
      root.editorOpened = false
      root.editorEvent = null
    }
  }

  SearchOverlay {
    parent: keyCatcher
    anchors.fill: parent
    z: 120
    api: api
    opened: root.searchOpened
    use24: root.use24
    foreground: root.foreground
    dim: root.dim
    accent: root.accent
    urgent: root.urgent
    fontFamily: root.fontFamily
    onEventChosen: function(event) {
      root.searchOpened = false
      root.selectedEvent = event
      root.cursorDate = Model.dateFromMs(event.start_ms)
      root.ensureRange(false)
    }
    onClosed: root.searchOpened = false
  }

  ConflictView {
    parent: keyCatcher
    anchors.fill: parent
    z: 125
    api: api
    opened: root.conflictsOpened
    use24: root.use24
    foreground: root.foreground
    dim: root.dim
    accent: root.accent
    urgent: root.urgent
    fontFamily: root.fontFamily
    onChanged: {
      root.refreshAll(false)
      root.loadTodayCount()
    }
    onClosed: root.conflictsOpened = false
  }

  // ------------------------------------------------------- confirmation stacks
  Item {
    id: deleteFocus
    parent: keyCatcher
    anchors.fill: parent
    z: 200
    visible: root.deleteOpened
    focus: root.deleteOpened

    onVisibleChanged: if (visible) forceActiveFocus()

    Keys.priority: Keys.BeforeItem
    Keys.onPressed: function(event) {
      if (deleteDialog.handleKey(event)) event.accepted = true
    }

    ConfirmDialog {
      id: deleteDialog
      anchors.fill: parent
      opened: root.deleteOpened
      message: {
        if (!root.pendingDelete) return ""
        var when = Model.eventWhenText(root.pendingDelete.event, root.use24)
        if (root.pendingDelete.scope === "single")
          return "Delete only this occurrence?\n" + when + "\n" + root.pendingDelete.event.summary
        return "Delete this event from " +
          (root.pendingDelete.event.is_local ? "this device" : "Google Calendar") + "?\n" +
          when + "\n" + root.pendingDelete.event.summary
      }
      confirmText: "Delete"
      cancelText: "Cancel"
      selectedText: root.urgent
      foreground: root.foreground
      background: Commons.Color.popups.background
      fontFamily: root.fontFamily
      onConfirmed: root.performDelete()
      onCanceled: {
        root.deleteOpened = false
        root.pendingDelete = null
      }
    }
  }

  Item {
    id: disconnectFocus
    parent: keyCatcher
    anchors.fill: parent
    z: 200
    visible: root.disconnectOpened
    focus: root.disconnectOpened

    onVisibleChanged: if (visible) forceActiveFocus()

    Keys.priority: Keys.BeforeItem
    Keys.onPressed: function(event) {
      if (disconnectDialog.handleKey(event)) event.accepted = true
    }

    ConfirmDialog {
      id: disconnectDialog
      anchors.fill: parent
      opened: root.disconnectOpened
      message: "Disconnect Google Calendar?\n\nSynced events and calendars are removed from this device. Events in the local calendar stay. You can reconnect later without losing your Google data."
      confirmText: "Disconnect"
      cancelText: "Cancel"
      selectedText: root.urgent
      foreground: root.foreground
      background: Commons.Color.popups.background
      fontFamily: root.fontFamily
      onConfirmed: root.performDisconnect()
      onCanceled: root.disconnectOpened = false
    }
  }

  // ----------------------------------------------------------------- timers
  Timer {
    id: errorTimer
    interval: 7000
    repeat: false
    onTriggered: root.errorText = ""
  }

  Timer {
    interval: 30000
    running: root.opened
    repeat: true
    onTriggered: {
      root.nowMs = Date.now()
      var current = new Date()
      if (!Model.sameDay(current, root.today)) {
        root.today = current
        root.loadTodayCount()
        root.loadEvents(false)
      }
    }
  }

  Timer {
    interval: 300000
    running: true
    repeat: true
    onTriggered: root.loadTodayCount()
  }

  Timer {
    interval: Math.max(5000, Number(root.setting("active_poll_interval_seconds", 20)) * 1000)
    running: root.opened
    repeat: true
    onTriggered: root.refreshAll(false)
  }

  Component.onCompleted: {
    root.loadTodayCount()
    api.connectSocket()
  }
}
