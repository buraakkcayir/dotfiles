-- Hyprland 0.57+ Lua config
-- CachyOS + UWSM + Noctalia 5.8 + Omarchy look & feel + KDE keybinds/input + Matugen

local mainMod = "SUPER"

local function try(what, fn)
    local ok, err = pcall(fn)
    if not ok then
        hl.notification.create({ text = "Hyprland config: " .. what .. " -> " .. tostring(err), timeout = 8000 })
    end
end
local function bind(keys, dsp, opts)
    try("bind " .. keys, function() hl.bind(keys, dsp(), opts) end)
end

------------------
---- PROGRAMS ----
------------------
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("HYPRCURSOR_SIZE", "24")
local function uapp(cmd) return "uwsm app -- " .. cmd end
local terminal    = uapp("ghostty")
local fileManager = uapp("/home/burak/.local/bin/dolphin-cloud-launcher.sh")
local browser     = uapp("zen-browser")
local music       = uapp("gtk-launch appimage-ytm-rs")
local launcher    = "dms ipc call spotlight toggle"
local lockCmd     = "dms ipc call lock lock"

------------------
---- MONITORS ----
------------------
hl.monitor({ output = "eDP-1", mode = "1920x1080@144", position = "0x0", scale = 1 })
hl.monitor({ output = "",      mode = "preferred",     position = "auto", scale = 1 })

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
    -- DMS (dms.service systemd user unit olarak graphical-session.target ile otomatik başlar)
    -- Efektli duvar kağıdı motoru
    hl.exec_cmd(uapp("awww-daemon"))
    hl.exec_cmd([[bash -c 'sleep 0.6; wp=$(cat ~/.cache/current_wallpaper 2>/dev/null || true); [ -n "$wp" ] && [ -f "$wp" ] && command -v awww >/dev/null && awww img "$wp" --transition-type none; sleep 0.6; /home/burak/.local/bin/wallpaper-hub reboot-apply >/dev/null 2>&1 || true']])
    hl.exec_cmd(uapp("/usr/lib/hyprpolkitagent/hyprpolkitagent"))
    hl.exec_cmd(uapp("wl-clip-persist --clipboard regular"))
    hl.exec_cmd("hyprpm reload")
    hl.exec_cmd("/home/burak/.local/bin/librepods-watch")
    hl.exec_cmd("/home/burak/.local/bin/airpods-game-watch")
    hl.exec_cmd([[bash -c 'sleep 5; pkill -x kdeconnectd; sleep 0.5; exec uwsm app -- /usr/bin/kdeconnectd']])
    -- Idle
end)

------------------------------------------
---- LOOK AND FEEL (Omarchy + Blur) ------
------------------------------------------
local ok_c, mc = pcall(require, "colors")
local active1  = (ok_c and mc.active_border)         or "rgba(82dcccff)"
local active2  = (ok_c and mc.active_border_2)       or "rgba(01ccffff)"
local inactive = (ok_c and mc.inactive_border)       or "rgba(595959aa)"
local bg_col   = (ok_c and mc.background)            or "rgba(111826ff)"

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        col = {
            active_border = { colors = { active1, active2 }, angle = 45 },
            inactive_border = inactive,
        },
        resize_on_border = true,
        extend_border_grab_area = 8,
        hover_icon_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
        snap = { enabled = true },
    },

    decoration = {
        rounding = 0,
        active_opacity = 0.88,
        inactive_opacity = 0.88,
        shadow = { enabled = false },
        blur = { enabled = true, size = 6, passes = 4, noise = 0.008, contrast = 0.96, brightness = 0.85, new_optimizations = true, vibrancy = 0.22, popups = true, popups_ignorealpha = 0.5 },
    },

    animations = { enabled = true },

    group = {
        col = {
            border_active = { colors = { active1, active2 }, angle = 45 },
            border_inactive = inactive,
        },
        groupbar = {
            font_size = 12,
            font_family = "JetBrainsMono Nerd Font",
            indicator_height = 1,
            indicator_gap = 5,
            height = 22,
            gaps_in = 5,
            gaps_out = 0,
            text_color = "rgb(ffffff)",
            text_color_inactive = "rgba(ffffff90)",
            col = { active = "rgba(00000040)", inactive = "rgba(00000020)" },
            gradients = true,
            gradient_rounding = 0,
        },
    },

    misc = {
        font_family = "JetBrainsMono Nerd Font",
        splash_font_family = "JetBrainsMono Nerd Font",
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = bg_col,
        enable_swallow = true,
        swallow_regex = "^(nautilus|nemo|thunar|dolphin|btrfs-assistant.)$",
        focus_on_activate = true,
        on_focus_under_fullscreen = 1,
        allow_session_lock_restore = true,
        vrr = 0,
        key_press_enables_dpms = true,
        mouse_move_enables_dpms = true,
    },

    cursor = {
        hide_on_key_press = true,
    },

    render = { direct_scanout = false },

    dwindle = { preserve_split = true, force_split = 2 },
    master = { new_status = "master" },

    binds = {
        allow_workspace_cycles = true,
        workspace_back_and_forth = false,
        hide_special_on_workspace_change = true,
        movefocus_cycles_fullscreen = true,
        window_direction_monitor_fallback = true,
    },

    layers = { allow_new_top_layers_over_existing_fullscreen = true },
})

