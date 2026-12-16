-- Hyprland 0.56 config: Omarchy-style keys, Noctalia shell
-- Wiki: https://wiki.hypr.land/Configuring/Start/


------------------
---- MONITORS ----
------------------

-- Laptop panel: its preferred mode, automatic scale. Set your own here (e.g. scale = 1.5).
-- disabled = false: re-applying this rule must also undo an earlier "laptop screen off"
laptop_rule = { output = "eDP-1", mode = "preferred", position = "0x0", scale = "auto", disabled = false }
hl.monitor(laptop_rule)
-- Your own monitors by name (works on any port), e.g.:
-- hl.monitor({ output = "desc:<hyprctl monitors: description>", mode = "2560x1440@100", position = "auto-right", scale = 1 })
PHONE = "PHONE"   -- name kept so code that skips a headless VNC screen stays valid; nothing creates it
-- Any other screen: preferred mode, placed automatically
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- Modes (Super+F1/F2/F3, helium-mode): each mode owns ten workspaces - office 1-10, devops 11-20,
-- hacking 21-30. Super+1..0 always mean "1-10 of the current mode", and switching only changes
-- which set the screens show, so every window stays exactly where it was. The look (colours,
-- wallpaper, orb), notifications and the flash are done by ~/.local/bin/helium-mode.
local HOME = os.getenv("HOME")
local MODES = {
    { name = "office",  label = "Office",  key = "F1", base = 0,  scheme = "-", wallpaper = "-", orb = "Jarvis", dnd = "off", apps = {} },
    { name = "devops",  label = "DevOps",  key = "F2", base = 10, scheme = "omarchy-tokyo-night",
      wallpaper = "-", orb = "Theme", dnd = "on",
      -- apps opened on entering the mode, e.g. { ws = 1, class = "brave-example.com__-Default", cmd = "helium-webapp https://example.com" }
      apps = {} },
    { name = "hacking", label = "Hacking", key = "F3", base = 20, scheme = "helium-hacking",
      wallpaper = "-", orb = "Theme", dnd = "on", apps = {} },
}
local MODE_FILE = HOME .. "/.local/state/helium/mode"   -- the bar watches it
local function find_mode(name)
    for _, m in ipairs(MODES) do if m.name == name then return m end end
end
local mode = (function()
    local f = io.open(MODE_FILE)
    if not f then return MODES[1] end
    local name = f:read("l"); f:close()
    return find_mode(name) or MODES[1]
end)()

-- Any external monitor (whatever port) is the main one: slots 1-5 there, 6-10 on the laptop
-- (for every mode). Only the laptop (or only the monitor, lid closed): everything on that one.
-- Persistent = always exists, so the bar can show the current mode's ten.
local function screens(gone)
    local main, has_laptop = nil, false
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == "eDP-1" then has_laptop = true
        elseif m.name ~= gone and m.name ~= PHONE and not main then main = m.name end
    end
    local second = has_laptop and "eDP-1" or main
    main = main or "eDP-1"
    return main, second or main
end
local function place_workspaces(gone, move)
    local main, second = screens(gone)
    for _, md in ipairs(MODES) do
        for i = 1, 10 do
            local id, mon = tostring(md.base + i), i <= 5 and main or second
            hl.workspace_rule({ workspace = id, monitor = mon, persistent = true, default = (md == mode and (i == 1 or i == 6)) })
            if move and hl.get_workspace(id) then hl.dispatch(hl.dsp.workspace.move({ workspace = id, monitor = mon })) end
        end
    end
    if not move then return end
    -- A screen that comes back (monitor on / replugged) is handed a spare workspace (31...).
    -- Show the mode's slot there instead: main -> 1, laptop -> 6. The focused screen goes last.
    local cur, todo = hl.get_active_monitor(), {}
    for _, m in ipairs(hl.get_monitors()) do
        local ws = hl.get_active_workspace(m.name)
        if m.name ~= PHONE and m.name ~= gone and ws and not (ws.id > mode.base and ws.id <= mode.base + 10) then
            local slot = tostring(mode.base + ((m.name == main) and 1 or 6))
            if cur and m.name == cur.name then todo[#todo + 1] = slot else table.insert(todo, 1, slot) end
        end
    end
    for _, slot in ipairs(todo) do hl.dispatch(hl.dsp.focus({ workspace = slot })) end
end
place_workspaces(nil, false)

-- Slot 1-10 of the current mode, and stepping through this screen's slots (both screens:
-- five each; one screen: all ten)
local function slot_ws(i) return tostring(mode.base + i) end
local function ws_step(dir)
    local ws = hl.get_active_workspace()
    local i = ws and ws.id > mode.base and ws.id <= mode.base + 10 and ws.id - mode.base
    if not i then return hl.dispatch(hl.dsp.focus({ workspace = slot_ws(1) })) end
    local main, second = screens()
    local lo, n = 1, 10
    if main ~= second then lo, n = (i <= 5) and 1 or 6, 5 end
    hl.dispatch(hl.dsp.focus({ workspace = slot_ws(lo + (i - lo + dir) % n) }))
end

