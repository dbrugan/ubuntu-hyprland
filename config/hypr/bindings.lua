-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   Super + K

-- Removed project binding groups: capture/share, shell/laptop toggles, panels,
-- reminders, window groups, workspace/monitor extras, zoom, and close-all.
-- Only shell menus and universal copy/cut/paste stay from the Ubuntu defaults.
hl.unbind("SUPER + SHIFT + SPACE")
hl.unbind("SUPER + BACKSPACE")
hl.unbind("SUPER + SHIFT + BACKSPACE")
hl.unbind("SUPER + CTRL + BACKSPACE")

hl.unbind("SUPER + CTRL + I")
hl.unbind("SUPER + CTRL + N")
hl.unbind("SUPER + CTRL + Delete")
hl.unbind("SUPER + CTRL + ALT + Delete")
hl.unbind("switch:on:Lid Switch")
hl.unbind("switch:off:Lid Switch")

hl.unbind("PRINT")
hl.unbind("ALT + PRINT")
hl.unbind("SUPER + PRINT")
hl.unbind("SUPER + CTRL + PRINT")
hl.unbind("SUPER + CTRL + S")
hl.unbind("SUPER + CTRL + PERIOD")

hl.unbind("SUPER + CTRL + R")
hl.unbind("SUPER + CTRL + ALT + R")
hl.unbind("SUPER + SHIFT + CTRL + R")

hl.unbind("SUPER + CTRL + ALT + T")
hl.unbind("SUPER + CTRL + ALT + B")
hl.unbind("SUPER + CTRL + ALT + W")

hl.unbind("SUPER + CTRL + A")
hl.unbind("SUPER + CTRL + B")
hl.unbind("SUPER + CTRL + W")
hl.unbind("SUPER + CTRL + T")

hl.unbind("SUPER + CTRL + Z")
hl.unbind("SUPER + CTRL + ALT + Z")
hl.unbind("SUPER + CTRL + L")

hl.unbind("SUPER + P")
hl.unbind("SUPER + J")

-- SUPER + SHIFT + F is the Ubuntu file manager; togglefit takes the key.
hl.unbind("SUPER + SHIFT + F")
hl.unbind("CTRL + ALT + DELETE")
hl.unbind("SUPER + TAB")
hl.unbind("SUPER + SHIFT + TAB")
hl.unbind("SUPER + CTRL + TAB")

hl.unbind("SUPER + SHIFT + ALT + LEFT")
hl.unbind("SUPER + SHIFT + ALT + RIGHT")
hl.unbind("SUPER + SHIFT + ALT + UP")
hl.unbind("SUPER + SHIFT + ALT + DOWN")

hl.unbind("SUPER + G")
hl.unbind("SUPER + ALT + G")
hl.unbind("SUPER + ALT + LEFT")
hl.unbind("SUPER + ALT + RIGHT")
hl.unbind("SUPER + ALT + UP")
hl.unbind("SUPER + ALT + DOWN")
hl.unbind("SUPER + ALT + TAB")
hl.unbind("SUPER + ALT + SHIFT + TAB")
hl.unbind("SUPER + ALT + mouse_down")
hl.unbind("SUPER + ALT + mouse_up")

hl.unbind("SUPER + CTRL + LEFT")
hl.unbind("SUPER + CTRL + RIGHT")

for index = 1, 5 do
  hl.unbind("SUPER + ALT + code:" .. tostring(index + 9))
end

for workspace = 1, 10 do
  hl.unbind("SUPER + SHIFT + ALT + code:" .. tostring(workspace + 9))
end

hl.unbind("SUPER + code:61")
hl.unbind("SUPER + ALT + code:61")

-- Terminal and file manager. SUPER + RETURN keeps the Ubuntu default; this
-- adds the familiar CTRL + ALT + T chord on the same launcher.
o.bind("SUPER + RETURN", "Terminal", 'uwsm-app -- xdg-terminal-exec --dir="$(ub-cmd-terminal-cwd)"')
o.bind("CTRL + ALT + T", "Terminal", 'uwsm-app -- xdg-terminal-exec --dir="$(ub-cmd-terminal-cwd)"')
o.bind("SUPER + E", "File manager", "uwsm-app -- dolphin")
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", 'uwsm-app -- dolphin "$(ub-cmd-terminal-cwd)"')

-- Session.
o.bind("SUPER + Q", "Quit application", "ub-hyprland-window-quit")
o.bind("SUPER + ALT + ESCAPE", "Force quit application", "ub-hyprland-window-force-quit")
o.bind("SUPER + M", "Log out", "ub-system-logout")
o.bind("CTRL + ALT + L", "Lock system", "ub-system-lock")

-- Scrolling layout.
o.bind("SUPER + SHIFT + H", "Move window to left column", hl.dsp.layout("movewindowto l"))
o.bind("SUPER + SHIFT + L", "Move window to right column", hl.dsp.layout("movewindowto r"))
o.bind("SUPER + SHIFT + K", "Move window up", hl.dsp.layout("movewindowto u"))
o.bind("SUPER + SHIFT + J", "Move window down", hl.dsp.layout("movewindowto d"))
o.bind("SUPER + P", "Promote window to its own column", hl.dsp.layout("promote"))
o.bind("SUPER + SHIFT + F", "Toggle fit", hl.dsp.layout("togglefit"))
o.bind("SUPER + CTRL + ALT + PERIOD", "Widen column", hl.dsp.layout("colresize +conf"))
o.bind("SUPER + CTRL + ALT + comma", "Narrow column", hl.dsp.layout("colresize -conf"))
o.bind("SUPER + SHIFT + CTRL + ALT + PERIOD", "Swap column right", hl.dsp.layout("swapcol r"))
o.bind("SUPER + SHIFT + CTRL + ALT + comma", "Swap column left", hl.dsp.layout("swapcol l"))

-- Scrolling focus.
o.bind("SUPER + ALT + H", "Focus left column", hl.dsp.layout("focus l"))
o.bind("SUPER + ALT + L", "Focus right column", hl.dsp.layout("focus r"))
o.bind("SUPER + ALT + K", "Focus column above", hl.dsp.layout("focus u"))
o.bind("SUPER + ALT + J", "Focus column below", hl.dsp.layout("focus d"))

-- Workspace cycling.
o.bind("SUPER + CTRL + LEFT", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))
o.bind("SUPER + CTRL + RIGHT", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))

-- Applications.
o.bind("SUPER + SHIFT + N", "Editor", "ub-launch-editor")
o.bind("SUPER + SHIFT + D", "Docker", "ub-launch-tui lazydocker")

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Ubuntu root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Ubuntu menu", "ub-menu")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")