try("animations", function()
    hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}   } })
    hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}   } })
    hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}      } })
    hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1.0} } })
    hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}    } })

    hl.animation({ leaf = "global",        enabled = true,  speed = 8,    bezier = "default" })
    hl.animation({ leaf = "border",        enabled = true,  speed = 4.31, bezier = "easeOutQuint" })
    hl.animation({ leaf = "windows",       enabled = true,  speed = 3.03, bezier = "easeOutQuint" })
    hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 3.28, bezier = "easeOutQuint", style = "popin 87%" })
    hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.19, bezier = "linear",       style = "popin 87%" })
    hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.38, bezier = "almostLinear" })
    hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.17, bezier = "almostLinear" })
    hl.animation({ leaf = "fade",          enabled = true,  speed = 2.42, bezier = "quick" })
    hl.animation({ leaf = "fadeSwitch",    enabled = false })
    hl.animation({ leaf = "layers",        enabled = true,  speed = 3.05, bezier = "easeOutQuint" })
    hl.animation({ leaf = "layersIn",      enabled = true,  speed = 3.2,  bezier = "easeOutQuint", style = "fade" })
    hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.2,  bezier = "linear",       style = "fade" })
    hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.43, bezier = "almostLinear" })
    hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.11, bezier = "almostLinear" })
    hl.animation({ leaf = "workspaces",    enabled = false })
end)

---------------
---- INPUT ----
---------------
hl.config({
    input = {
        kb_layout = "tr",
        kb_variant = "tqdead",
        kb_options = "fkeys:basic_13-24",
        repeat_delay = 350,
        repeat_rate = 35,
        numlock_by_default = false,

        follow_mouse = 2,
        float_switch_override_focus = 2,

        accel_profile = "flat",
        sensitivity = 0,

        touchpad = {
            natural_scroll = true,
            scroll_factor = 0.3,
            disable_while_typing = false,
            tap_and_drag = true,
            drag_lock = true,
        },
    },
})

try("device touchpad", function()
    hl.device({ name = "elan050a:01-04f3:3158-touchpad", sensitivity = 0.2, accel_profile = "adaptive" })
end)
try("device hid mouse", function()
    hl.device({ name = "hid-1bcf:08a0-mouse", sensitivity = -0.2 })
end)
try("device by-tech", function()
    hl.device({ name = "by-tech-usb-gaming-keyboard-mouse", scroll_factor = 3 })
end)

try("gestures", function()
    hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
    hl.gesture({ fingers = 3, direction = "down", action = "close" })
    hl.gesture({ fingers = 3, direction = "up", action = "fullscreen" })
    hl.gesture({ fingers = 3, direction = "left", action = "float" })
end)

