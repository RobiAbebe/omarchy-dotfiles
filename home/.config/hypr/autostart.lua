-- Extra autostart processes.
-- o.launch_on_start("my-service")

-- Apply the macOS cursor theme on every login (env vars in looknfeel.lua set
-- it for GTK/apps; this pushes it to the live Hyprland compositor too).
o.exec_on_start("hyprctl setcursor MacTahoe-cursors 24")

-- oma-ai (managed by oma-ai bin/install)
o.exec_on_start("oma-ai daemon")

-- [lifeos] opens the app at login (its tracker is the lifeos-track service; remove this block to undo)
o.launch_on_start(os.getenv("HOME") .. "/.local/bin/lifeos")
-- [/lifeos]
