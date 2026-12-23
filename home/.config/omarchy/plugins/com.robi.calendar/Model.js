.pragma library

// Pure date, layout and formatting helpers for the calendar surface.
// Keeping these in one JavaScript file makes the QML views declarative and
// keeps the trickier week-number / overlap arithmetic testable in isolation.

var MONTHS = [
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December"
]
var MONTHS_SHORT = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
  "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
var WEEKDAYS = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
var WEEKDAYS_LONG = ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]

function pad(value, width) {
  var text = String(value)
  while (text.length < (width || 2)) text = "0" + text
  return text
}

function startOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 0, 0, 0, 0)
}

function atNoon(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12, 0, 0, 0)
}

function addDays(date, amount) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate() + amount, 12, 0, 0, 0)
}

function addMonths(date, amount) {
  return new Date(date.getFullYear(), date.getMonth() + amount, 1, 12, 0, 0, 0)
}

function dateKey(date) {
  return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

function parseDayKey(key) {
  var match = String(key || "").match(/^(\d{4})-(\d{2})-(\d{2})/)
  if (!match) return new Date()
  return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]), 12, 0, 0, 0)
}

function sameDay(a, b) {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
}

function startOfWeek(date, weekStart) {
  var day = date.getDay()
  var delta = (day - Number(weekStart === undefined ? 1 : weekStart) + 7) % 7
  return addDays(date, -delta)
}

// ISO-8601 week number: the week containing the year's first Thursday is
// week one. The calendar still lets the *display* week start on Sunday while
// showing ISO week numbers, which is what most European users expect.
function isoWeek(date) {
  var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
  var day = d.getUTCDay() || 7
  d.setUTCDate(d.getUTCDate() + 4 - day)
  var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
  return Math.ceil((((d - yearStart) / 86400000) + 1) / 7)
}

function monthGrid(year, month, weekStart) {
  var first = new Date(year, month, 1, 12, 0, 0, 0)
  var cursor = startOfWeek(first, weekStart)
  var cells = []
  for (var i = 0; i < 42; i++) {
    var day = addDays(cursor, i)
    cells.push({
      date: day,
      key: dateKey(day),
      day: day.getDate(),
      inMonth: day.getMonth() === month,
      weekend: day.getDay() === 0 || day.getDay() === 6,
      week: isoWeek(day)
    })
  }
  return cells
}

function weekDays(anchor, weekStart) {
  var start = startOfWeek(anchor, weekStart)
  var out = []
  for (var i = 0; i < 7; i++) {
    var day = addDays(start, i)
    out.push({ date: day, key: dateKey(day), week: isoWeek(day) })
  }
  return out
}

function weekdayOrder(weekStart) {
  var start = Number(weekStart === undefined ? 1 : weekStart)
  var out = []
  for (var i = 0; i < 7; i++) out.push(WEEKDAYS[(start + i) % 7])
  return out
}

function weekdayLong(date) {
  return WEEKDAYS_LONG[date.getDay()]
}

function weekdayShort(date) {
  return WEEKDAYS[date.getDay()]
}

function monthTitle(date) {
  return MONTHS[date.getMonth()] + " " + date.getFullYear()
}

function monthShort(date) {
  return MONTHS_SHORT[date.getMonth()]
}

function dayTitle(date) {
  return WEEKDAYS_LONG[date.getDay()].charAt(0) + WEEKDAYS_LONG[date.getDay()].slice(1).toLowerCase() +
    ", " + MONTHS[date.getMonth()] + " " + date.getDate()
}

function rangeTitle(start, end) {
  if (start.getMonth() === end.getMonth() && start.getFullYear() === end.getFullYear())
    return MONTHS[start.getMonth()] + " " + start.getDate() + "–" + end.getDate()
  if (start.getFullYear() === end.getFullYear())
    return MONTHS_SHORT[start.getMonth()].charAt(0) + MONTHS_SHORT[start.getMonth()].slice(1).toLowerCase() +
      " " + start.getDate() + " – " + MONTHS_SHORT[end.getMonth()].charAt(0) +
      MONTHS_SHORT[end.getMonth()].slice(1).toLowerCase() + " " + end.getDate()
  return monthTitle(start) + " – " + monthTitle(end)
}