---------------------
---- KEYBINDINGS ----
---------------------
-- Apps & Noctalia
-- bind(mainMod .. " + RETURN", function() return hl.dsp.exec_cmd(terminal) end)
bind(mainMod .. " + T",      function() return hl.dsp.exec_cmd(terminal) end)
bind(mainMod .. " + E",      function() return hl.dsp.exec_cmd(fileManager) end)
bind(mainMod .. " + W",      function() return hl.dsp.exec_cmd(browser) end)
bind(mainMod .. " + SHIFT + W", function() return hl.dsp.exec_cmd(browser .. " --private-window") end)
bind(mainMod .. " + H",      function() return hl.dsp.exec_cmd("dms ipc call bar toggle id default") end)
bind(mainMod .. " + M",      function() return hl.dsp.exec_cmd(music) end)
-- bind(mainMod .. " + SPACE",  function() return hl.dsp.exec_cmd(launcher) end)
bind(mainMod .. " + Super_L", function() return hl.dsp.exec_cmd(launcher) end, { release = true })
bind(mainMod .. " + V",      function() return hl.dsp.exec_cmd("dms ipc call clipboard toggle") end)
bind(mainMod .. " + period", function() return hl.dsp.exec_cmd([[dms ipc call spotlight toggleQuery ":e "]]) end)
-- bind(mainMod .. " + I",      function() return hl.dsp.exec_cmd("dms ipc call settings toggle") end)
-- bind(mainMod .. " + SHIFT + I", function() return hl.dsp.exec_cmd(uapp("/home/burak/.local/bin/hyprconf")) end)
bind(mainMod .. " + ESCAPE", function() return hl.dsp.exec_cmd("dms ipc call processlist toggle") end)
bind("CTRL + SHIFT + ESCAPE", function() return hl.dsp.exec_cmd(uapp("ghostty -e btop")) end)
bind(mainMod .. " + CTRL + ESCAPE", function() return hl.dsp.exec_cmd("hyprctl kill") end)
bind(mainMod .. " + SHIFT + Q", function() return hl.dsp.exec_cmd("hyprctl kill") end)
bind(mainMod .. " + L",      function() return hl.dsp.exec_cmd(lockCmd) end)
bind(mainMod .. " + B",         function() return hl.dsp.exec_cmd("/home/burak/.local/bin/wallpaper-picker") end)
bind(mainMod .. " + SHIFT + B", function() return hl.dsp.exec_cmd("dms ipc call wallpaperHub random") end)
bind(mainMod .. " + CTRL + B",  function() return hl.dsp.exec_cmd("dms ipc call wallpaperHub prev") end)
-- bind(mainMod .. " + SHIFT + M", function() return hl.dsp.exec_cmd("uwsm stop") end)

-- Screenshots (DMS native: dosya + pano)
bind("Print",                   function() return hl.dsp.exec_cmd("dms screenshot --hud off --annotate --no-notify -d /home/burak/Pictures/Screenshots") end)
-- bind(mainMod .. " + SHIFT + S", function() return hl.dsp.exec_cmd("dms screenshot --no-notify -d /home/burak/Pictures/Screenshots") end)
bind("SHIFT + Print",           function() return hl.dsp.exec_cmd("dms screenshot full --no-notify -d /home/burak/Pictures/Screenshots") end)
bind(mainMod .. " + Print",     function() return hl.dsp.exec_cmd("dms screenshot window --no-notify -d /home/burak/Pictures/Screenshots") end)
bind(mainMod .. " + SHIFT + Print", function() return hl.dsp.exec_cmd("/home/burak/.local/bin/ocr-capture") end)
bind(mainMod .. " + R",             function() return hl.dsp.exec_cmd("dms ipc call quickCapture toggle") end)

-- Windows
local function close_or_power_menu()
    if hl.get_active_window() then
        hl.dispatch(hl.dsp.window.close())
    else
        hl.dispatch(hl.dsp.exec_cmd("dms ipc call fullscreenPowerMenu toggle"))
    end
end

