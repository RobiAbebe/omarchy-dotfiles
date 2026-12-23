-- Material 3 Expressive — Hyprland bouncy animations + M3E borders (Monochrome)
hl.curve("m3_spatial_fast",    { type = "bezier", points = { { 0.42, 1.67 }, { 0.21, 0.90 } } })
hl.curve("m3_spatial_default", { type = "bezier", points = { { 0.38, 1.21 }, { 0.22, 1.00 } } })
hl.curve("m3_spatial_slow",   { type = "bezier", points = { { 0.39, 1.29 }, { 0.35, 0.98 } } })
hl.curve("m3_effects_fast",    { type = "bezier", points = { { 0.31, 0.94 }, { 0.34, 1.00 } } })
hl.curve("m3_effects_default", { type = "bezier", points = { { 0.34, 0.80 }, { 0.34, 1.00 } } })
hl.curve("m3_effects_slow",   { type = "bezier", points = { { 0.34, 0.88 }, { 0.34, 1.00 } } })

hl.config({
  decoration = {
    rounding = 12,
  },
})

local active_border_color = { colors = { "#C7C5D0", "#B9C7D4" }, angle = 45 }
local inactive_border_color = "rgba(46464Aaa)"

hl.config({
  general = {
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },
  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
  },
})

hl.animation({ enabled = true, leaf = "global", speed = 1.0, bezier = "m3_spatial_default" })
hl.animation({ enabled = true, leaf = "windowsIn", speed = 4.2, bezier = "m3_spatial_fast", style = "popin 65%" })
hl.animation({ enabled = true, leaf = "windowsOut", speed = 3.5, bezier = "m3_effects_fast", style = "popin 80%" })
hl.animation({ enabled = true, leaf = "windowsMove", speed = 4.0, bezier = "m3_spatial_default" })
hl.animation({ enabled = true, leaf = "fadeIn", speed = 2.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "fadeOut", speed = 2.5, bezier = "m3_effects_fast" })
hl.animation({ enabled = true, leaf = "fadeSwitch", speed = 3.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "fadeShadow", speed = 3.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "fadeDim", speed = 3.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "border", speed = 4.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "borderangle", speed = 8.0, bezier = "m3_effects_default" })
hl.animation({ enabled = true, leaf = "workspaces", speed = 5.0, bezier = "m3_spatial_default", style = "fade" })
hl.animation({ enabled = true, leaf = "specialWorkspace", speed = 5.0, bezier = "m3_spatial_default" })

hl.config({
  decoration = {
    rounding = 16,
    blur = {
      enabled = true,
      size = 8,
      passes = 3,
      new_optimizations = true,
      vibrancy = 0.2,
      noise = 0.02,
      brightness = 1.0,
      contrast = 0.95,
    },
  },
})
hl.layer_rule({ match = { namespace = "omarchy-bar" }, blur = true })

-- No blur behind notification / popup layers (kept fully opaque).
hl.layer_rule({ match = { namespace = "omarchy-notifications" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-menu" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-launcher" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-osd" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-reminders" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-polkit" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-clipboard" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-emojis" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-image-selector" }, blur = false })
hl.layer_rule({ match = { namespace = "omarchy-network-qr" }, blur = false })
hl.layer_rule({ match = { namespace = "quick-notes" }, blur = false })
hl.layer_rule({ match = { namespace = "robi.m3expressive" }, blur = false })

hl.env("XCURSOR_SIZE", "28")
