-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
hl.unbind("SUPER + SPACE")
o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-shell shell toggle omarchy.menu")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

-- Personal bindings carried over from the previous config:
-- SUPER + B / SUPER + E / SUPER + M (browser, file manager, system menu).
o.bind("SUPER + B", "Browser", { omarchy = "browser" })
o.bind("SUPER + E", "File manager (strata)", "strata")
hl.unbind("SUPER + M")
o.bind("SUPER + M", "System menu", { menu = "system" })
o.bind("SUPER + N", "Notion", "omarchy-launch-webapp \"https://app.notion.com/\"")

-- QuickApps radial launcher (ironman theme).
--o.bind("SUPER + D", "QuickApps launcher", "quickshell -p /home/robi/.local/share/omarchy-quickapps/ironman/shell.qml")

-- Lock screen explorer (omarchy-lock-explorer plugin).
o.bind("SUPER + SHIFT + L", "Lock screen explorer", "omarchy-shell lock explore")

-- Grid workspace arrow keys & window moves now come from the
-- com.robi.workspace-grid plugin (hypr/grid.lua), loaded from hyprland.lua.

-- OpenCode AI agent.
o.bind("SUPER + O", "OpenCode", "opencode")

-- Clipboard history on SUPER+SHIFT+V (default SUPER+V remains universal paste).
o.bind("SUPER + SHIFT + V", "Clipboard history", { panel = "omarchy.clipboard" })

-- Keybindings cheat sheet on SUPER + K (Omarchy's default learn menu,
-- restored after removing the external "Super+K Alternative" plugin).
o.rebind("SUPER + K", "Keybindings", { menu = "learn.keybindings" })


-- [omarchy-calendar]
-- Opens the native calendar panel. Replaces the default HEY webapp calendar.
-- Remove this block (and reload Hyprland) to get the default back.
hl.unbind("SUPER + SHIFT + C")
o.bind("SUPER + SHIFT + C", "Calendar", "omarchy-calendar open")
-- [/omarchy-calendar]

-- Vicinae launcher on Alt + Space (was: Toggle dictation).
-- Right Alt still does push-to-talk, and F9 / SUPER + CTRL + X are kept below.
hl.unbind("ALT + SPACE")
o.bind("ALT + SPACE", "Vicinae", "vicinae toggle")

-- Dictation keys from before Alt + Space and Right Alt became the defaults.
-- Remove these lines to give the keys back to applications.
if o.dictation_installed and o.dictation_installed() then
  hl.unbind("ALT + Alt_R")
  o.bind_hold("Menu", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
  o.rebind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end


-- [lifeos] (added for ~/Work/lifeos; remove this block to undo)
-- Super + Alt + Space opens Life OS quick capture: type anything and Claude
-- turns it into proposals that wait for you in Life OS.
o.bind("SUPER + ALT + SPACE", "Life OS quick capture", os.getenv("HOME") .. "/.local/bin/lifeos quick")
o.window({ class = "^lifeos$", title = "^Life OS Capture$" }, { float = true, center = true, pin = true, size = { 620, 168 } })
-- [/lifeos]

-- oma-ai (managed by oma-ai bin/install)
o.bind("Control_R", "Oma AI: double-tap to ask about the screen", "oma-ai tap", { release = true, ignore_mods = true, non_consuming = true })
hl.layer_rule({ match = { namespace = "^oma-ai$" }, no_anim = true, animation = "none" })