bind(mainMod .. " + Q",         function() return close_or_power_menu end)
bind("CTRL + ALT + DELETE",     function() return hl.dsp.exec_cmd("dms ipc call fullscreenPowerMenu toggle") end)
bind("ALT + F4",                function() return close_or_power_menu end)
-- bind(mainMod .. " + SHIFT + V", function() return hl.dsp.window.float({ action = "toggle" }) end)
bind(mainMod .. " + F",         function() return hl.dsp.window.fullscreen({ action = "toggle" }) end)
bind(mainMod .. " + A",         function() return hl.dsp.window.float({ action = "toggle" }) end)
bind(mainMod .. " + C", function()
    return function()
        local win = hl.get_active_window()
        if not win then return end
        if win.floating then
            hl.dispatch(hl.dsp.window.center())
        else
            hl.dispatch(hl.dsp.window.pseudo())
        end
    end
end)
bind(mainMod .. " + G",         function() return hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }) end)
bind(mainMod .. " + D",         function() return hl.dsp.exec_cmd("dms ipc call annotate toggle") end)
bind(mainMod .. " + P",         function() return hl.dsp.window.pin() end)
bind(mainMod .. " + O",         function() return hl.dsp.exec_cmd("dms ipc call powerprofile cycle") end)
bind(mainMod .. " + X",         function() return hl.dsp.exec_cmd("dms ipc call hypr toggleOverview") end)
bind(mainMod .. " + U",         function() return hl.dsp.exec_cmd("dms ipc call dropShelf toggle") end)
bind(mainMod .. " + K",         function() return hl.dsp.exec_cmd("dms ipc call keybinds toggleWithPath hyprland /home/burak/.config/hypr/dms-cheatsheet") end)
bind(mainMod .. " + N",         function() return hl.dsp.exec_cmd("dms ipc call night toggle") end)
bind(mainMod .. " + code:31",   function() return hl.dsp.exec_cmd("dms ipc call color-picker toggle") end)
local current_layout = "dwindle"
bind(mainMod .. " + S", function()
    return function()
        if current_layout == "master" then
            hl.dispatch(hl.dsp.layout("orientationcycle left top right bottom"))
        else
            hl.dispatch(hl.dsp.layout("togglesplit"))
        end
    end
end)
bind(mainMod .. " + Y", function()
    return function()
        current_layout = (current_layout == "dwindle") and "master" or "dwindle"
        hl.config({ general = { layout = current_layout } })
    end
end)
-- bind(mainMod .. " + K",         function() return hl.dsp.group.toggle() end)
-- bind(mainMod .. " + TAB",       function() return hl.dsp.group.next() end)
bind(mainMod .. " + Z", function()
    return function()
        local win = hl.get_active_window()
        if not win then return end
        local ws = win.workspace
        if ws and ws.special then
            local target = hl.get_active_workspace()
            if target and target.id then
                local remaining = ws.windows or 0
                if remaining <= 1 then
                    hl.dispatch(hl.dsp.window.move({ workspace = target.id, follow = true }))
                    local sp = hl.get_active_special_workspace()
                    if sp then
                        local sp_name = sp.name:gsub("^special:?", "")
                        if sp_name == "" or sp_name == "special" then
                            hl.dispatch(hl.dsp.workspace.toggle_special())
                        else
                            hl.dispatch(hl.dsp.workspace.toggle_special(sp_name))
                        end
                    end
                else
                    hl.dispatch(hl.dsp.window.move({ workspace = target.id, follow = false }))
                end
            end
        else
            hl.dispatch(hl.dsp.window.move({ workspace = "special", follow = false }))
        end
    end
end)
bind(mainMod .. " + BACKSPACE", function() return hl.dsp.workspace.toggle_special() end)

-- Gaps
-- bind(mainMod .. " + G", function()
--     return function() hl.config({ general = { gaps_in = 0, gaps_out = 0 } }) end
-- end)
-- bind(mainMod .. " + SHIFT + G", function()
--     return function() hl.config({ general = { gaps_in = 5, gaps_out = 10 } }) end
-- end)

-- Focus / Window Move
for _, d in ipairs({ "left", "right", "up", "down" }) do
    bind(mainMod .. " + " .. d, function() return hl.dsp.focus({ direction = d }) end)
    bind(mainMod .. " + SHIFT + " .. d, function() return hl.dsp.window.move({ direction = d }) end)
end

-- Dragging state: switching workspaces while holding Super + LMB brings the window along
local is_dragging_window = false
bind(mainMod .. " + mouse:272", function()
    return function()
        is_dragging_window = true
    end
end, { non_consuming = true, transparent = true })
bind("mouse:272", function()
    return function()
        is_dragging_window = false
    end
end, { release = true, ignore_mods = true, non_consuming = true, transparent = true })

local function switch_workspace(ws)
    return function()
        if is_dragging_window then
            hl.dispatch(hl.dsp.window.move({ workspace = ws, follow = true }))
        else
            hl.dispatch(hl.dsp.focus({ workspace = ws }))
        end
    end
end