-- Switch mode: remember what each screen showed, show the new mode's set (the screen under
-- the cursor last, so focus stays there), open its apps if they aren't open in it yet, then
-- helium-mode does the look in the background.
local remembered = {}   -- per mode: the slot each screen showed when you left (until a reload)
local function set_mode(name)
    local new = find_mode(name)
    if not new or new == mode then return end
    local old, cur = mode, hl.get_active_monitor()
    local mem = {}
    for _, m in ipairs(hl.get_monitors()) do
        local ws = hl.get_active_workspace(m.name)
        if ws and ws.id > old.base and ws.id <= old.base + 10 then
            if cur and m.name == cur.name then mem[#mem + 1] = ws.id - old.base
            else table.insert(mem, 1, ws.id - old.base) end
        end
    end
    remembered[old.name] = mem
    mode = new
    local f = io.open(MODE_FILE, "w")
    if f then f:write(new.name, "\n"); f:close() end

    local slots = remembered[new.name]
    if not slots or #slots == 0 then
        local main, second = screens()
        slots = main == second and { 1 } or ((cur and cur.name == main) and { 6, 1 } or { 1, 6 })
    end
    for _, i in ipairs(slots) do hl.dispatch(hl.dsp.focus({ workspace = slot_ws(i) })) end

    for _, a in ipairs(new.apps) do
        local open = false
        for _, w in ipairs(hl.get_windows({ class = a.class })) do
            local id = w.workspace and w.workspace.id or 0
            if id > new.base and id <= new.base + 10 then open = true; break end
        end
        if not open then hl.exec_cmd(a.cmd, { workspace = slot_ws(a.ws) .. " silent" }) end
    end
    hl.exec_cmd(string.format("helium-mode %s %s %s '%s' %s %s", new.name, old.name, new.scheme, new.wallpaper, new.orb, new.dnd))
end
-- Re-placed after a reload and whenever a screen comes or goes (0.6 s later: during the
-- event a removed monitor can still be listed). No monitors = config check: skip timers.
if #hl.get_monitors() > 0 then
    hl.timer(function() place_workspaces(nil, true) end, { timeout = 300, type = "oneshot" })
end
hl.on("monitor.added", function()
    hl.timer(function() place_workspaces(nil, true) end, { timeout = 600, type = "oneshot" })
end)
hl.on("monitor.removed", function(monitor)
    local gone = monitor and monitor.name
    hl.timer(function() place_workspaces(gone, true) end, { timeout = 600, type = "oneshot" })
end)


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "ghostty"
local browser     = io.open("/usr/bin/brave-browser") and "brave-browser --password-store=kwallet6" or "firefox"   -- Brave (KWallet like KDE) if installed
local fileManager = "dolphin"
local ipc         = "noctalia msg "


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_THEME", "breeze_cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Qt apps (Dolphin, etc.) keep the same Breeze look they have in KDE
hl.env("QT_QPA_PLATFORMTHEME", "kde")

-- Prefer native Wayland, fall back to X11 (Omarchy's set; Hyprland session only)
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("OZONE_PLATFORM", "wayland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    -- Start graphical-session.target (KDE does this itself; we have no uwsm). Without it the
    -- portal refuses to start: no screen sharing or file pickers, and kded6 hangs, which
    -- empties the tray. ~/.config/systemd/user/hyprland-session.target
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd("/usr/libexec/pam_kwallet_init")   -- unlock KWallet with the login password, like KDE does
    hl.exec_cmd("noctalia")
    hl.exec_cmd("hyprsunset --identity")   -- software dimming (helium-dim), starts at 100% with no tint
    -- keep-awake state file must exist before the bar starts: Quickshell can't watch a missing file
    hl.exec_cmd([[sh -c 'mkdir -p "$XDG_RUNTIME_DIR/helium"; [ -e "$XDG_RUNTIME_DIR/helium/awake" ] || echo 0 > "$XDG_RUNTIME_DIR/helium/awake"; exec qs -c helium']])   -- Quickshell top bar (Noctalia keeps notifications, lock, launcher)
    -- hl.exec_cmd("helium-orb start")        -- audio orb (optional): helium-orb start
end)

-- Stop it on logout so the next session (Hyprland or KDE) starts clean
hl.on("hyprland.shutdown", function()
    os.execute("systemctl --user stop hyprland-session.target")
end)


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Shared with the gaps/zen toggles below
local look = { gaps_in = 5, gaps_out = 12, border_size = 2, rounding = 12 }

hl.config({
    general = {
        gaps_in     = look.gaps_in,
        gaps_out    = look.gaps_out,
        border_size = look.border_size,

        -- Fallback colors; Noctalia's theme overrides these (see bottom of file)
        col = {
            active_border   = { colors = { "rgba(7aa2f7ee)", "rgba(bb9af7ee)" }, angle = 45 },
            inactive_border = "rgba(414868aa)",
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = look.rounding,
        rounding_power = 2,
        -- Opacity is per window: see the default-opacity tag in WINDOWS AND WORKSPACES

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 2,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
        force_split    = 2,
    },

    master = {
        new_status = "master",
    },

    -- Tabbed groups (Super+G): sizes and fonts only, colors come from Noctalia
    group = {
        groupbar = {
            font_size            = 12,
            font_family          = "JetBrains Mono",
            font_weight_active   = "ultraheavy",
            font_weight_inactive = "normal",
            indicator_height     = 1,
            indicator_gap        = 5,
            height               = 22,
            gaps_in              = 5,
            gaps_out             = 0,
        },
    },

    scrolling = {
        column_width             = 0.5,
        fullscreen_on_one_column = true,
    },

    misc = {
        force_default_wallpaper  = 0,    -- Noctalia draws the wallpaper
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        focus_on_activate        = true,
        allow_session_lock_restore = true,   -- if Noctalia dies while locked, restarting it relocks
        mouse_move_enables_dpms  = true,   -- a screen put to sleep (dpms off) wakes on input
        key_press_enables_dpms   = true,
    },

    cursor = {
        hide_on_key_press = true,
    },

    binds = {
        hide_special_on_workspace_change = true,
    },

    -- X11 apps render at native pixels instead of being upscaled (sharp, but
    -- smaller on the 1.33-scaled laptop screen). None of your apps use X11 today.
    xwayland = {
        force_zero_scaling = true,
    },
})

-- Animations (Hyprland defaults)
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},       {1, 1}    } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0},    {0.1, 1}  } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "slide" })


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,

        repeat_rate        = 40,     -- held key repeats 40x/s
        repeat_delay       = 250,    -- after 250 ms
        numlock_by_default = true,

        touchpad = {
            natural_scroll       = true,   -- same as your KDE touchpad setting
            clickfinger_behavior = true,   -- 2-finger click = right click, 3 = middle
            scroll_factor        = 0.4,    -- slower two-finger scroll (Omarchy value; raise if too slow)
        },
    },
})

-- 3-finger swipe left/right switches workspace
hl.gesture({ fingers = 3, direction = "left",  action = function() ws_step(1) end })    -- within the current mode
hl.gesture({ fingers = 3, direction = "right", action = function() ws_step(-1) end })


---------------------
---- KEYBINDINGS ----
---------------------
-- Layout follows Omarchy 4; Omarchy menus are replaced by Noctalia panels.
-- Every bind has a description: Super+K shows them (helium/keys plugin).
-- `section = "Name"` lines below become the cheatsheet's categories.

local mainMod = "SUPER"
local function key(k) return mainMod .. " + " .. k end
local function noctalia(cmd) return hl.dsp.exec_cmd(ipc .. cmd) end
local function d(text, opts)
    opts = opts or {}
    opts.description = text
    return opts
end

-- Cheatsheet: record every described bind under the current `section`, and write
-- them to ~/.cache/hypr-keybinds.json at the end of this file for the Super+K panel
-- (Noctalia plugin helium/keys). Per-number workspace binds are summarized instead.
local keymap, section = {}, "Other"
local raw_bind = hl.bind
hl.bind = function(keys, action, opts)
    local desc = opts and opts.description
    if desc and not keys:find("switch:", 1, true) and not (keys:find("code:1%d") and desc:find(" %d+$")) then
        table.insert(keymap, { section = section, keys = keys, desc = desc })
    end
    return raw_bind(keys, action, opts)
end
local function keymap_note(keys, desc)
    table.insert(keymap, { section = section, keys = keys, desc = desc })
end

local function notify(title, body)
    hl.exec_cmd(ipc .. "notification-show '" .. title .. "' '" .. body .. "'")
end

-- Focus the app's window if one is open (exact class), otherwise start it
local function launch_or_focus(class, cmd)
    return function()
        local w = hl.get_windows({ class = class })[1]
        if w then
            hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
        else
            hl.exec_cmd(cmd)
        end
    end
end

