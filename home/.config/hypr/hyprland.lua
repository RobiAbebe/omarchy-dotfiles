-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Workspace Grid plugin: guarded loaders, no-ops if the plugin is removed.
-- wsanim.lua (direction-aware slide for every workspace switch) must load
-- before Omarchy's defaults, because keybindings capture hl.dsp.focus when
-- they are created. grid.lua (gestures + keys) loads after the defaults.
hl.env("OMARCHY_WS_COLS", "5")
hl.env("OMARCHY_WS_ROWS", "2")
local grid_plugin_root = (os.getenv("HOME") or "") .. "/.config/omarchy/plugins/com.robi.workspace-grid/hypr"
local function load_grid_file(name)
  local path = grid_plugin_root .. "/" .. name
  local file = io.open(path, "r")
  if file then
    file:close()
    dofile(path)
  end
end

load_grid_file("wsanim.lua")

-- Load Omarchy defaults.
-- (Keybinding Guide: guarded Hyprland loader for its Learning Mode bridge.)
local guide_root = (os.getenv("HOME") or "") .. "/.config/omarchy/plugins/io.github.ctl0v0.keybinding-guide/hypr"
local function load_guide_file(name)
  local path = guide_root .. "/" .. name
  local file = io.open(path, "r")
  if file then
    file:close()
    dofile(path)
  end
end

load_guide_file("keybinding-guide-preload.lua")
require("default.hypr.omarchy")
load_guide_file("keybinding-guide.lua")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Load settings written by OmaControl (omacontrol:managed).
-- It belongs above the toggles below: those turn the laptop
-- display off with a monitor rule, and a rule of ours read
-- afterwards would replace it and put the display back on.
require("hypr.omacontrol")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Workspace Grid plugin: touchpad gestures + arrow-key 2D navigation.
load_grid_file("grid.lua")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Load settings written by OmaSettings (omasettings:managed).
require("hypr.omasettings")

-- Nuzz's floating mini timer is a transparent capsule window with its own
-- pill-shaped shadow. Hyprland can't round a window past 20px, so a window
-- border always shows as a rounded rectangle around the capsule. Drop the
-- border on just this window; the pill stays the only visible edge.
o.window({ title = "^(Nuzz mini timer)$" }, { border_size = 0 })

