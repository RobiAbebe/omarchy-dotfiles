-- Change the default Omarchy look'n'feel.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
-- hl.config({
--   general = {
--     -- No gaps between windows or borders.
--     gaps_in = 0,
--     gaps_out = 0,
--     border_size = 0,
--
--     -- Change to niri-like side-scrolling layout.
--     layout = "scrolling",
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
-- hl.config({
--   decoration = {
--     -- Use round window corners.
--     rounding = 8,
--
--     -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
--     dim_inactive = true,
--     dim_strength = 0.15,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
-- hl.config({
--   scrolling = {
--     -- See only one column per screen instead of two.
--     column_width = 0.97,
--   },
-- })

-- Terminal + glass-bar additions carried from the sda3 install.
-- Ghostty as the system default terminal (for things that read $TERMINAL).
hl.env("TERMINAL", "ghostty")

-- Glass top bar scrim: subtle theme-tinted backdrop the shell.toml references,
-- kept light for the integrated GPU.
hl.config({
  decoration = {
    blur = {
      enabled = true,
      size = 5,
      passes = 2,
      vibrancy = 0.1,
      noise = 0.02,
      brightness = 1.0,
      contrast = 1.0,
    },
  },
})
hl.layer_rule({ match = { namespace = "omarchy-bar" }, blur = true })

-- Fast slide workspace transitions (speed unit is ds: 3 = 300ms).
-- The workspace-grid plugin overrides the slide *direction* per grid move
-- (slide left/right, slidevert top/bottom); this is the fallback style used
-- for bar clicks and every other workspace switch.
hl.curve("snapOut", { type = "bezier", points = { { 0.05, 0.8 }, { 0.18, 1 } } })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "snapOut", style = "slide" })

-- macOS-style cursor everywhere in this session.
hl.env("XCURSOR_THEME", "MacTahoe-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "MacTahoe-cursors")
hl.env("HYPRCURSOR_SIZE", "24")

-- Force software-rendered cursors so the theme swap renders immediately
-- (hardware KMS cursor planes keep showing the stale default buffer).
hl.config({
  cursor = {
    no_hardware_cursors = 1,
  },
})

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- notch-look: rounding (managed by `notch-look round <px>|off`)
-- Rounded windows. Omarchy's own panels, menus, notifications, the dock and
-- the OSD take their corner radius from this same value.
hl.config({
  decoration = {
    rounding = 14,
    rounding_power = 2.6,
  },
})
-- notch-look: end rounding

-- notch-look: frost (managed by `notch-look surfaces on|off`)
-- Frosted glass behind the notch, the side strip, the dock, notifications and
-- Omarchy's panels, using Omarchy's own glass blur (so `omarchy toggle
-- animations`, which turns blur off on slow GPUs, still wins).
require("default.hypr.glass")()
hl.layer_rule({
  match = { namespace = "^(mike-notch|mike-side-notch|omarchy-dock|omarchy-dock-apps|omarchy-notifications|omarchy-keyboard-panel|omarchy-osd|omarchy-reminders)$" },
  blur = true,
  ignore_alpha = 0.04,
})
-- Menus dim the screen behind them a little; only their card is frosted.
hl.layer_rule({
  match = { namespace = "^(omarchy-menu|omarchy-clipboard|omarchy-emojis)$" },
  blur = true,
  ignore_alpha = 0.5,
})
-- notch-look: end frost

-- notch-look: motion (managed by `notch-look motion on|off`)
-- Smooth, iOS-like window motion: quick off the mark, soft to rest, with
-- workspaces sliding and a soft shadow under each window.
hl.curve("notchOut", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("notchSoft", { type = "bezier", points = { { 0.32, 0.72 }, { 0, 1 } } })
hl.curve("notchInOut", { type = "bezier", points = { { 0.65, 0 }, { 0.35, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.2, bezier = "notchOut", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.4, bezier = "notchInOut", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.6, bezier = "notchOut" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 3.2, bezier = "notchSoft" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.6, bezier = "notchSoft" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4.4, bezier = "notchOut", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.4, bezier = "notchOut", style = "slidevert" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3.6, bezier = "notchOut", style = "popin 94%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.4, bezier = "notchInOut", style = "fade" })
hl.config({ decoration = { shadow = { enabled = true, range = 22, render_power = 3, color = "rgba(00000048)" } } })
-- notch-look: end motion