-- Same, but only looks on the current workspace: elsewhere it opens a new one here
local function focus_here_or_launch(class, cmd)
    return function()
        local ws = hl.get_active_workspace()
        for _, w in ipairs(hl.get_windows({ class = class })) do
            if ws and w.workspace and w.workspace.id == ws.id then
                return hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
            end
        end
        hl.exec_cmd(cmd)
    end
end

-- Press and release a key chord in the focused window. Split down/up works
-- around send_shortcut leaving keys stuck (hyprwm/Hyprland discussion 14099).
local function send_keys(mods, k)
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = k, state = "down" }))
    hl.timer(function()
        hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = k, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
end

local function active_class()
    local w = hl.get_active_window()
    return w and w.class or ""
end

-- Ghostty with a command needs its own process: the single instance ignores -e
local function term(cmd, class)
    return terminal .. " --gtk-single-instance=false" .. (class and (" --class=" .. class) or "") .. " -e " .. cmd
end

section = "Apps"
-- In Ghostty, Ctrl+N opens a window in the same folder; anywhere else start a fresh one
hl.bind(key("RETURN"), function()
    if active_class() == "com.mitchellh.ghostty" then send_keys("CTRL", "N") else hl.exec_cmd(terminal) end
end, d("Terminal (same folder when in one)"))
hl.bind(key("CTRL + RETURN"),  hl.dsp.exec_cmd(term("herdr")),                  d("Terminal: herdr"))
hl.bind(key("CTRL + T"),       hl.dsp.exec_cmd(term("btop", "TUI.float")),      d("System monitor (btop)"))
hl.bind(key("SHIFT + D"),      hl.dsp.exec_cmd(term("lazydocker", "TUI.float")), d("Docker (lazydocker)"))
hl.bind(key("SHIFT + RETURN"), hl.dsp.exec_cmd(browser),     d("Browser (new window)"))
hl.bind(key("SHIFT + B"),      launch_or_focus("brave-browser", browser),        d("Browser (focus or open)"))
hl.bind(key("SHIFT + F"),       focus_here_or_launch("org.kde.dolphin", fileManager), d("File manager (this workspace, or open one here)"))
hl.bind(key("ALT + SHIFT + F"), launch_or_focus("org.kde.dolphin", fileManager),      d("File manager (jump to an open one anywhere)"))
-- Web apps (helium-webapp-install): focus the open window, else open it. Class = brave-<site>__<path>-Default
hl.bind(key("SHIFT + A"),       launch_or_focus("brave-claude.ai__-Default", "helium-webapp https://claude.ai"), d("Claude (web app)"))

section = "Noctalia"
hl.bind(key("SPACE"),                noctalia("panel-toggle launcher"),        d("App launcher"))
hl.bind(key("K"),                    noctalia("panel-toggle helium/keys:panel"), d("Show keybindings"))
hl.bind(key("ALT + SPACE"),          noctalia("panel-toggle control-center"),  d("Control center"))
hl.bind(key("CTRL + SPACE"),         noctalia("panel-toggle helium/walls:panel"), d("Wallpaper carousel (per mode)"))
hl.bind(key("CTRL + SHIFT + T"),     noctalia("panel-toggle helium/themes:panel"), d("Theme picker"))
hl.bind(key("SHIFT + T"),            hl.dsp.exec_cmd("helium-qs omalist toggle tasks"), d("Omalist: tasks & notes (this mode)"))
hl.bind(key("SHIFT + CTRL + SPACE"), noctalia("settings-toggle"),              d("Noctalia settings"))
hl.bind(key("SHIFT + SPACE"),        noctalia("bar-toggle"),                   d("Hide/show bar"))
hl.bind(key("ESCAPE"),               noctalia("panel-toggle session"),         d("Power menu"))
hl.bind(key("CTRL + V"),             noctalia("panel-toggle clipboard"),       d("Clipboard history"))
hl.bind(key("CTRL + E"),             noctalia("panel-toggle launcher /emo"),   d("Emoji picker"))
hl.bind("ALT + TAB",                 noctalia("window-switcher hold"),         d("Window switcher"))

section = "Notifications"
hl.bind(key("COMMA"),        noctalia("notification-clear-active"),  d("Dismiss notifications"))
hl.bind(key("ALT + COMMA"),  noctalia("notification-invoke-latest"), d("Open latest notification"))
hl.bind(key("CTRL + COMMA"), noctalia("notification-dnd-toggle"),    d("Do Not Disturb on/off"))

section = "System"
hl.bind(key("CTRL + L"), hl.dsp.exec_cmd("helium-lock"),         d("Lock screen"))
-- Works while locked: brings the lock screen back if it ever crashed (the session stays locked)
hl.bind(key("CTRL + ALT + L"), hl.dsp.exec_cmd("helium-lock"),   d("Restart the lock screen", { locked = true }))
hl.bind(key("CTRL + S"), hl.dsp.exec_cmd("helium-screensaver"),   d("Screensaver now"))
hl.bind(key("CTRL + I"), hl.dsp.exec_cmd("helium-awake"),       d("Keep screen awake on/off (coffee cup in the bar)"))
hl.bind(key("CTRL + N"), noctalia("nightlight-force-toggle"), d("Night light on/off"))
hl.bind(key("CTRL + ALT + ESCAPE"), hl.dsp.exit(),            d("EMERGENCY: quit Hyprland"))
hl.bind("PRINT",         hl.dsp.exec_cmd("helium-shot"),        d("Screenshot region + edit (Enter = copy)"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("helium-shot screen"), d("Screenshot screen to clipboard"))
hl.bind("CTRL + PRINT",  noctalia("screenshot-annotate"),   d("Screenshot + draw"))

section = "Windows"
hl.bind(key("W"),       hl.dsp.window.close(),                            d("Close window"))
hl.bind(key("Q"),       hl.dsp.window.close(),                            d("Close window"))
hl.bind(key("J"),       hl.dsp.layout("togglesplit"),                     d("Switch split direction"))
hl.bind(key("P"),       hl.dsp.window.pseudo(),                           d("Pseudo-tile"))
hl.bind(key("T"),       hl.dsp.window.float({ action = "toggle" }),       d("Float/tile window"))
hl.bind(key("F"),       hl.dsp.window.fullscreen({ mode = "fullscreen" }), d("Fullscreen"))
hl.bind(key("ALT + F"), hl.dsp.window.fullscreen({ mode = "maximized" }),  d("Maximize"))
-- Minimize = park on special:minimized, remembering the workspace (in memory, lost on reload).
-- Restore = move it back there and focus it (showing the special workspace alone never did).
local MIN = "special:minimized"
local min_from = {}
local function minimized()
    local list = {}
    for _, w in ipairs(hl.get_windows()) do
        if w.workspace and w.workspace.name == MIN then list[#list + 1] = w end
    end
    return list
end
local function restore(w)
    local ws = min_from[w.address] or (hl.get_active_workspace() or {}).id
    min_from[w.address] = nil
    local win = "address:" .. w.address
    hl.dispatch(hl.dsp.window.move({ window = win, workspace = tostring(ws), follow = false }))
    local sp = hl.get_active_special_workspace()
    if sp and sp.name == MIN then hl.dispatch(hl.dsp.workspace.toggle_special("minimized")) end
    hl.dispatch(hl.dsp.focus({ window = win }))
end
local function minimize_toggle()
    local w = hl.get_active_window()
    if not w then return end
    if w.workspace and w.workspace.name == MIN then return restore(w) end
    min_from[w.address] = w.workspace and w.workspace.id
    hl.dispatch(hl.dsp.window.move({ window = "address:" .. w.address, workspace = MIN, follow = false }))
end
local function restore_key()
    local list = minimized()
    local w = hl.get_active_window()
    if w and w.workspace and w.workspace.name == MIN then return restore(w) end
    if #list == 1 then return restore(list[1]) end
    if #list > 1 then hl.dispatch(hl.dsp.workspace.toggle_special("minimized")) end
end
hl.bind(key("M"),         minimize_toggle, d("Minimize window (on a minimized one: restore it)"))
hl.bind(key("SHIFT + M"), restore_key,     d("Restore minimized window (several: show them, pick one, press again)"))

hl.bind(key("L"), function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local cycle = { dwindle = "master", master = "scrolling", scrolling = "monocle", monocle = "dwindle" }
    local layout = cycle[ws.tiled_layout] or "dwindle"
    hl.workspace_rule({ workspace = tostring(ws.id), layout = layout })
    hl.exec_cmd("helium-qs bar toggle layout-refresh")   -- no Hyprland event for this: tell the bar
    notify("Layout", layout)
end, d("Layout: dwindle > master > scrolling > monocle"))

-- Pop out: float 1300x900, center, pin on top. Again = back to tiled.
hl.bind(key("O"), function()
    local w = hl.get_active_window()
    if not w then return end
    local win = "address:" .. w.address
    if w.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = win }))
        hl.dispatch(hl.dsp.window.float({ window = win, action = "toggle" }))
        hl.dispatch(hl.dsp.window.tag({ window = win, tag = "-pop" }))
    else
        if not w.floating then hl.dispatch(hl.dsp.window.float({ window = win, action = "toggle" })) end
        hl.dispatch(hl.dsp.window.resize({ window = win, x = 1300, y = 900 }))
        hl.dispatch(hl.dsp.window.center({ window = win }))
        hl.dispatch(hl.dsp.window.pin({ window = win }))
        hl.dispatch(hl.dsp.window.alter_zorder({ window = win, mode = "top" }))
        hl.dispatch(hl.dsp.window.tag({ window = win, tag = "+pop" }))
    end
end, d("Pop window out (float, pin, center)"))