function viewRange(view, anchor, weekStart) {
  var start
  var end
  if (view === "week") {
    start = startOfWeek(anchor, weekStart)
    end = addDays(start, 7)
  } else if (view === "day") {
    start = startOfDay(anchor)
    end = addDays(start, 1)
  } else if (view === "agenda") {
    start = startOfDay(anchor)
    end = addDays(start, 45)
  } else {
    start = startOfWeek(new Date(anchor.getFullYear(), anchor.getMonth(), 1, 12), weekStart)
    end = addDays(start, 42)
  }
  return { start: start, end: end, startMs: start.getTime(), endMs: end.getTime() }
}

function eventOverlapsDay(event, day) {
  var dayStart = startOfDay(day).getTime()
  var dayEnd = dayStart + 86400000
  return Number(event.end_ms) > dayStart && Number(event.start_ms) < dayEnd
}

function eventsForDay(events, day) {
  var out = []
  for (var i = 0; i < (events || []).length; i++) {
    var event = events[i]
    if (eventOverlapsDay(event, day)) out.push(event)
  }
  out.sort(function(a, b) {
    if (!!a.all_day !== !!b.all_day) return a.all_day ? -1 : 1
    return Number(a.start_ms) - Number(b.start_ms)
  })
  return out
}

// Google's event colour palette. `color_id` is optional; an event without one
// inherits the colour of its calendar, which is what Google itself does.
var EVENT_COLORS = {
  "1": { name: "Lavender", hex: "#7986cb" },
  "2": { name: "Sage", hex: "#33b679" },
  "3": { name: "Grape", hex: "#8e24aa" },
  "4": { name: "Flamingo", hex: "#e67c73" },
  "5": { name: "Banana", hex: "#f6bf26" },
  "6": { name: "Tangerine", hex: "#f4511e" },
  "7": { name: "Peacock", hex: "#039be5" },
  "8": { name: "Graphite", hex: "#616161" },
  "9": { name: "Blueberry", hex: "#3f51b5" },
  "10": { name: "Basil", hex: "#0b8043" },
  "11": { name: "Tomato", hex: "#d50000" }
}

function eventColor(event) {
  var id = String((event && event.color_id) || "")
  if (EVENT_COLORS[id]) return EVENT_COLORS[id].hex
  return String((event && event.calendar_color) || "#8b93a1")
}

function colorOptions() {
  var out = [{ value: "", label: "Calendar colour" }]
  for (var id in EVENT_COLORS) {
    out.push({ value: id, label: EVENT_COLORS[id].name, hex: EVENT_COLORS[id].hex })
  }
  return out
}

function upcomingEvents(events, nowMs, limit) {
  var out = []
  for (var i = 0; i < (events || []).length; i++) {
    if (Number(events[i].end_ms) > nowMs) out.push(events[i])
  }
  out.sort(function(a, b) { return Number(a.start_ms) - Number(b.start_ms) })
  return out.slice(0, Math.max(0, Number(limit) || 5))
}

function dayEventCount(events, day) {
  var start = startOfDay(day).getTime()
  var end = start + 86400000
  var count = 0
  for (var i = 0; i < (events || []).length; i++) {
    if (Number(events[i].end_ms) > start && Number(events[i].start_ms) < end) count++
  }
  return count
}

function whenText(fields, use24) {
  if (!fields) return ""
  if (fields.all_day) {
    var startDate = fields.start_date || fields.start || ""
    if (!startDate) return "All day"
    return "All day · " + startDate
  }
  var wall = fields.start_wall || fields.start || ""
  var date = wallDate(wall)
  return daySubtitle(date) + " · " + timeText(wallTime(wall), use24)
}

function eventWhenText(event, use24) {
  if (!event) return ""
  var day = startOfDay(dateFromMs(event.start_ms))
  return daySubtitle(day) + " · " + eventTimeText(event, use24)
}

function conflictReason(reason) {
  var text = String(reason || "")
  if (text === "remote_changed_while_local_dirty") return "Changed in Google while you had unsaved changes."
  if (text === "deleted_remotely_while_local_dirty") return "Deleted in Google while you had unsaved changes."
  if (text === "remote_changed") return "Changed in Google since this copy was cached."
  return text ? text.replace(/_/g, " ") : "The local and Google copies disagree."
}

function syncTone(state, error, pending) {
  if (error) return "error"
  if (state === "syncing") return "busy"
  if (state === "local_only") return "local"
  if (Number(pending) > 0) return "pending"
  if (state === "idle") return "ok"
  return "local"
}

