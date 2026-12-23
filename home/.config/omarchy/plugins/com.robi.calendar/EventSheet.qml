import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Full event editor. It can create, edit a series, or edit a single occurrence;
// every field the Google Calendar event resource stores is represented here
// except attendees, which this client intentionally does not invite.
Item {
  id: root

  property bool opened: false
  property var api: null
  property var event: null
  property var defaultDate: new Date()
  property int defaultMinutes: -1
  property var calendars: []
  property string defaultCalendarId: "local"
  property int defaultReminderMinutes: 10
  property bool use24: true
  property string timezone: ""

  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: Commons.Color.accent
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  property string titleText: ""
  property string descriptionText: ""
  property string locationText: ""
  property bool allDay: false
  property string startDate: ""
  property string startTime: "09:00"
  property string endDate: ""
  property string endTime: "09:30"
  property string repeatPreset: "none"
  property string customRrule: ""
  property var reminders: []
  property string calendarId: "local"
  property string colorId: ""
  property string transparency: "opaque"
  property string visibility: "default"
  property string scope: "series"
  property bool saving: false
  property string errorText: ""

  readonly property bool editing: !!event
  readonly property bool recurringEvent: !!event && !!event.recurring
  readonly property bool editingOccurrence: recurringEvent
    && event.occurrence_start_ms !== null && event.occurrence_start_ms !== undefined
  readonly property var writableCalendars: {
    var out = []
    for (var i = 0; i < (calendars || []).length; i++) {
      var cal = calendars[i]
      if (cal.access_role === "owner" || cal.access_role === "writer") out.push(cal)
    }
    return out
  }
  readonly property var calendarOptions: {
    var out = []
    for (var i = 0; i < writableCalendars.length; i++) {
      out.push({ value: writableCalendars[i].id, label: writableCalendars[i].summary })
    }
    return out
  }
  readonly property var repeatOptions: [
    { value: "none", label: "Does not repeat" },
    { value: "daily", label: "Every day" },
    { value: "weekdays", label: "Every weekday" },
    { value: "weekly", label: "Every week" },
    { value: "monthly", label: "Every month" },
    { value: "yearly", label: "Every year" },
    { value: "custom", label: "Custom RRULE…" }
  ]
  readonly property var colorChoices: Model.colorOptions()
  readonly property var reminderChoices: [0, 5, 10, 15, 30, 60, 120, 1440]

  visible: opened
  z: 120
  focus: opened

  signal saved(var result)
  signal closed()

  function pad(value) { return Model.pad(value) }

  function timeFromMinutes(minutes) {
    var safe = Math.max(0, Math.min(23 * 60 + 59, Number(minutes) || 0))
    return pad(Math.floor(safe / 60)) + ":" + pad(safe % 60)
  }

  function reset() {
    errorText = ""
    saving = false
    var source = event || {}
    var start = Model.fromEventFields(source, defaultDate)
    allDay = !!source.all_day
    if (editing) {
      titleText = source.summary || ""
      descriptionText = source.description || ""
      locationText = source.location || ""
      startDate = String(start.start || "").slice(0, 10) || Model.dateKey(defaultDate)
      endDate = String(start.end || "").slice(0, 10) || startDate
      startTime = allDay ? "09:00" : (String(start.start || "").slice(11, 16) || "09:00")
      endTime = allDay ? "10:00" : (String(start.end || "").slice(11, 16) || "09:30")
      repeatPreset = Model.presetForRRule(source.rrule)
      customRrule = repeatPreset === "custom" ? String(source.rrule || "").replace(/^RRULE:/i, "") : ""
      reminders = (source.reminders || []).slice()
      calendarId = source.calendar_id || defaultCalendarId
      colorId = source.color_id || ""
      transparency = source.transparency || "opaque"
      visibility = source.visibility || "default"
      scope = editingOccurrence ? "single" : "series"
    } else {
      titleText = ""
      descriptionText = ""
      locationText = ""
      startDate = Model.dateKey(defaultDate)
      endDate = Model.dateKey(defaultDate)
      if (defaultMinutes >= 0) {
        startTime = timeFromMinutes(defaultMinutes)
        endTime = timeFromMinutes(defaultMinutes + 30)
      } else {
        var times = Model.defaultTimes(defaultDate, 30)
        startTime = String(times.start).slice(11, 16)
        endTime = String(times.end).slice(11, 16)
      }
      repeatPreset = "none"
      customRrule = ""
      reminders = defaultReminderMinutes >= 0 ? [defaultReminderMinutes] : []
      calendarId = writableCalendarId()
      colorId = ""
      transparency = "opaque"
      visibility = "default"
      scope = "series"
    }
  }

  function writableCalendarId() {
    for (var i = 0; i < writableCalendars.length; i++) {
      if (writableCalendars[i].id === defaultCalendarId) return defaultCalendarId
    }
    return writableCalendars.length > 0 ? writableCalendars[0].id : "local"
  }

  function toggleReminder(value) {
    var out = []
    var found = false
    for (var i = 0; i < reminders.length; i++) {
      if (Number(reminders[i]) === Number(value)) found = true
      else out.push(Number(reminders[i]))
    }
    if (!found) out.push(Number(value))
    out.sort(function(a, b) { return a - b })
    reminders = out
  }

  function reminderLabel(value) {
    if (value === 0) return "At start"
    if (value < 60) return value + "m"
    if (value === 1440) return "1 day"
    if (value % 60 === 0) return (value / 60) + "h"
    return value + "m"
  }

  function validDate(text) {
    return /^\d{4}-\d{2}-\d{2}$/.test(String(text || ""))
  }

  function validTime(text) {
    return /^([01]\d|2[0-3]):[0-5]\d$/.test(String(text || ""))
  }

  function buildStart() {
    return allDay ? startDate : startDate + "T" + startTime
  }

  function buildEnd() {
    return allDay ? endDate : endDate + "T" + endTime
  }

  // A user typing 23:00 → 00:30 means "next day", not an invalid range. When
  // both dates match and the end clock is earlier, roll the end date forward.
  function rolloverEndDate() {
    if (allDay) return
    if (!validDate(startDate) || !validDate(endDate)) return
    if (startDate !== endDate) return
    if (!validTime(startTime) || !validTime(endTime)) return
    if (endTime < startTime) {
      endDate = Model.dateKey(Model.addDays(Model.parseDayKey(startDate), 1))
    }
  }

  function save() {
    if (saving) return
    var title = String(titleText || "").trim()
    if (title === "") {
      errorText = "Give the event a title."
      return
    }
    if (!validDate(startDate) || !validDate(endDate)) {
      errorText = "Dates must use YYYY-MM-DD."
      return
    }
    if (!allDay && (!validTime(startTime) || !validTime(endTime))) {
      errorText = "Times must use HH:MM (24-hour)."
      return
    }
    var startValue = buildStart()
    var endValue = buildEnd()
    if (allDay) {
      if (endValue <= startValue) {
        endValue = Model.dateKey(Model.addDays(Model.parseDayKey(startDate), 1))
      }
    } else {
      var startMs = Model.wallDate(startValue).getTime()
      var endMs = Model.wallDate(endValue).getTime()
      if (endMs <= startMs) {
        errorText = "The end must be after the start."
        return
      }
    }
    var rule = ""
    if (scope !== "single") {
      if (repeatPreset === "custom") {
        rule = String(customRrule || "").trim().replace(/^RRULE:/i, "")
        if (rule !== "" && rule.toUpperCase().indexOf("FREQ=") === -1) {
          errorText = "A custom RRULE needs a FREQ= value."
          return
        }
        rule = rule === "" ? "" : "RRULE:" + rule
      } else {
        rule = Model.rruleForPreset(repeatPreset, startValue)
      }
    }
    var params = {
      summary: title,
      description: descriptionText,
      location: locationText,
      all_day: allDay,
      start: startValue,
      end: endValue,
      rrule: rule,
      reminders: reminders,
      calendar_id: calendarId,
      color_id: colorId,
      transparency: transparency,
      visibility: visibility
    }
    var method = "events.create"
    if (editing) {
      method = "events.update"
      params.id = event.id
      params.scope = scope
      if (scope === "single") {
        params.occurrence_start_ms = event.occurrence_start_ms
        params.instance_id = event.instance_id || ""
      }
    }
    saving = true
    errorText = ""
    api.request(method, params, function(err, result) {
      root.saving = false
      if (err) {
        root.errorText = err.message
        return
      }
      root.saved(result)
    })
  }

  onOpenedChanged: if (opened) {
    reset()
    Qt.callLater(function() { titleField.forceActiveFocus() })
  }

  // ----------------------------------------------------------------- scrim
  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(0, 0, 0, 0.56)

    MouseArea {
      anchors.fill: parent
      onClicked: if (!root.saving) root.closed()
    }
  }

  // ------------------------------------------------------------------ card
  Rectangle {
    id: card
    width: Math.min(parent.width - Style.space(28), Style.space(600))
    height: Math.min(parent.height - Style.space(18), Style.space(722))
    anchors.centerIn: parent
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: 1
    border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.22)

    MouseArea { anchors.fill: parent; onClicked: {} }

    Keys.onEscapePressed: if (!root.saving) root.closed()
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        if (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) {
          root.save()
          event.accepted = true
        }
      }
    }

    Column {
      anchors.fill: parent
      anchors.margins: Style.space(16)
      spacing: Style.space(10)

      // ------------------------------------------------------------- header
      Row {
        width: parent.width
        height: Style.space(30)
        spacing: Style.space(8)

        Column {
          width: parent.width - closeColumn.width - Style.space(8)
          spacing: 0

          Text {
            text: root.editing ? "EDIT EVENT" : "NEW EVENT"
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            font.bold: true
          }

          Text {
            text: root.timezone !== "" ? "Times shown in " + root.timezone : ""
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
            width: parent.width
          }
        }

        Column {
          id: closeColumn

          Button {
            text: "×"
            fontSize: Style.font.heading
            horizontalPadding: Style.space(8)
            verticalPadding: Style.space(1)
            foreground: root.dim
            accent: root.accent
            tooltipText: "Close (esc)"
            onClicked: if (!root.saving) root.closed()
          }
        }
      }

      PanelSeparator { width: parent.width; foreground: root.foreground }

      // --------------------------------------------------------------- form
      Flickable {
        id: formFlick
        width: parent.width
        height: parent.height - headerRowHeight - footerRow.height - Style.space(34)
        contentWidth: width
        contentHeight: form.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }

        readonly property real headerRowHeight: Style.space(74)

        Column {
          id: form
          width: formFlick.width - Style.space(10)
          spacing: Style.space(10)

          FieldLabel { text: "TITLE"; tint: root.dim; family: root.fontFamily }

          TextField {
            id: titleField
            width: parent.width
            foreground: root.foreground
            accent: root.accent
            font.family: root.fontFamily
            placeholderText: "What is happening?"
            text: root.titleText
            onTextChanged: root.titleText = text
            Keys.onEscapePressed: if (!root.saving) root.closed()
          }

          Row {
            width: parent.width
            spacing: Style.space(10)

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "CALENDAR"; tint: root.dim; family: root.fontFamily }

              Dropdown {
                width: parent.width
                showLabel: false
                value: root.calendarId
                options: root.calendarOptions
                foreground: root.foreground
                accent: root.accent
                fontFamily: root.fontFamily
                enabled: !(root.editingOccurrence && root.scope === "single")
                opacity: enabled ? 1 : 0.55
                onChanged: function(value) { root.calendarId = value }
              }
            }

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "COLOUR"; tint: root.dim; family: root.fontFamily }

              Dropdown {
                width: parent.width
                showLabel: false
                value: root.colorId
                options: root.colorChoices
                foreground: root.foreground
                accent: root.accent
                fontFamily: root.fontFamily
                onChanged: function(value) { root.colorId = value }
              }
            }
          }

          Row {
            width: parent.width
            spacing: Style.space(10)
            height: Style.space(32)

            ToggleSwitch {
              anchors.verticalCenter: parent.verticalCenter
              checked: root.allDay
              foreground: root.foreground
              accent: root.accent
              onToggled: root.allDay = !root.allDay
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "All-day event"
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
            }

            Item { width: Math.max(0, parent.width - Style.space(350)); height: 1 }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "Availability"
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }

            Dropdown {
              width: Style.space(104)
              height: Style.space(28)
              showLabel: false
              value: root.transparency
              options: [
                { value: "opaque", label: "Busy" },
                { value: "transparent", label: "Free" }
              ]
              foreground: root.foreground
              accent: root.accent
              fontFamily: root.fontFamily
              onChanged: function(value) { root.transparency = value }
            }
          }

          Row {
            width: parent.width
            spacing: Style.space(10)

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "STARTS"; tint: root.dim; family: root.fontFamily }

              Row {
                width: parent.width
                spacing: Style.space(5)

                TextField {
                  width: root.allDay ? parent.width : parent.width - Style.space(70)
                  foreground: root.foreground
                  accent: root.accent
                  font.family: root.fontFamily
                  placeholderText: "YYYY-MM-DD"
                  text: root.startDate
                  onTextChanged: root.startDate = text
                  Keys.onEscapePressed: if (!root.saving) root.closed()
                }

                TextField {
                  width: Style.space(65)
                  visible: !root.allDay
                  foreground: root.foreground
                  accent: root.accent
                  font.family: root.fontFamily
                  placeholderText: "HH:MM"
                  text: root.startTime
                  onTextChanged: root.startTime = text
                  onEditingFinished: root.rolloverEndDate()
                  Keys.onEscapePressed: if (!root.saving) root.closed()
                }
              }
            }

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "ENDS"; tint: root.dim; family: root.fontFamily }

              Row {
                width: parent.width
                spacing: Style.space(5)

                TextField {
                  width: root.allDay ? parent.width : parent.width - Style.space(70)
                  foreground: root.foreground
                  accent: root.accent
                  font.family: root.fontFamily
                  placeholderText: "YYYY-MM-DD"
                  text: root.endDate
                  onTextChanged: root.endDate = text
                  Keys.onEscapePressed: if (!root.saving) root.closed()
                }

                TextField {
                  width: Style.space(65)
                  visible: !root.allDay
                  foreground: root.foreground
                  accent: root.accent
                  font.family: root.fontFamily
                  placeholderText: "HH:MM"
                  text: root.endTime
                  onTextChanged: root.endTime = text
                  onEditingFinished: root.rolloverEndDate()
                  Keys.onEscapePressed: if (!root.saving) root.closed()
                }
              }
            }
          }

          Text {
            visible: root.allDay
            width: parent.width
            text: "All-day end dates are exclusive, matching Google Calendar: a single day starts and ends on consecutive dates."
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          PanelSeparator { width: parent.width; foreground: root.foreground }

          // ------------------------------------------------------- recurrence
          Row {
            width: parent.width
            spacing: Style.space(10)

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "REPEATS"; tint: root.dim; family: root.fontFamily }

              Dropdown {
                width: parent.width
                showLabel: false
                value: root.repeatPreset
                options: root.repeatOptions
                foreground: root.foreground
                accent: root.accent
                fontFamily: root.fontFamily
                enabled: root.scope !== "single"
                opacity: enabled ? 1 : 0.55
                onChanged: function(value) { root.repeatPreset = value }
              }
            }

            Column {
              width: (parent.width - Style.space(10)) / 2
              spacing: Style.space(3)
              FieldLabel { text: "PRIVACY"; tint: root.dim; family: root.fontFamily }

              Dropdown {
                width: parent.width
                showLabel: false
                value: root.visibility
                options: [
                  { value: "default", label: "Calendar default" },
                  { value: "public", label: "Public" },
                  { value: "private", label: "Private" }
                ]
                foreground: root.foreground
                accent: root.accent
                fontFamily: root.fontFamily
                onChanged: function(value) { root.visibility = value }
              }
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(3)
            visible: root.repeatPreset === "custom" && root.scope !== "single"

            FieldLabel { text: "RRULE"; tint: root.dim; family: root.fontFamily }

            TextField {
              width: parent.width
              foreground: root.foreground
              accent: root.accent
              font.family: root.fontFamily
              placeholderText: "FREQ=MONTHLY;BYDAY=MO"
              text: root.customRrule
              onTextChanged: root.customRrule = text
            }
          }

          Row {
            width: parent.width
            spacing: Style.space(8)
            visible: root.editingOccurrence
            height: visible ? Style.space(28) : 0

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "APPLY TO"
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
            }

            Button {
              text: "THIS EVENT"
              selected: root.scope === "single"
              bordered: true
              fontSize: Style.font.caption
              foreground: root.foreground
              accent: root.accent
              onClicked: root.scope = "single"
            }

            Button {
              text: "ENTIRE SERIES"
              selected: root.scope === "series"
              bordered: true
              fontSize: Style.font.caption
              foreground: root.foreground
              accent: root.accent
              onClicked: root.scope = "series"
            }
          }

          PanelSeparator { width: parent.width; foreground: root.foreground }

          // -------------------------------------------------------- reminders
          FieldLabel { text: "REMINDERS"; tint: root.dim; family: root.fontFamily }

          Flow {
            width: parent.width
            spacing: Style.space(4)

            Repeater {
              model: root.reminderChoices

              delegate: Button {
                required property int modelData
                text: root.reminderLabel(modelData)
                selected: root.reminders.indexOf(modelData) !== -1
                bordered: true
                fontSize: Style.font.caption
                horizontalPadding: Style.space(7)
                verticalPadding: Style.space(4)
                foreground: root.foreground
                accent: root.accent
                onClicked: root.toggleReminder(modelData)
              }
            }
          }

          Text {
            width: parent.width
            text: root.reminders.length === 0
              ? "No notifications for this event."
              : "Notifications: " + Model.reminderText(root.reminders)
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          PanelSeparator { width: parent.width; foreground: root.foreground }

          FieldLabel { text: "LOCATION"; tint: root.dim; family: root.fontFamily }

          TextField {
            width: parent.width
            foreground: root.foreground
            accent: root.accent
            font.family: root.fontFamily
            placeholderText: "Room, address, or meeting link"
            text: root.locationText
            onTextChanged: root.locationText = text
          }

          FieldLabel { text: "DESCRIPTION"; tint: root.dim; family: root.fontFamily }

          Controls.TextArea {
            id: descriptionField
            width: parent.width
            height: Style.space(78)
            wrapMode: TextEdit.Wrap
            color: root.foreground
            selectionColor: Style.selectionFillFor(root.foreground, root.accent)
            selectedTextColor: root.foreground
            placeholderText: "Notes, agenda, links…"
            placeholderTextColor: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            leftPadding: Style.space(10)
            rightPadding: Style.space(10)
            topPadding: Style.space(8)
            bottomPadding: Style.space(8)
            text: root.descriptionText
            onTextChanged: root.descriptionText = text

            background: Rectangle {
              radius: Style.cornerRadius
              color: Style.controlFill(descriptionField.activeFocus, descriptionField.hovered, root.foreground, root.accent)
              border.width: 1
              border.color: descriptionField.activeFocus
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.8)
                : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.22)
            }
          }

          Text {
            width: parent.width
            text: "Times are wall-clock times in " + (root.timezone || "the local timezone") +
                  ". Google Calendar keeps the series timezone on the server."
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }

      // --------------------------------------------------------------- footer
      Row {
        id: footerRow
        width: parent.width
        height: Style.space(34)
        spacing: Style.space(8)

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - cancelBtn.width - saveBtn.width - Style.space(16)
          text: root.errorText !== "" ? root.errorText : "⌃/⌘ + Enter saves"
          color: root.errorText !== "" ? root.urgent : root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
        }

        Button {
          id: cancelBtn
          anchors.verticalCenter: parent.verticalCenter
          text: "CANCEL"
          fontSize: Style.font.caption
          foreground: root.dim
          accent: root.accent
          onClicked: if (!root.saving) root.closed()
        }

        Button {
          id: saveBtn
          anchors.verticalCenter: parent.verticalCenter
          text: root.saving ? "SAVING…" : (root.editing ? "SAVE CHANGES" : "CREATE EVENT")
          selected: true
          bordered: true
          fontSize: Style.font.caption
          foreground: root.foreground
          accent: root.accent
          onClicked: root.save()
        }
      }
    }
  }
}