-- App thinks it is fullscreen (hides its UI) but stays in its tile
hl.bind(key("CTRL + F"), function()
    local w = hl.get_active_window()
    if not w then return end
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = w.fullscreen_client == 2 and 0 or 2 }))
end, d("Tiled fullscreen"))

hl.bind(key("BACKSPACE"), hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }), d("Window opaque on/off"))

-- Look toggles. Runtime only: a config reload (e.g. saving this file) resets them.
local gaps_on, zen_on, square_on = true, false, false
local function set_gaps(on)
    gaps_on = on
    hl.config({
        general    = { gaps_in = on and look.gaps_in or 0, gaps_out = on and look.gaps_out or 0, border_size = on and look.border_size or 0 },
        decoration = { rounding = on and look.rounding or 0 },
    })
end
-- `helium` is global so other tools can call these: hyprctl eval 'helium.zen()' (used by the Super+Alt+Space menu)
helium = {}
helium.gaps = function() set_gaps(not gaps_on) end
hl.bind(key("SHIFT + BACKSPACE"), helium.gaps, d("Gaps and borders on/off"))
helium.zen = function()
    zen_on = not zen_on
    set_gaps(not zen_on)
    hl.exec_cmd(ipc .. (zen_on and "bar-hide" or "bar-show"))
end
hl.bind(key("CTRL + ALT + F"), helium.zen, d("Zen: no gaps, borders or bar"))
helium.square = function()
    square_on = not square_on
    hl.config({ layout = { single_window_aspect_ratio = square_on and { 1, 1 } or { 0, 0 } } })
    notify("Single window", square_on and "square" or "full width")
end
hl.bind(key("CTRL + BACKSPACE"), helium.square, d("Single window square on/off"))

-- Remember a window's width per app and workspace (scrolling layout)
-- ponytail: kept in memory, lost on config reload; write to ~/.local/state if that bites
local saved_width = {}
local function width_key(w) return w.class .. "@" .. tostring(w.workspace and w.workspace.id) end
hl.bind(key("ALT + HOME"), function()
    local w = hl.get_active_window()
    if not w then return end
    saved_width[width_key(w)] = w.size.x
    notify("Width saved", w.class .. ": " .. w.size.x .. "px (Super+Home restores)")
end, d("Save window width"))
hl.bind(key("HOME"), function()
    local w = hl.get_active_window()
    local width = w and saved_width[width_key(w)]
    if not width then return notify("No saved width", "Save one with Super+Alt+Home") end
    hl.dispatch(hl.dsp.window.resize({ x = width - w.size.x, y = 0, relative = true }))
end, d("Restore window width"))

for _, a in ipairs({ { "LEFT", "l", "left" }, { "RIGHT", "r", "right" }, { "UP", "u", "up" }, { "DOWN", "d", "down" } }) do
    hl.bind(key(a[1]),               hl.dsp.focus({ direction = a[2] }),       d("Focus " .. a[3]))
    hl.bind(key("SHIFT + " .. a[1]), hl.dsp.window.swap({ direction = a[2] }), d("Swap window " .. a[3]))
end

-- Resize with - and = (a little with ALT, a lot with CTRL)
for _, s in ipairs({ { "", 100, "" }, { "ALT + ", 25, " (little)" }, { "CTRL + ", 300, " (lot)" } }) do
    hl.bind(key(s[1] .. "code:20"),         hl.dsp.window.resize({ x = -s[2], y = 0, relative = true }), d("Narrower" .. s[3]))
    hl.bind(key(s[1] .. "code:21"),         hl.dsp.window.resize({ x =  s[2], y = 0, relative = true }), d("Wider" .. s[3]))
    hl.bind(key(s[1] .. "SHIFT + code:20"), hl.dsp.window.resize({ x = 0, y = -s[2], relative = true }), d("Shorter" .. s[3]))
    hl.bind(key(s[1] .. "SHIFT + code:21"), hl.dsp.window.resize({ x = 0, y =  s[2], relative = true }), d("Taller" .. s[3]))
end

hl.bind(key("mouse:272"), hl.dsp.window.drag(),   d("Move window (drag)",   { mouse = true }))
hl.bind(key("mouse:273"), hl.dsp.window.resize(), d("Resize window (drag)", { mouse = true }))