function dateFromMs(ms) {
  return new Date(Number(ms) || 0)
}

function wallDate(wall) {
  var text = String(wall || "").replace(" ", "T")
  var match = text.match(/^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2}))?/)
  if (!match) return new Date()
  return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]),
                  Number(match[4] || 0), Number(match[5] || 0), 0, 0)
}

function wallTime(wall) {
  var match = String(wall || "").match(/T(\d{2}):(\d{2})/)
  return match ? Number(match[1]) * 60 + Number(match[2]) : 0
}

function timeText(minutes, use24) {
  var hours = Math.floor(minutes / 60) % 24
  var mins = minutes % 60
  if (use24) return pad(hours) + ":" + pad(mins)
  var suffix = hours < 12 ? "AM" : "PM"
  var shown = hours % 12
  if (shown === 0) shown = 12
  return shown + (mins ? ":" + pad(mins) : "") + " " + suffix
}

function clockText(ms, use24) {
  var date = dateFromMs(ms)
  return timeText(date.getHours() * 60 + date.getMinutes(), use24)
}

function eventTimeText(event, use24) {
  if (event.all_day) return "All day"
  var start = wallTime(event.start_local || "")
  var end = wallTime(event.end_local || "")
  var startText = timeText(start, use24)
  var endText = timeText(end, use24)
  if (event.start && event.end && String(event.start).slice(0, 10) !== String(event.end).slice(0, 10))
    return startText + " → " + endText
  return startText + " – " + endText
}

function shortEventTime(event, use24) {
  if (event.all_day) return "All day"
  return clockText(event.start_ms, use24)
}

function daySubtitle(day) {
  return WEEKDAYS_LONG[day.getDay()].charAt(0) + WEEKDAYS_LONG[day.getDay()].slice(1).toLowerCase() +
    " · " + MONTHS[day.getMonth()] + " " + day.getDate()
}

function fromEventFields(event, fallbackDate) {
  var allDay = !!event.all_day
  if (allDay) {
    var startDate = event.start_date || dateKey(fallbackDate || new Date())
    var endDate = event.end_date || dateKey(addDays(parseDayKey(startDate), 1))
    return { start: startDate, end: endDate, all_day: true }
  }
  if (event.start_local) {
    return {
      start: String(event.start_local).slice(0, 16),
      end: String(event.end_local || event.start_local).slice(0, 16),
      all_day: false
    }
  }
  if (event.start_ms) {
    var start = dateFromMs(event.start_ms)
    var end = dateFromMs(event.end_ms)
    return { start: wallText(start), end: wallText(end), all_day: false }
  }
  return { start: "", end: "", all_day: false }
}

function wallText(date) {
  return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate()) +
    "T" + pad(date.getHours()) + ":" + pad(date.getMinutes())
}

function defaultTimes(day, durationMinutes) {
  var start = new Date(day.getFullYear(), day.getMonth(), day.getDate(), 9, 0, 0, 0)
  var now = new Date()
  if (sameDay(day, now) && now.getHours() >= 9) {
    start = new Date(now.getFullYear(), now.getMonth(), now.getDate(), now.getHours() + 1, 0, 0, 0)
  }
  var end = new Date(start.getTime() + Math.max(15, Number(durationMinutes) || 30) * 60000)
  return { start: wallText(start), end: wallText(end) }
}

// Assign side-by-side columns to overlapping timed events. Events are mutated
// with `_column` and `_columns`; the view only has to multiply by 1/_columns.
function layoutDayEvents(events) {
  var rows = []
  for (var i = 0; i < (events || []).length; i++) {
    if (!events[i].all_day) rows.push(events[i])
  }
  rows.sort(function(a, b) { return Number(a.start_ms) - Number(b.start_ms) })
  var active = []
  var group = []
  var maxColumn = 0
  function flush() {
    for (var j = 0; j < group.length; j++) group[j]._columns = Math.max(1, maxColumn + 1)
    group = []
    maxColumn = 0
  }
  for (var k = 0; k < rows.length; k++) {
    var row = rows[k]
    var start = Number(row.start_ms)
    active = active.filter(function(other) { return Number(other.end_ms) > start })
    if (active.length === 0 && group.length) flush()
    var used = {}
    for (var a = 0; a < active.length; a++) used[active[a]._column || 0] = true
    var column = 0
    while (used[column]) column++
    row._column = column
    row._columns = 1
    active.push(row)
    group.push(row)
    if (column > maxColumn) maxColumn = column
  }
  if (group.length) flush()
  return rows
}

