import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root

  moduleName: "robi.extra-tray"

  // Controller-only widget: takes no space on the bar.
  visible: false
  implicitWidth: 0
  implicitHeight: 0

  property var ownerSlot: null
  property var slotRow: null
  property var traySlot: null
  property var trayRoot: null

  property var managedSlots: []
  property var runningAnimations: []
  property bool inlineExpanded: false
  property double lastActiveAt: 0

  // Attached objects inside omarchy.tray
  property var attachedTrayRoot: null
  property var attachedManagePopup: null
  property var attachedManageColumn: null
  property var attachedManageHeader: null
  property var attachedManageFlick: null
  property var attachedManageListColumn: null
  property var attachedExtraGrid: null
  property var attachedExpandIcon: null
  property var attachedTrayClip: null
  property var attachedDrawerContent: null

  readonly property string mode: {
    var m = String(setting("mode", "both"))
    return (m === "both" || m === "popup" || m === "inline") ? m : "both"
  }
  readonly property bool allowInline: mode === "both" || mode === "inline"
  readonly property bool showPopupGrid: mode === "both" || mode === "popup"
  readonly property int animationDuration: {
    var v = Number(setting("animationDuration", 200))
    return isNaN(v) ? 200 : Math.max(0, Math.min(1000, Math.round(v)))
  }
  readonly property int collapseDelay: {
    var v = Number(setting("collapseDelay", 240))
    return isNaN(v) ? 240 : Math.max(0, Math.min(3000, Math.round(v)))
  }
  readonly property int gridColumns: {
    var v = Number(setting("gridColumns", 4))
    return isNaN(v) ? 4 : Math.max(2, Math.min(8, Math.round(v)))
  }
  readonly property var excludedIds: {
    var raw = String(setting("exclude", ""))
    if (!raw.trim()) return []
    return raw.split(",").map(function(s) { return s.trim() }).filter(function(s) { return s.length > 0 })
  }

  readonly property var iconMap: ({
    "robi.youtube-downloader": { icon: "", font: "Font Awesome 6 Brands" },
    "io.github.mattwolfgang.plugin-guard": { icon: "󰒙", font: "Material Design Icons" },
    "io.github.twiking.omacontrol": { icon: "", font: "Font Awesome 6 Free" },
    "zakarch.borders": { icon: "", font: "Font Awesome 6 Free" },
    "io.github.rubenmeza.ports": { icon: "󱘖", font: "Material Design Icons" },
    "co.klair.wallarchy": { icon: "", font: "Font Awesome 6 Free" },
    "com.robi.window-style": { icon: "", font: "Font Awesome 6 Free" },
    "omarchy.monitor": { icon: "", font: "Font Awesome 6 Free" },
    "robi.monitor": { icon: "", font: "Font Awesome 6 Free" },
    "omarchy.agents": { icon: "󰚩", font: "Material Design Icons" },
    "robi.agents": { icon: "󰚩", font: "Material Design Icons" },
    "io.github.gabrielforster.big-cursor": { icon: "󰆿", font: "Material Design Icons" },
    "herremig.webapp-switchboard": { icon: "", font: "Font Awesome 6 Free" },
    "omarchy.camera": { icon: "", font: "Font Awesome 6 Free" },
    "com.robi.calendar": { icon: "", font: "Font Awesome 6 Free" },
    "omarchy.clipboard": { icon: "", font: "Font Awesome 6 Free" },
    "robi.clipboard": { icon: "", font: "Font Awesome 6 Free" },
    "io.zet.todo-list": { icon: "", font: "Font Awesome 6 Free" },
    "edbron.cloud-drives": { icon: "", font: "Font Awesome 6 Free" },
    "io.github.metachow.local-drop": { icon: "", font: "Font Awesome 6 Free" },
    "io.github.ayan-de.android-mirror": { icon: "", font: "Font Awesome 6 Brands" },
    "io.github.ahmadrun.temp-mail": { icon: "", font: "Font Awesome 6 Free" }
  })

  function cycleMode() {
    var next = mode === "both" ? "popup" : (mode === "popup" ? "inline" : "both")
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function") {
      bar.shell.updateEntryInline(moduleName, { id: moduleName, mode: next })
    }
  }

  function indexOfSlot(list, slot) {
    for (var i = 0; i < list.length; i++) if (list[i] === slot) return i
    return -1
  }

  function sameSlots(first, second) {
    if (first.length !== second.length) return false
    for (var i = 0; i < first.length; i++) if (first[i] !== second[i]) return false
    return true
  }

  function findOwner() {
    var node = root.parent
    while (node) {
      // qmllint disable missing-property
      if (node.moduleName === root.moduleName && node.activeItem === root) {
        var slot = (node.owner && node.owner.widgetKey !== undefined) ? node.owner : node
        while (slot && slot.parent && slot.parent.parent && slot.parent.widgetKey !== undefined) {
          slot = slot.parent
        }
        ownerSlot = slot
        slotRow = slot ? slot.parent : null
        return !!(ownerSlot && slotRow)
      }
      // qmllint enable missing-property
      node = node.parent
    }
    ownerSlot = null
    slotRow = null
    return false
  }

  function findTraySlot() {
    if (!slotRow || !slotRow.children) return null
    for (var i = 0; i < slotRow.children.length; i++) {
      var child = slotRow.children[i]
      if (child && String(child.moduleName || "") === "omarchy.tray") return child
    }
    return null
  }

  function entryId(entry) {
    if (typeof entry === "string") return entry
    if (entry && typeof entry === "object" && entry.id !== undefined && entry.id !== null)
      return String(entry.id)
    return ""
  }

  function computeManagedSlots() {
    var result = []
    if (!slotRow || !slotRow.children || !traySlot) return result

    var slotById = ({})
    for (var i = 0; i < slotRow.children.length; i++) {
      var child = slotRow.children[i]
      if (!child || child === ownerSlot || child === traySlot) continue
      var cid = String(child.moduleName || "")
      if (cid) slotById[cid] = child
    }

    var rightList = (root.bar && root.bar.layoutConfig && Array.isArray(root.bar.layoutConfig.right))
      ? root.bar.layoutConfig.right
      : null

    if (rightList) {
      var trayLayoutIndex = -1
      for (var r = 0; r < rightList.length; r++) {
        if (entryId(rightList[r]) === "omarchy.tray") {
          trayLayoutIndex = r
          break
        }
      }
      if (trayLayoutIndex !== -1) {
        for (var j = 0; j < trayLayoutIndex; j++) {
          var id = entryId(rightList[j])
          if (!id || id === "robi.extra-tray" || id === "io.github.baranskyi.omafold" || id === "omarchy.tray") continue
          if (excludedIds.indexOf(id) !== -1) continue
          var slot = slotById[id]
          if (slot) result.push(slot)
        }
        return result
      }
    }

    var trayIndex = indexOfSlot(slotRow.children, traySlot)
    if (trayIndex === -1) return result
    for (var k = 0; k < trayIndex; k++) {
      var c = slotRow.children[k]
      if (!c || c === ownerSlot || c === traySlot) continue
      var fid = String(c.moduleName || "")
      if (!fid || fid === "robi.extra-tray" || fid === "io.github.baranskyi.omafold" || fid === "omarchy.tray") continue
      if (excludedIds.indexOf(fid) !== -1) continue
      result.push(c)
    }
    return result
  }

  function animationIndex(slot) {
    for (var i = 0; i < runningAnimations.length; i++)
      if (runningAnimations[i].slot === slot) return i
    return -1
  }

  function stopAnimation(slot) {
    var index = animationIndex(slot)
    if (index === -1) return
    var record = runningAnimations[index]
    var next = runningAnimations.slice()
    next.splice(index, 1)
    runningAnimations = next
    if (record.animation) {
      record.animation.stop()
      record.animation.destroy()
    }
  }

  function restoreSlot(slot) {
    if (!slot) return
    stopAnimation(slot)
    if (root.vertical) {
      slot.height = Qt.binding(function() { return slot.implicitHeight })
      // qmllint disable missing-property
      if (slot.Layout) slot.Layout.preferredHeight = Qt.binding(function() { return slot.implicitHeight })
      // qmllint enable missing-property
    } else {
      slot.width = Qt.binding(function() { return slot.implicitWidth })
      // qmllint disable missing-property
      if (slot.Layout) slot.Layout.preferredWidth = Qt.binding(function() { return slot.implicitWidth })
      // qmllint enable missing-property
    }
    slot.opacity = 1
    slot.clip = false
    slot.visible = true
  }

  function setSlotInstant(slot, open) {
    if (!slot) return
    stopAnimation(slot)
    if (root.vertical) {
      if (open) slot.height = Qt.binding(function() { return slot.implicitHeight })
      else slot.height = 0
      // qmllint disable missing-property
      if (slot.Layout) {
        if (open) slot.Layout.preferredHeight = Qt.binding(function() { return slot.implicitHeight })
        else slot.Layout.preferredHeight = 0
      }
      // qmllint enable missing-property
    } else {
      if (open) slot.width = Qt.binding(function() { return slot.implicitWidth })
      else slot.width = 0
      // qmllint disable missing-property
      if (slot.Layout) {
        if (open) slot.Layout.preferredWidth = Qt.binding(function() { return slot.implicitWidth })
        else slot.Layout.preferredWidth = 0
      }
      // qmllint enable missing-property
    }
    slot.opacity = open ? 1 : 0
    slot.clip = !open
    slot.visible = open
  }

  function slotExtent(slot) {
    return root.vertical ? slot.height : slot.width
  }

  function finishAnimation(slot, animation) {
    var index = animationIndex(slot)
    if (index === -1 || runningAnimations[index].animation !== animation) return
    var next = runningAnimations.slice()
    next.splice(index, 1)
    runningAnimations = next
    var shouldOpen = allowInline && inlineExpanded && indexOfSlot(managedSlots, slot) !== -1
    setSlotInstant(slot, shouldOpen)
    animation.destroy()
  }

  function animateSlot(slot, open) {
    if (!slot) return
    stopAnimation(slot)

    var extent = slotExtent(slot)
    var targetExtent = open ? (root.vertical ? slot.implicitHeight : slot.implicitWidth) : 0
    var dur = Style.duration(animationDuration)
    if (dur <= 0 || Math.abs(extent - targetExtent) < 0.5) {
      setSlotInstant(slot, open)
      return
    }

    slot.visible = true
    slot.clip = true
    var animation = transitionComponent.createObject(root, {
      targetSlot: slot,
      axis: root.vertical ? "height" : "width",
      extentFrom: extent,
      extentTo: targetExtent,
      opacityFrom: slot.opacity,
      opacityTo: open ? 1 : 0,
      transitionDuration: dur
    })
    if (!animation) {
      setSlotInstant(slot, open)
      return
    }

    var next = runningAnimations.slice()
    next.push({ slot: slot, animation: animation })
    runningAnimations = next
    animation.finished.connect(function() { root.finishAnimation(slot, animation) })
    animation.start()
  }

  function restoreAllManaged() {
    for (var i = 0; i < managedSlots.length; i++) restoreSlot(managedSlots[i])
  }

  function refreshSlots() {
    if ((!ownerSlot || !slotRow) && !findOwner()) return
    var nextTray = findTraySlot()
    if (traySlot !== nextTray) {
      traySlot = nextTray
      trayRoot = traySlot ? traySlot.activeItem : null
      syncTrayAttachment()
    } else if (traySlot && trayRoot !== traySlot.activeItem) {
      trayRoot = traySlot.activeItem
      syncTrayAttachment()
    }

    var nextManaged = computeManagedSlots()
    if (sameSlots(managedSlots, nextManaged)) return

    restoreAllManaged()
    managedSlots = nextManaged
    var showInline = allowInline && inlineExpanded
    for (var i = 0; i < managedSlots.length; i++) {
      setSlotInstant(managedSlots[i], showInline)
    }
  }

  function setInlineExpanded(open) {
    if (inlineExpanded === open) return
    inlineExpanded = open
    var showInline = allowInline && open
    for (var i = 0; i < managedSlots.length; i++) {
      animateSlot(managedSlots[i], showInline)
    }
  }

  onAllowInlineChanged: {
    if (!allowInline) {
      inlineExpanded = false
      for (var i = 0; i < managedSlots.length; i++) setSlotInstant(managedSlots[i], false)
    }
  }

  onExcludedIdsChanged: refreshSlots()

  function itemTreeHovered(item, depth, budget) {
    if (!item || depth < 0 || budget.count >= 60) return false
    budget.count++
    if (item.tooltipHovered === true || item.containsMouse === true) return true
    var children = item.children
    if (!children) return false
    for (var i = 0; i < children.length; i++)
      if (itemTreeHovered(children[i], depth - 1, budget)) return true
    return false
  }

  function slotKeepsOpen(slot) {
    if (!slot) return false
    var item = slot.activeItem
    if (slot.panelOpen === true || (item && item.opened === true)) return true
    if (slotExtent(slot) < 0.5) return false
    if (slot.hovered === true) return true
    return itemTreeHovered(item, 5, { count: 0 })
  }

  function shouldStayInlineOpen() {
    if (!allowInline || managedSlots.length === 0) return false
    if (trayRoot && trayRoot.drawerOpen === true && trayRoot.managePopupOpen !== true) return true
    if (!inlineExpanded) return false
    for (var i = 0; i < managedSlots.length; i++) {
      if (slotKeepsOpen(managedSlots[i])) return true
    }
    return false
  }

  // --- Tray Attachment (Popup injection & clean restoration) ---

  function findManagePopup(tRoot) {
    if (!tRoot) return null
    var kids = tRoot.children
    if (kids) {
      for (var i = 0; i < kids.length; i++) {
        var c = kids[i]
        if (c && typeof c.fittedContentHeight === "function" && c.open !== undefined) return c
      }
    }
    return null
  }

  function findManageColumn(popup) {
    if (!popup) return null
    var search = function(node, depth) {
      if (!node || depth > 5) return null
      if (node.spacing !== undefined && node.children && node.children.length >= 2) {
        var c0 = node.children[0]
        var c1 = node.children[1]
        if (c0 && c1 && c1.contentWidth !== undefined && c1.contentHeight !== undefined) return node
      }
      var kids = node.children
      if (kids) {
        for (var i = 0; i < kids.length; i++) {
          var found = search(kids[i], depth + 1)
          if (found) return found
        }
      }
      return null
    }
    return search(popup.contentItem || popup, 0)
  }

  function findListColumn(flick) {
    if (!flick || !flick.contentItem || !flick.contentItem.children) return null
    var kids = flick.contentItem.children
    for (var i = 0; i < kids.length; i++) {
      var c = kids[i]
      if (c && c.spacing !== undefined && c.implicitHeight !== undefined) return c
    }
    return null
  }

  function findHorizontalDrawerParts(tRoot) {
    if (!tRoot) return null
    var result = { expandIcon: null, trayClip: null, drawerContent: null }
    var walk = function(node, depth) {
      if (!node || depth > 6) return
      if (!result.expandIcon && node.textRotation !== undefined && node.onPressed !== undefined && node.text !== undefined) {
        result.expandIcon = node
      }
      if (!result.trayClip && node.clip === true && node.children && node.children.length === 1) {
        var child = node.children[0]
        if (child && child.children && child.children.length >= 2) {
          result.trayClip = node
          result.drawerContent = child
        }
      }
      var kids = node.children
      if (kids) {
        for (var i = 0; i < kids.length; i++) walk(kids[i], depth + 1)
      }
    }
    walk(tRoot, 0)
    return (result.expandIcon && result.trayClip && result.drawerContent) ? result : null
  }

  function detachFromTray() {
    if (attachedExtraGrid) {
      attachedExtraGrid.destroy()
      attachedExtraGrid = null
    }
    if (attachedManagePopup && attachedManageHeader && attachedManageListColumn && attachedTrayRoot) {
      var popup = attachedManagePopup
      var header = attachedManageHeader
      var listCol = attachedManageListColumn
      var col = attachedManageColumn
      var tRoot = attachedTrayRoot
      popup.contentHeight = Qt.binding(function() {
        return popup.fittedContentHeight(
          header.implicitHeight + (tRoot.allItems.length > 0 ? col.spacing + listCol.implicitHeight : 0),
          Style.space(420)
        )
      })
    }
    if (attachedManageFlick && attachedManageColumn && attachedManageHeader) {
      var flick = attachedManageFlick
      var col2 = attachedManageColumn
      var header2 = attachedManageHeader
      flick.height = Qt.binding(function() {
        return Math.max(0, col2.height - header2.height - col2.spacing)
      })
    }
    if (attachedTrayRoot) {
      var tr = attachedTrayRoot
      tr.visible = Qt.binding(function() { return tr.pinnedItems.length > 0 || tr.hasDrawer })
      if (attachedExpandIcon && attachedTrayClip && attachedDrawerContent) {
        var exp = attachedExpandIcon
        var clip = attachedTrayClip
        var content = attachedDrawerContent
        exp.x = Qt.binding(function() { return tr.fixedAtStart ? tr.revealExtent : 0 })
        clip.x = Qt.binding(function() { return tr.fixedAtStart ? 0 : exp.width })
        content.x = Qt.binding(function() { return tr.fixedAtStart ? tr.revealExtent - tr.drawerExtent : 0 })
      }
    }
    attachedTrayRoot = null
    attachedManagePopup = null
    attachedManageColumn = null
    attachedManageHeader = null
    attachedManageFlick = null
    attachedManageListColumn = null
    attachedExtraGrid = null
    attachedExpandIcon = null
    attachedTrayClip = null
    attachedDrawerContent = null
  }

  function attachToTray(tRoot) {
    if (!tRoot || attachedTrayRoot === tRoot) return
    detachFromTray()

    var popup = findManagePopup(tRoot)
    var col = findManageColumn(popup)
    if (!popup || !col || col.children.length < 2) return

    var header = col.children[0]
    var flick = col.children[1]
    var listCol = findListColumn(flick)
    if (!header || !flick || !listCol) return

    var grid = extraGridComponent.createObject(col, {
      controller: root,
      trayRoot: tRoot,
      width: Qt.binding(function() { return col.width })
    })
    if (!grid) return

    // Place grid above manageHeader and manageFlick inside manageColumn
    header.parent = null
    flick.parent = null
    header.parent = col
    flick.parent = col

    attachedTrayRoot = tRoot
    attachedManagePopup = popup
    attachedManageColumn = col
    attachedManageHeader = header
    attachedManageFlick = flick
    attachedManageListColumn = listCol
    attachedExtraGrid = grid

    popup.contentHeight = Qt.binding(function() {
      var extra = (grid && grid.visible) ? (grid.implicitHeight + col.spacing) : 0
      var base = header.implicitHeight + (tRoot.allItems.length > 0 ? col.spacing + listCol.implicitHeight : 0)
      return popup.fittedContentHeight(extra + base, Style.space(420))
    })

    flick.height = Qt.binding(function() {
      var extra = (grid && grid.visible) ? (grid.implicitHeight + col.spacing) : 0
      return Math.max(0, col.height - header.height - col.spacing - extra)
    })

    tRoot.visible = Qt.binding(function() {
      return tRoot.pinnedItems.length > 0 || tRoot.hasDrawer || root.managedSlots.length > 0
    })

    // Place tray drawer contents to the left of the chevron so collapsed bar
    // icons and tray icons appear together instead of split by the chevron.
    if (!root.vertical && !tRoot.fixedAtStart) {
      var parts = findHorizontalDrawerParts(tRoot)
      if (parts) {
        attachedExpandIcon = parts.expandIcon
        attachedTrayClip = parts.trayClip
        attachedDrawerContent = parts.drawerContent
        parts.expandIcon.x = Qt.binding(function() { return tRoot.revealExtent })
        parts.trayClip.x = 0
        parts.drawerContent.x = Qt.binding(function() { return tRoot.revealExtent - tRoot.drawerExtent })
      }
    }
  }

  function syncTrayAttachment() {
    if (trayRoot) attachToTray(trayRoot)
    else detachFromTray()
  }

  // --- Widget icon & trigger helpers for popup grid ---

  function slotMetadata(slot) {
    if (!slot) return null
    // qmllint disable missing-property
    if (slot.registryMetadata) return slot.registryMetadata
    if (slot.host && slot.host.registryMetadata) return slot.host.registryMetadata
    // qmllint enable missing-property
    return null
  }

  function findOpener(item, depth) {
    if (!item || depth > 8) return null
    if (typeof item.triggerPress === "function") return item
    if (item.tooltipText !== undefined && String(item.tooltipText).trim().length > 0) return item
    if (typeof item.onPressed === "function") return item
    var kids = item.children
    if (!kids) return null
    for (var i = 0; i < kids.length; i++) {
      var found = findOpener(kids[i], (depth || 0) + 1)
      if (found) return found
    }
    return null
  }

  function slotIcon(slot) {
    if (!slot) return "󰇄"
    var id = String(slot.moduleName || "")
    var openerItem = findOpener(slot.activeItem, 0)
    if (openerItem) {
      if (openerItem.text && typeof openerItem.text === "string" && openerItem.text.trim().length > 0)
        return openerItem.text
      if (openerItem.iconText && typeof openerItem.iconText === "string" && openerItem.iconText.trim().length > 0)
        return openerItem.iconText
    }
    var known = iconMap[id]
    if (known && known.icon) return known.icon
    var meta = slotMetadata(slot)
    if (meta && meta.icon) return meta.icon
    return "󰇄"
  }

  function slotFontFamily(slot) {
    if (!slot) return "Material Design Icons, Font Awesome 6 Free"
    var id = String(slot.moduleName || "")
    var openerItem = findOpener(slot.activeItem, 0)
    if (openerItem && openerItem.font && openerItem.font.family) return openerItem.font.family
    if (openerItem && openerItem.fontFamily) return openerItem.fontFamily
    var known = iconMap[id]
    if (known && known.font) return known.font
    return "Material Design Icons, Font Awesome 6 Free, Font Awesome 6 Brands"
  }

  function slotTitle(slot) {
    if (!slot) return ""
    var openerItem = findOpener(slot.activeItem, 0)
    if (openerItem && openerItem.tooltipText && String(openerItem.tooltipText).trim().length > 0)
      return String(openerItem.tooltipText)
    var meta = slotMetadata(slot)
    if (meta && meta.displayName) return String(meta.displayName)
    var id = String(slot.moduleName || "")
    var parts = id.split(".")
    var name = parts[parts.length - 1]
    return name.charAt(0).toUpperCase() + name.slice(1).replace(/-/g, " ")
  }

  function triggerSlot(slot, buttonCode) {
    var b = buttonCode || Qt.LeftButton
    if (!slot) return
    var item = slot.activeItem
    if (!item) return

    if (b === Qt.LeftButton) {
      if (typeof item.toggle === "function") { item.toggle(); return }
      if (typeof item.open === "function") { item.open(); return }
      if (typeof item.show === "function") { item.show(); return }
    }

    var openerItem = findOpener(item, 0)
    if (openerItem) {
      if (typeof openerItem.triggerPress === "function") { openerItem.triggerPress(b); return }
      if (typeof openerItem.onPressed === "function") { openerItem.onPressed(b); return }
      if (typeof openerItem.clicked === "function") { openerItem.clicked(null); return }
    }

    if (root.bar && typeof root.bar.pressModuleClickTarget === "function") {
      root.bar.pressModuleClickTarget(slot, b, 10, 10)
    }
  }

  Component {
    id: extraGridComponent
    ExtraTrayGrid {}
  }

  Component {
    id: transitionComponent

    ParallelAnimation {
      id: anim
      required property var targetSlot
      required property string axis
      required property real extentFrom
      required property real extentTo
      required property real opacityFrom
      required property real opacityTo
      required property int transitionDuration

      NumberAnimation {
        target: anim.targetSlot
        property: anim.axis
        from: anim.extentFrom
        to: anim.extentTo
        duration: anim.transitionDuration
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }

      NumberAnimation {
        target: anim.targetSlot.Layout ? anim.targetSlot.Layout : anim.targetSlot
        property: anim.targetSlot.Layout
          ? (anim.axis === "height" ? "preferredHeight" : "preferredWidth")
          : anim.axis
        from: anim.extentFrom
        to: anim.extentTo
        duration: anim.transitionDuration
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }

      NumberAnimation {
        target: anim.targetSlot
        property: "opacity"
        from: anim.opacityFrom
        to: anim.opacityTo
        duration: anim.transitionDuration
        easing.type: Easing.OutCubic
      }
    }
  }

  Connections {
    target: root.bar
    function onLayoutConfigChanged() {
      Qt.callLater(root.refreshSlots)
    }
  }

  Connections {
    target: root.slotRow
    function onChildrenChanged() {
      Qt.callLater(root.refreshSlots)
    }
  }

  Connections {
    target: root.traySlot
    function onActiveItemChanged() {
      root.trayRoot = root.traySlot ? root.traySlot.activeItem : null
      root.syncTrayAttachment()
    }
    function onXChanged() {
      Qt.callLater(root.refreshSlots)
    }
    function onYChanged() {
      Qt.callLater(root.refreshSlots)
    }
  }

  Connections {
    target: root.trayRoot
    function onDrawerOpenChanged() {
      if (root.shouldStayInlineOpen()) {
        root.lastActiveAt = Date.now()
        root.setInlineExpanded(true)
      }
    }
  }

  Timer {
    id: pollTimer
    interval: 80
    repeat: true
    running: root.inlineExpanded || !root.trayRoot
    onTriggered: {
      if (!root.trayRoot) {
        root.refreshSlots()
        return
      }
      if (root.shouldStayInlineOpen()) {
        root.lastActiveAt = Date.now()
        root.setInlineExpanded(true)
        return
      }
      if (root.inlineExpanded && (Date.now() - root.lastActiveAt) >= root.collapseDelay) {
        root.setInlineExpanded(false)
      }
    }
  }

  Component.onCompleted: {
    Qt.callLater(refreshSlots)
  }

  Component.onDestruction: {
    detachFromTray()
    restoreAllManaged()
  }
}