section = "Workspaces"
-- Number row by keycode, works on any keyboard layout
for i = 1, 10 do
    local k = "code:" .. tostring(i + 9)
    hl.bind(key(k),                     function() hl.dispatch(hl.dsp.focus({ workspace = slot_ws(i) })) end,                      d("Workspace " .. i))
    hl.bind(key("SHIFT + " .. k),       function() hl.dispatch(hl.dsp.window.move({ workspace = slot_ws(i) })) end,                d("Move window to workspace " .. i))
    hl.bind(key("SHIFT + ALT + " .. k), function() hl.dispatch(hl.dsp.window.move({ workspace = slot_ws(i), follow = false })) end, d("Send window to workspace " .. i))
end
keymap_note(key("1…0"),               "Go to workspace 1-10 of the current mode (1-5 external monitor, 6-10 laptop)")
keymap_note(key("SHIFT + 1…0"),       "Move window to workspace (and follow)")
keymap_note(key("SHIFT + ALT + 1…0"), "Send window to workspace (stay here)")
hl.bind(key("TAB"),         function() ws_step(1) end,  d("Next workspace"))
hl.bind(key("SHIFT + TAB"), function() ws_step(-1) end, d("Previous workspace"))
hl.bind(key("CTRL + TAB"),  function()
    local ws = hl.get_last_workspace()
    if ws and ws.id > mode.base and ws.id <= mode.base + 10 then hl.dispatch(hl.dsp.focus({ workspace = tostring(ws.id) })) end
end, d("Last used workspace (this mode)"))
hl.bind(key("mouse_down"),  function() ws_step(1) end,  d("Next workspace"))
hl.bind(key("mouse_up"),    function() ws_step(-1) end, d("Previous workspace"))
for _, a in ipairs({ { "LEFT", "l", "left" }, { "RIGHT", "r", "right" }, { "UP", "u", "up" }, { "DOWN", "d", "down" } }) do
    hl.bind(key("SHIFT + ALT + " .. a[1]), hl.dsp.workspace.move({ monitor = a[2] }), d("Move workspace to " .. a[3] .. " monitor"))
end
hl.bind(key("S"),       hl.dsp.workspace.toggle_special("scratchpad"),                               d("Show/hide scratchpad"))
hl.bind(key("ALT + S"), hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }),   d("Send window to scratchpad"))

section = "Modes"
for _, m in ipairs(MODES) do
    hl.bind(key(m.key), function() set_mode(m.name) end, d(m.label .. " mode"))