function eventTop(event, hourHeight) {
  return wallTime(event.start_local || "") / 60 * hourHeight
}

function eventHeight(event, hourHeight) {
  var start = wallTime(event.start_local || "")
  var end = wallTime(event.end_local || "")
  var minutes = Math.max(15, end - start)
  return Math.max(18, minutes / 60 * hourHeight)
}

function isNowWithin(event, nowMs) {
  return Number(event.start_ms) <= nowMs && Number(event.end_ms) > nowMs
}

function nextEvent(events, nowMs) {
  var best = null
  for (var i = 0; i < (events || []).length; i++) {
    var event = events[i]
    if (Number(event.end_ms) <= nowMs) continue
    if (!best || Number(event.start_ms) < Number(best.start_ms)) best = event
  }
  return best
}

function groupByDay(events) {
  var groups = []
  var currentKey = ""
  var ordered = (events || []).slice().sort(function(a, b) { return Number(a.start_ms) - Number(b.start_ms) })
  for (var i = 0; i < ordered.length; i++) {
    var event = ordered[i]
    var day = startOfDay(dateFromMs(event.start_ms))
    var key = dateKey(day)
    if (key !== currentKey) {
      currentKey = key
      groups.push({ key: key, date: day, events: [] })
    }
    groups[groups.length - 1].events.push(event)
  }
  return groups
}

function recurrenceLabel(rrule) {
  var text = String(rrule || "").toUpperCase()
  if (!text) return "Does not repeat"
  if (text.indexOf("FREQ=DAILY") !== -1) return "Daily"
  if (text.indexOf("FREQ=WEEKLY") !== -1 && text.indexOf("BYDAY=MO,TU,WE,TH,FR") !== -1) return "Every weekday"
  if (text.indexOf("FREQ=WEEKLY") !== -1) return "Weekly"
  if (text.indexOf("FREQ=MONTHLY") !== -1) return "Monthly"
  if (text.indexOf("FREQ=YEARLY") !== -1) return "Yearly"
  return "Custom"
}

function rruleForPreset(preset, startWall) {
  var day = wallDate(startWall).getDay()
  var byday = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"][day]
  if (preset === "daily") return "FREQ=DAILY"
  if (preset === "weekly") return "FREQ=WEEKLY;BYDAY=" + byday
  if (preset === "weekdays") return "FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"
  if (preset === "monthly") return "FREQ=MONTHLY"
  if (preset === "yearly") return "FREQ=YEARLY"
  return ""
}

function presetForRRule(rrule) {
  var text = String(rrule || "").toUpperCase()
  if (!text) return "none"
  if (text.indexOf("FREQ=DAILY") !== -1) return "daily"
  if (text.indexOf("FREQ=WEEKLY") !== -1 && text.indexOf("BYDAY=MO,TU,WE,TH,FR") !== -1) return "weekdays"
  if (text.indexOf("FREQ=WEEKLY") !== -1) return "weekly"
  if (text.indexOf("FREQ=MONTHLY") !== -1) return "monthly"
  if (text.indexOf("FREQ=YEARLY") !== -1) return "yearly"
  return "custom"
}

function reminderText(reminders) {
  var values = reminders || []
  if (!values.length) return "None"
  return values.map(function(minutes) {
    if (minutes === 0) return "At start"
    if (minutes === 1440) return "1 day before"
    if (minutes % 60 === 0) return (minutes / 60) + "h before"
    return minutes + "m before"
  }).join(", ")
}

function plural(count, one, many) {
  return count + " " + (count === 1 ? one : many)
}

function relativeDay(day, today) {
  if (sameDay(day, today)) return "Today"
  if (sameDay(day, addDays(today, 1))) return "Tomorrow"
  if (sameDay(day, addDays(today, -1))) return "Yesterday"
  return ""
}

function accountInitials(name, email) {
  var source = String(name || email || "?").trim()
  var parts = source.split(/\s+/)
  if (parts.length > 1) return (parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase()
  return source.slice(0, 2).toUpperCase()
}