-- Auto-compact numbered workspaces when an emptied workspace is destroyed on switch
local compacting_ws = false
hl.on("workspace.active", function(ws)
    if ws and not ws.special and ws.id and ws.id >= 1 then
        hl.exec_cmd("/home/burak/.local/bin/wallpaper-hub ws-apply " .. tostring(ws.id))
    end
end)

hl.on("workspace.removed", function()
    if compacting_ws then
        return
    end
    local all = hl.get_workspaces()
    if not all then
        return
    end
    local ids = {}
    local taken = {}
    for _, w in ipairs(all) do
        if w and not w.special and w.id and w.id >= 1 then
            if w.windows and w.windows > 0 then
                ids[#ids + 1] = w.id
            else
                taken[w.id] = true
            end
        end
    end
    table.sort(ids)
    compacting_ws = true
    local target = 1
    for _, old_id in ipairs(ids) do
        while taken[target] and target < old_id do
            target = target + 1
        end
        if old_id ~= target then
            pcall(function()
                hl.dispatch(hl.dsp.workspace.change_id({ workspace = old_id, id = target }))
            end)
        end
        target = target + 1
    end
    compacting_ws = false
end)

-- Workspaces
bind(mainMod .. " + CTRL + left",  function() return switch_workspace("e-1") end)
bind(mainMod .. " + CTRL + right", function() return switch_workspace("e+1") end)
bind(mainMod .. " + CTRL + SHIFT + left",  function() return hl.dsp.window.move({ workspace = "e-1" }) end)
bind(mainMod .. " + CTRL + SHIFT + right", function() return hl.dsp.window.move({ workspace = "e+1" }) end)

for i = 1, 10 do
    local key = i % 10
    bind(mainMod .. " + " .. key,         function() return switch_workspace(i) end)
    bind(mainMod .. " + ALT + " .. key,   function() return hl.dsp.window.move({ workspace = i }) end)
    bind(mainMod .. " + SHIFT + " .. key, function() return hl.dsp.window.move({ workspace = i, follow = false }) end)
end
-- bind(mainMod .. " + PERIOD", function() return switch_workspace("e+1") end)
-- bind(mainMod .. " + COMMA",  function() return switch_workspace("e-1") end)
bind(mainMod .. " + SLASH",  function() return switch_workspace("previous") end)
bind(mainMod .. " + mouse_down", function() return switch_workspace("e+1") end)
bind(mainMod .. " + mouse_up",   function() return switch_workspace("e-1") end)
bind("ALT + TAB",         function() return switch_workspace("e+1") end)
bind("ALT + SHIFT + TAB", function() return switch_workspace("e-1") end)
bind(mainMod .. " + TAB", function() return switch_workspace("previous") end)

-- Scratchpad
bind(mainMod .. " + MINUS", function() return hl.dsp.window.move({ workspace = "special" }) end)
bind(mainMod .. " + EQUAL", function() return hl.dsp.workspace.toggle_special("special") end)
bind(mainMod .. " + F1",    function() return hl.dsp.workspace.toggle_special("scratchpad") end)
-- bind(mainMod .. " + ALT + SHIFT + F1", function() return hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }) end)

-- Mouse drag / resize
bind(mainMod .. " + mouse:272", function() return hl.dsp.window.drag() end,   { mouse = true })
bind(mainMod .. " + mouse:273", function() return hl.dsp.window.resize() end, { mouse = true })

-- Resize submap (disabled on Super+R so it does not conflict with quickCapture)
try("resize submap", function()
    hl.define_submap("resize", "reset", function()
        local step = 15
        local map = {
            right = { step, 0 }, l = { step, 0 },
            left  = { -step, 0 }, h = { -step, 0 },
            up    = { 0, -step }, k = { 0, -step },
            down  = { 0, step },  j = { 0, step },
        }
        for key, v in pairs(map) do
            hl.bind(key, hl.dsp.window.resize({ x = v[1], y = v[2], relative = true }), { repeating = true })
        end
        hl.bind("escape", hl.dsp.submap("reset"))
    end)
end)

-- Lid switch: lock screen and turn off display instead of suspending
bind("switch:on:Lid Switch",  function() return hl.dsp.exec_cmd(lockCmd .. [[ && sleep 0.3 && hyprctl dispatch 'hl.dsp.dpms({ action = "off" })']]) end, { locked = true })
bind("switch:off:Lid Switch", function() return hl.dsp.dpms({ action = "on" }) end, { locked = true })