end
helium.minimize, helium.restore = minimize_toggle, restore_key   -- Super+M / Super+Shift+M
helium.mode = set_mode        -- hyprctl eval 'helium.mode("devops")' (the bar's mode chip uses it)
helium.ws_step = ws_step      -- hyprctl eval 'helium.ws_step(1)'

section = "Groups"
hl.bind(key("G"),                 hl.dsp.group.toggle(),                        d("Make/break group"))
hl.bind(key("ALT + G"),           hl.dsp.window.move({ out_of_group = true }),  d("Take window out of group"))
hl.bind(key("ALT + TAB"),         hl.dsp.group.next(),                          d("Next tab in group"))
hl.bind(key("ALT + SHIFT + TAB"), hl.dsp.group.prev(),                          d("Previous tab in group"))

section = "Media"
local function dh(text) return d(text, { locked = true, repeating = true }) end
local function dl(text) return d(text, { locked = true }) end
hl.bind("XF86AudioRaiseVolume",  noctalia("volume-up"),       dh("Volume up"))
hl.bind("XF86AudioLowerVolume",  noctalia("volume-down"),     dh("Volume down"))
hl.bind("XF86AudioMute",         noctalia("volume-mute"),     dl("Mute"))
hl.bind("XF86AudioMicMute",      noctalia("mic-mute"),        dl("Mute microphone"))
hl.bind("XF86MonBrightnessUp",   noctalia("brightness-up eDP-1"),   dh("Brightness up"))
hl.bind("XF86MonBrightnessDown", noctalia("brightness-down eDP-1"), dh("Brightness down"))
hl.bind("SHIFT + XF86MonBrightnessUp",   noctalia("brightness-set eDP-1 100"),       dl("Brightness max"))
hl.bind("SHIFT + XF86MonBrightnessDown", noctalia("brightness-set eDP-1 1"),         dl("Brightness min"))
hl.bind("ALT + XF86MonBrightnessUp",     noctalia("brightness-up eDP-1 1"),    dh("Brightness up 1%"))
hl.bind("ALT + XF86MonBrightnessDown",   noctalia("brightness-down eDP-1 1"),  dh("Brightness down 1%"))
-- Ctrl or Ctrl+Alt: software dimming of every screen (helium-dim, hyprsunset gamma)
hl.bind("CTRL + XF86MonBrightnessUp",    hl.dsp.exec_cmd("helium-dim up"),    dh("Software dimming: brighter (all screens)"))
hl.bind("CTRL + XF86MonBrightnessDown",  hl.dsp.exec_cmd("helium-dim down"),  dh("Software dimming: darker (all screens)"))
hl.bind("CTRL + ALT + XF86MonBrightnessUp",   hl.dsp.exec_cmd("helium-dim up"),   dh("Software dimming: brighter (all screens)"))
hl.bind("CTRL + ALT + XF86MonBrightnessDown", hl.dsp.exec_cmd("helium-dim down"), dh("Software dimming: darker (all screens)"))
hl.bind("ALT + XF86AudioRaiseVolume",    noctalia("volume-up 1"),              dh("Volume up 1%"))
hl.bind("ALT + XF86AudioLowerVolume",    noctalia("volume-down 1"),            dh("Volume down 1%"))
hl.bind("XF86KbdBrightnessUp",   noctalia("keyboard-backlight-up"),     dh("Keyboard light up"))
hl.bind("XF86KbdBrightnessDown", noctalia("keyboard-backlight-down"),   dh("Keyboard light down"))
hl.bind("XF86KbdLightOnOff",     noctalia("keyboard-backlight-toggle"), dl("Keyboard light on/off"))
hl.bind("SHIFT + XF86AudioMute", hl.dsp.exec_cmd("helium-audio-next"),    dl("Next audio output"))
hl.bind("XF86AudioNext",  noctalia("media next"),     dl("Next track"))
hl.bind("XF86AudioPrev",  noctalia("media previous"), dl("Previous track"))
hl.bind("XF86AudioPlay",  noctalia("media toggle"),   dl("Play/pause"))
hl.bind("XF86AudioPause", noctalia("media toggle"),   dl("Play/pause"))

section = "Window switcher"
-- Hold Super + turn the knob: every window of the mode on an arc (Quickshell bar/WindowSwitcher.qml);
-- letting go of Super focuses the picked one. Plain knob = volume as before.
-- Super's release is polled: a release bind on Super never fires after the knob was turned.
local sw_polling = false
local function sw_poll()
    if hl.is_key_down("Super_L") or hl.is_key_down("Super_R") then
        return hl.timer(sw_poll, { timeout = 40, type = "oneshot" })
    end
    sw_polling = false
    hl.dispatch(hl.dsp.global("helium:switchCommit"))
end
local function sw_step(name)
    return function()
        hl.dispatch(hl.dsp.global(name))
        if not sw_polling then
            sw_polling = true
            hl.timer(sw_poll, { timeout = 40, type = "oneshot" })
        end
    end
end
hl.bind(key("XF86AudioRaiseVolume"), sw_step("helium:switchNext"), d("Window switcher: next (hold Super, turn knob)"))
hl.bind(key("XF86AudioLowerVolume"), sw_step("helium:switchPrev"), d("Window switcher: previous"))
hl.bind(key("CTRL + XF86AudioRaiseVolume"), sw_step("helium:wsNext"), d("Workspace switcher: next (hold Super+Ctrl, turn knob)"))
hl.bind(key("CTRL + XF86AudioLowerVolume"), sw_step("helium:wsPrev"), d("Workspace switcher: previous"))

section = "Laptop lid"
-- Docked (another monitor connected): lid closed = laptop screen off, keep working.
-- Not docked: lid closed = lock.
-- Lid changes during sleep never reach Hyprland as events, so a 2 s check of the
-- lid state re-applies the same rule whenever it changed.
local laptop = "eDP-1"
local function external_connected(ignore)
    for _, m in ipairs(hl.get_monitors()) do
        if m.name ~= laptop and m.name ~= ignore and m.name ~= PHONE then return true end
    end
    return false
end

local function lid_closed()
    local f = io.open("/proc/acpi/button/lid/LID/state")
    if not f then return false end
    local s = f:read("*a")
    f:close()
    return s:find("closed") ~= nil
end

-- lid closed + another monitor = laptop screen off, anything else = on
local function sync_laptop()
    if lid_closed() and external_connected() then
        hl.monitor({ output = laptop, disabled = true })
    else
        hl.monitor(laptop_rule)
    end
end

hl.bind("switch:on:Lid Switch", function()
    if external_connected() then
        hl.monitor({ output = laptop, disabled = true })
    else
        hl.exec_cmd("helium-lock")
    end
end, dl("Lid closed"))
hl.bind("switch:off:Lid Switch", function()
    hl.monitor(laptop_rule)
end, dl("Lid opened"))

-- Only reacts to a change, so Super+Ctrl+Delete (screen off on purpose) is left alone.
-- Skipped without monitors: `Hyprland --verify-config` crashes on a repeating timer.
local lid_was = lid_closed()
if #hl.get_monitors() > 0 then
    hl.timer(function()
        local now = lid_closed()
        if now == lid_was then return end
        lid_was = now
        sync_laptop()
    end, { timeout = 2000, type = "repeat" })
end

-- Monitor plugged in with the lid closed: laptop screen off
hl.on("monitor.added", function(monitor)
    if monitor and monitor.name == laptop then return end
    hl.timer(sync_laptop, { timeout = 500, type = "oneshot" })
end)

-- Monitor unplugged: always keep a screen on. If the lid is closed too
-- (undocked to carry away), lock. Waits 0.5 s: during the event the removed
-- monitor can still be in the list.
hl.on("monitor.removed", function(monitor)
    local gone = monitor and monitor.name
    hl.timer(function()
        if external_connected(gone) then return end
        hl.monitor(laptop_rule)
        if lid_closed() then hl.exec_cmd("helium-lock") end
    end, { timeout = 500, type = "oneshot" })
end)

-- Quickshell audio orb (~/.config/quickshell/helium): holding Ctrl makes it clickable
-- (drag / right-click menu). Non-consuming, so Ctrl still reaches every app.
local orb_flag = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/helium-orb-edit"
local function orb_edit(v)
    return function()
        local f = io.open(orb_flag, "w")
        if f then f:write(v); f:close() end
    end
end
for _, k in ipairs({ "Control_L", "Control_R" }) do
    hl.bind(k, orb_edit("1"), { non_consuming = true, ignore_mods = true })
    hl.bind(k, orb_edit("0"), { non_consuming = true, ignore_mods = true, release = true })
end

section = "Displays"
local function laptop_on()
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == laptop then return true end
    end
    return false
end
helium.laptop = function()
    if not laptop_on() then return hl.monitor(laptop_rule) end
    if not external_connected() then return notify("Laptop screen", "It's the only screen, keeping it on") end
    hl.monitor({ output = laptop, disabled = true })
end
hl.bind(key("CTRL + DELETE"), helium.laptop, d("Laptop screen off/on"))
helium.mirror = function()
    for _, m in ipairs(hl.get_monitors()) do
        if m.name ~= laptop and m.name ~= PHONE then
            if m.is_mirror then
                hl.monitor({ output = m.name, mode = "preferred", position = "auto", scale = 1 })
                return notify("Displays", "Extended")
            end
            hl.monitor({ output = m.name, mode = "preferred", position = "auto", scale = 1, mirror = laptop })
            return notify("Displays", "Mirroring laptop to " .. m.name)
        end
    end
    notify("Displays", "No external monitor to mirror to")
end
hl.bind(key("CTRL + ALT + DELETE"), helium.mirror, d("Mirror laptop to monitor on/off"))

-- Step the focused monitor's scale. Runtime only: a config reload restores the rules above.
-- Hyprland only accepts scales that give whole logical pixels (1/120 steps), so snap up to one.
local scales = { 1, 1.25, 1.333333, 1.6, 2 }
local function clean_scale(s, w, h)
    local k = math.ceil(s * 120 - 0.01)
    while (w * 120) % k ~= 0 or (h * 120) % k ~= 0 do k = k + 1 end
    return k / 120
end
local function step_scale(dir)
    return function()
        local m = hl.get_active_monitor()
        if not m then return end
        local i = 1
        for n, s in ipairs(scales) do if s <= m.scale + 0.01 then i = n end end
        i = math.max(1, math.min(#scales, i + dir))
        local s = clean_scale(scales[i], m.width, m.height)
        hl.monitor({ output = m.name, mode = m.width .. "x" .. m.height .. "@" .. m.refresh_rate,
                     position = m.x .. "x" .. m.y, scale = s })
        notify("Scale", m.name .. ": " .. s)
    end
end
hl.bind(key("CTRL + ALT + code:21"), step_scale(1),  d("Monitor scale up"))
hl.bind(key("CTRL + ALT + code:20"), step_scale(-1), d("Monitor scale down"))

section = "Input and tools"
local touchpad = "syna8020:00-06cb:ce5c-touchpad"   -- from `hyprctl devices`
local touchpad_on = true
local function toggle_touchpad()
    touchpad_on = not touchpad_on
    hl.device({ name = touchpad, enabled = touchpad_on })
    notify("Touchpad", touchpad_on and "on" or "off")
end
helium.touchpad = toggle_touchpad
hl.bind("XF86TouchpadToggle", toggle_touchpad, dl("Touchpad on/off"))
hl.bind(key("CTRL + ALT + P"), toggle_touchpad, d("Touchpad on/off"))

-- Universal clipboard: Super+C/V/X/A work in every app (terminals get Ctrl+Shift)
local function clip(k, term_mods)
    return function()
        local in_term = term_mods and active_class() == "com.mitchellh.ghostty"
        send_keys(in_term and term_mods or "CTRL", k)
    end
end
hl.bind(key("C"), clip("C", "CTRL SHIFT"), d("Copy"))
hl.bind(key("V"), clip("V", "CTRL SHIFT"), d("Paste"))
hl.bind(key("X"), clip("X"),               d("Cut"))
hl.bind(key("A"), clip("A"),               d("Select all"))

hl.bind(key("PRINT"), hl.dsp.exec_cmd("pkill hyprpicker || hyprpicker -a"), d("Color picker (copies hex)"))
hl.bind(key("CTRL + R"),   hl.dsp.exec_cmd("helium-remind"),        d("Set a reminder"))
hl.bind("CTRL + ALT + DELETE", hl.dsp.exec_cmd("helium-session close"), d("Close all windows"))

hl.bind(key("CTRL + ALT + T"), hl.dsp.exec_cmd([[sh -c 'noctalia msg notification-show "$(date +%H:%M)" "$(date "+%A %d %B %Y")"']]), d("Show time"))
hl.bind(key("CTRL + ALT + B"), hl.dsp.exec_cmd([[sh -c 'b=$(upower -e | grep -m1 BAT); noctalia msg notification-show "Battery" "$(upower -i $b | grep -E "percentage|state|time to" | tr -s " " | paste -sd ",")"']]), d("Show battery"))


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = { 1080, 780 },   -- fits the laptop alone (1440x900 at 1.33)
})

-- Satty opens at the screenshot's pixel size (bigger than the laptop screen): 90%, centred
hl.window_rule({ name = "satty", match = { class = "^com\\.gabm\\.satty$" }, float = true, center = true, size = { "(monitor_w*0.9)", "(monitor_h*0.9)" } })

-- Opacity: every window gets the default-opacity tag; browsers and media drop it.
-- The tag rule at the end applies the fade, so order matters here.
hl.window_rule({ match = { class = ".*" }, tag = "+default-opacity" })

local browsers = "^(brave-browser|chromium|chromium-browser|io\\.github\\.ungoogled_software\\.ungoogled_chromium|firefox)$"
local media    = "^(zoom|us\\.zoom\\.Zoom|vlc|org\\.videolan\\.VLC|mpv|imv|com\\.obsproject\\.Studio|com\\.github\\.IsmaelMartinez\\.teams_for_linux|teams-for-linux)$"
hl.window_rule({ match = { class = browsers }, tag = "+browser" })
hl.window_rule({ match = { class = browsers }, tag = "-default-opacity", opacity = "1 1" })
hl.window_rule({ match = { class = media },    tag = "-default-opacity", opacity = "1 1" })
hl.window_rule({ match = { class = "^brave-.+-Default$" }, tag = "-default-opacity", opacity = "1 1" })  -- web apps

-- Zoom (XWayland) helper windows: toolbars, menus, the annotate / remote-control overlay ("zoom").
-- Tiled, they took the whole slot (monocle) or got stretched and hid the meeting. Float = own size.
hl.window_rule({
    name  = "zoom-helpers",
    match = { class = "^zoom$", title = "^(zoom|menu window|annotate_toolbar|as_toolbar|zoom_linux_float_video_window|AnnoInputLinux|.*[Tt]oolbar.*)$" },
    float = true,
})

-- X11 (XWayland) apps: a window that opens while the same app already has a tiled window on that
-- workspace is a helper (toolbar, overlay, menu) -> float it at its own size instead of tiling it.
-- Apps where you want several tiled windows: add their class to x11_multi_tile.
local x11_multi_tile = {}
hl.on("window.open", function(w)
    if not w or not w.xwayland or w.floating or x11_multi_tile[w.class] or not w.workspace then return end
    for _, o in ipairs(hl.get_windows({ class = w.class })) do
        if o.address ~= w.address and not o.floating and o.workspace and o.workspace.id == w.workspace.id then
            local win = "address:" .. w.address
            hl.dispatch(hl.dsp.window.float({ window = win, action = "toggle" }))
            -- Floating can come out bigger than the screen: then 60% of it, centred. Small ones stay put.
            hl.timer(function()
                local f = hl.get_windows({ address = w.address })[1] or w
                local m = f.monitor
                if not (m and m.scale and m.scale > 0) then return end
                local mw, mh = m.width / m.scale, m.height / m.scale
                if f.size.x > mw * 0.85 or f.size.y > mh * 0.85 then
                    hl.dispatch(hl.dsp.window.resize({ window = win, x = math.floor(mw * 0.6), y = math.floor(mh * 0.6) }))
                    hl.dispatch(hl.dsp.window.center({ window = win }))
                end
            end, { timeout = 100, type = "oneshot" })
            return
        end
    end
end)

-- Picture-in-picture: small, top-right, pinned, never faded
hl.window_rule({ match = { title = "^Picture.?in.?[Pp]icture$" }, tag = "+pip" })
hl.window_rule({
    name  = "picture-in-picture",
    match = { tag = "pip" },
    tag = "-default-opacity", opacity = "1 1",
    float = true, pin = true, size = { 600, 338 }, keep_aspect_ratio = true, border_size = 0,
    move  = { "(monitor_w-window_w-40)", "(monitor_h*0.04)" },
})
-- Google Meet's PiP is titled "Meet - ..." instead: bottom-right
hl.window_rule({
    name  = "meet-pip",
    match = { tag = "browser", title = "^Meet - .+", float = true },
    tag = "-default-opacity", opacity = "1 1",
    pin = true, size = { 600, 338 }, keep_aspect_ratio = true, border_size = 0,
    move  = { "(monitor_w-window_w-40)", "(monitor_h-window_h-40)" },
})
-- Teams incoming-call toast (also rings during a call): small, bottom-right, on every workspace,
-- never steals focus or squeezes the call window
hl.window_rule({
    name  = "teams-call-toast",
    match = { class = "^teams-for-linux$", title = "^IncomingCallToast$" },
    float = true, pin = true, no_initial_focus = true, size = { 350, 240 }, border_size = 0,
    move  = { "(monitor_w-390)", "(monitor_h-280)" },
})

-- Screen sharing: hide the browser's "is sharing your screen" bar, keep password managers out of shares
hl.window_rule({ name = "hide-sharing-bar", match = { title = ".*is sharing (your screen|a window).*" }, workspace = "special silent" })
hl.window_rule({ name = "password-manager", match = { class = "^(org\\.keepassxc\\.KeePassXC|Bitwarden)$" }, no_screen_share = true, tag = "+floating-window" })

-- Dialogs, pickers and small tools float centered
hl.window_rule({ match = { class = "^(org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde|xdg-desktop-portal-gtk|imv|mpv|TUI\\.float)$" }, tag = "+floating-window" })
hl.window_rule({ match = { title = "^(Open.*Files?|Open [Ff]older.*|Save.*Files?|Save.*As|Save|All Files|.*wants to (open|save).*|[Cc]hoose.*)$" }, tag = "+floating-window" })
hl.window_rule({ name = "floating-window", match = { tag = "floating-window" }, float = true, center = true, size = { 875, 600 } })

-- App quirks
hl.window_rule({ name = "telegram-no-focus-steal", match = { class = "^org\\.telegram\\.desktop$" }, focus_on_activate = false })
hl.window_rule({ name = "localsend", match = { class = "^(localsend|localsend_app)$" }, float = true, center = true, size = { 1100, 700 } })
hl.window_rule({ name = "screensaver", match = { class = "^helium\\.screensaver$" }, float = true, fullscreen = true, tag = "-default-opacity", opacity = "1 1" })

hl.window_rule({ name = "popped", match = { tag = "pop" }, rounding = 8 })

-- Apply the fade last, only to windows that kept the tag
hl.window_rule({ name = "default-opacity", match = { tag = "default-opacity" }, opacity = "1 0.95" })

-- Drop-down console: the scratchpad (Super+S) slides down from the top as a
-- centered half-height panel, dimming what's behind it. A second tiled window
-- on the scratchpad gets the full width. Adapted from Omarchy's qconsole.lua.
do
    local SCRATCHPAD = "special:scratchpad"
    local share, box = 0.5, 2     -- height share of the screen; width = height * box when alone

    hl.config({ decoration = { dim_special = 0.6 } })   -- also dims behind special:minimized

    local beside, below
    local function cover(side, bottom)
        if beside == side and below == bottom then return false end
        beside, below = side, bottom
        hl.workspace_rule({
            workspace = SCRATCHPAD,
            gaps_in   = 0,
            gaps_out  = { top = 0, right = side, bottom = bottom, left = side },
            no_border = true,
        })
        return true
    end

    local function alone()
        local tiled = 0
        for _, w in ipairs(hl.get_workspace_windows(SCRATCHPAD)) do
            if not w.floating then tiled = tiled + 1 end
        end
        return tiled <= 1
    end

    local function fit(m)
        if not m or not m.scale or m.scale <= 0 then return false end
        local width, height = m.width, m.height
        if m.transform % 2 == 1 then width, height = height, width end
        local r = m.reserved
        height = height / m.scale - r.top - r.bottom
        width  = width / m.scale - r.left - r.right
        local tall = math.floor(height * share)
        local wide = alone() and math.min(width, tall * box) or width
        return cover(math.floor((width - wide) / 2), math.floor(height - tall))
    end

    local function console_monitor()
        local ws = hl.get_workspace(SCRATCHPAD)
        local m = ws and ws.visible and ws.monitor
        if m and m.scale and m.scale > 0 then return m end
        return hl.get_active_monitor()
    end

    local function refit(m)
        if fit(m or console_monitor()) then hl.exec_scheduled_prop_refresh_immediately() end
    end

    cover(0, 0)
    fit(console_monitor())

    hl.on("monitor.layout_changed", function() refit() end)
    hl.on("monitor.focused", function() refit() end)
    hl.on("workspace.special_active", function(ws, m) if ws and ws.name == SCRATCHPAD then refit(m) end end)
    hl.on("workspace.move_to_monitor", function(ws, m) if ws and ws.name == SCRATCHPAD then refit(m) end end)

    local function recount()
        local ws = hl.get_workspace(SCRATCHPAD)
        if ws and ws.visible then refit() end
    end
    hl.on("window.open", recount)
    hl.on("window.destroy", recount)
    hl.on("window.move_to_workspace", recount)
    hl.on("window.update_rules", recount)

    hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 3, bezier = "easeOutQuint",   style = "slide top" })
    hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "easeInOutCubic", style = "slide bottom" })
end

-- Blur behind Noctalia's bar, panels and notifications
hl.layer_rule({
    name  = "noctalia",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim      = true,
    ignore_alpha = 0.5,
    blur         = true,
    blur_popups  = true,
})


-- Write the cheatsheet file (see the recorder above the keybindings)
do
    local names = {
        SUPER = "Super", CTRL = "Ctrl", SHIFT = "Shift", ALT = "Alt",
        RETURN = "Enter", ESCAPE = "Esc", BACKSPACE = "Backspace", SPACE = "Space", TAB = "Tab",
        PRINT = "Print", COMMA = ",", DELETE = "Delete", HOME = "Home",
        LEFT = "←", RIGHT = "→", UP = "↑", DOWN = "↓",
        ["code:20"] = "-", ["code:21"] = "=",
        ["mouse:272"] = "Left drag", ["mouse:273"] = "Right drag", mouse_down = "Scroll ↓", mouse_up = "Scroll ↑",
        XF86AudioRaiseVolume = "Volume +", XF86AudioLowerVolume = "Volume −", XF86AudioMute = "Mute",
        XF86AudioMicMute = "Mic mute", XF86AudioNext = "Next", XF86AudioPrev = "Previous",
        XF86AudioPlay = "Play", XF86AudioPause = "Pause",
        XF86MonBrightnessUp = "Brightness +", XF86MonBrightnessDown = "Brightness −",
        XF86KbdBrightnessUp = "Kbd light +", XF86KbdBrightnessDown = "Kbd light −", XF86KbdLightOnOff = "Kbd light",
        XF86TouchpadToggle = "Touchpad key",
    }
    local order = { Super = 1, Ctrl = 2, Shift = 3, Alt = 4 }
    local function pretty(keys)
        local parts = {}
        for p in keys:gmatch("[^+]+") do
            p = p:match("^%s*(.-)%s*$")
            table.insert(parts, names[p] or p)
        end
        table.sort(parts, function(a, b) return (order[a] or 9) < (order[b] or 9) end)
        return table.concat(parts, " + ")
    end
    local function str(s)
        return '"' .. s:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
    end

    local rows = {}
    for _, b in ipairs(keymap) do
        table.insert(rows, '{"section":' .. str(b.section) .. ',"keys":' .. str(pretty(b.keys)) .. ',"desc":' .. str(b.desc) .. '}')
    end
    local f = io.open(os.getenv("HOME") .. "/.cache/hypr-keybinds.json", "w")
    if f then
        f:write("[\n" .. table.concat(rows, ",\n") .. "\n]\n")
        f:close()
    end
end


---------------------------
---- NOCTALIA COLORS ----
---------------------------
-- Noctalia writes ~/.config/hypr/noctalia.lua with the theme's border colors.
-- Its installer looks for the text require("noctalia") in this file; the pcall
-- below keeps Hyprland starting even before that file exists.
local ok, noctalia_theme = pcall(require, "noctalia")
if ok then
    noctalia_theme.apply_theme()
    -- Gradient active border from the theme's primary -> secondary, dim inactive border
    local c = noctalia_theme.colors
    local function hex(col) return col:match("%x%x%x%x%x%x") end
    hl.config({ general = { col = {
        active_border   = { colors = { "rgba(" .. hex(c.primary) .. "ee)", "rgba(" .. hex(c.secondary) .. "ee)" }, angle = 45 },
        inactive_border = "rgba(" .. hex(c.on_surface) .. "33)",
    } } })
end