-- Audio / Brightness (Noctalia native OSD)
bind("XF86AudioRaiseVolume",  function() return hl.dsp.exec_cmd("dms ipc call audio increment 5") end,     { locked = true, repeating = true })
bind("XF86AudioLowerVolume",  function() return hl.dsp.exec_cmd("dms ipc call audio decrement 5") end,   { locked = true, repeating = true })
bind("XF86AudioMute",         function() return hl.dsp.exec_cmd("dms ipc call audio mute") end,   { locked = true })
bind("XF86AudioMicMute",      function() return hl.dsp.exec_cmd("dms ipc call audio micmute") end,      { locked = true })
bind("XF86MonBrightnessUp",   function() return hl.dsp.exec_cmd("dms ipc call screenDimmer stepUp") end, { locked = true, repeating = true })
bind("XF86MonBrightnessDown", function() return hl.dsp.exec_cmd("dms ipc call screenDimmer stepDown") end, { locked = true, repeating = true })
bind("SHIFT + XF86AudioRaiseVolume", function() return hl.dsp.exec_cmd("/home/burak/.local/bin/razer-brightness.sh up") end,   { locked = true })
bind("SHIFT + XF86AudioLowerVolume", function() return hl.dsp.exec_cmd("/home/burak/.local/bin/razer-brightness.sh down") end, { locked = true })
bind("XF86AudioPlay",  function() return hl.dsp.exec_cmd("playerctl play-pause") end, { locked = true })
bind("XF86AudioPause", function() return hl.dsp.exec_cmd("playerctl play-pause") end, { locked = true })
bind("XF86AudioNext",  function() return hl.dsp.exec_cmd("playerctl next") end, { locked = true })
bind("XF86AudioPrev",  function() return hl.dsp.exec_cmd("playerctl previous") end, { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------
local function rule(name, spec)
    spec.name = name
    try("rule " .. name, function() hl.window_rule(spec) end)
end

rule("suppress-maximize", { match = { class = ".*" }, suppress_event = "maximize" })
rule("fix-xwayland-drags", {
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
rule("noblur-xwayland-floating", {
    match = { xwayland = true, float = true },
    no_blur = true,
    no_shadow = true,
})
rule("float-pavucontrol",   { match = { class = "^(org.pulseaudio.pavucontrol)" }, float = true })
rule("float-pip-title",     { match = { title = "^(Picture-in-Picture|Picture in picture)$" }, float = true, size = "960 540" })
rule("float-save-file",     { match = { class = "^$", title = "^(Save File|Open File)$" }, float = true })
rule("float-blueman",       { match = { class = "^(blueman-manager)$" }, float = true })
rule("float-portals",       { match = { class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|xdg-desktop-portal-hyprland)(.*)$" }, float = true })
rule("float-polkit",        { match = { class = "^(polkit-gnome-authentication-agent-1|hyprpolkitagent|org.kde.polkit-kde-authentication-agent-1)(.*)$" }, float = true })
rule("float-hello",         { match = { class = "^(CachyOSHello)$" }, float = true })
rule("float-zenity",        { match = { class = "^(zenity)$" }, float = true })
rule("float-steam-updater", { match = { class = "^$", title = "^(Steam - Self Updater)$" }, float = true })
rule("float-mpv",           { match = { title = "^(imv|mpv)$" }, float = true, size = "960 540" })
rule("float-little-zen",    { match = { class = "^(zen)$", initial_title = "^(Little Zen)$" }, float = true, size = "1100 720", center = true })
rule("ytm-mini-player", {
    match = { class = "^(ytm-rs)$", float = true },
    border_size = 0,
    no_shadow = true,
    no_blur = true,
})

hl.workspace_rule({ workspace = "1", persistent = true })

-- DMS Include Configs
require("dms.outputs")
require("dms.cursor")
require("dms.windowrules")
require("dms.binds")
require("dms.binds-user")
require("dms.input")
require("dms.layout")
require("dms.animations")

-- Keep screen dimmer overlay sharp (no compositor blur)
hl.layer_rule({ match = { namespace = "^dms:screen-dimmer$" }, blur = false, ignore_alpha = 1.0, no_anim = true })
