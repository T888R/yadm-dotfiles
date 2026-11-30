-- This is a Hyprland Lua config file.
-- Converted from hyprland.conf for Hyprland 0.55+ (hyprlang is deprecated).
-- Refer to the wiki for more information:
-- https://wiki.hypr.land/Configuring/Start/

-- You can split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


----------------
---- MONITORS ----
----------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
    output   = "eDP-1",
    mode     = "2256x1504@60",
    position = "0x0",
    scale    = 1.175,
})

-- hl.monitor({ output = "HDMI-A-2", mode = "1920x1080@60", position = "auto-left", scale = 1 })

hl.monitor({
    output   = "DP-9",
    mode     = "2560x1440@180",
    position = "1920x0",
    scale    = 1,
    bitdepth = 10,
})

-- Directly below DP-9 (DP-9 is 2560x1440 at 1920x0, so its bottom edge is y=1440).
-- Scale 1 keeps this at 1920x1080 logical, centered under DP-9: 1920 + (2560-1920)/2 = 2240.
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "1920x1080@60",
    position = "2240x1440",
    scale    = 1,
})

-- hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- hl.monitor({ output = "DP-3", mode = "2560x1440@120", position = "auto", scale = 1 })


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "ghostty"
local fileManager = "thunar"
local menu        = "rofi -show drun"


-------------------
---- AUTOSTART ----
-------------------

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
hl.on("hyprland.start", function()
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("hyprpm reload -n")
    hl.exec_cmd("nwg-look -a")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")  -- Stores only text data
    hl.exec_cmd("wl-paste --type image --watch cliphist store") -- Stores only image data

    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme \"rose-pine-gtk\"")   -- for GTK3 apps
    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme \"prefer-dark\"") -- for GTK4 apps
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("QT_QPA_PLATFORMTHEME", "qt6ct") -- for Qt apps

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
-- hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
-- hl.env("NVD_BACKEND", "direct")

-- hl.env("__NV_PRIME_RENDER_OFFLOAD", "1")
-- hl.env("__VK_LAYER_NV_optimus", "NVIDIA_only")

-- NOTE: On Hyprland 0.55+ (Aquamarine) AQ_DRM_DEVICES is the equivalent of WLR_DRM_DEVICES.
-- Both are set here for testing; you can remove WLR_DRM_DEVICES if AQ_DRM_DEVICES works alone.
-- hl.env("WLR_DRM_DEVICES", "/dev/dri/card1:/dev/dri/card0")
hl.env("AQ_DRM_DEVICES",  "/dev/dri/card0:/dev/dri/card1")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = 5,

        border_size = 5,

        -- https://wiki.hypr.land/Configuring/Basics/Variables/#variable-types for info about colors
        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },
})

hl.config({
    decoration = {
        rounding = 5,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },

        -- https://wiki.hypr.land/Configuring/Basics/Variables/#blur
        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },
})

hl.config({
    animations = {
        enabled = true,
    },
})

-- DP-9 is bitdepth 10 with an HDR/BT2020-capable EDID, so cm_auto_hdr (default 1)
-- flips the output into HDR PQ whenever a window goes fullscreen on it. That costs a
-- modeset (the black flash) and then maps SDR content through a PQ transfer function,
-- which is the washed-out look. 0 keeps the output in sRGB. See Hyprland #16848.
hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})

-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default"          })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint"     })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, bezier = "easeOutQuint"     })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear"    })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear"    })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick"           })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint"     })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade"      })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade"      })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear"    })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear"    })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade"      })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade"      })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade"      })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, border_size = 0 })
-- hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, rounding = 0 })
-- hl.window_rule({ match = { float = false, workspace = "f[1]" },   border_size = 0 })
-- hl.window_rule({ match = { float = false, workspace = "f[1]" },   rounding = 0 })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        -- pseudotile = true -- Master switch for pseudotiling. Enabling is bound to mainMod + P in the keybinds section below
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

hl.config({
    misc = {
        force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
        -- vfr = true,
    },
})


----------------
----  MISC  ----
----------------

-- unscale XWayland
hl.config({
    xwayland = {
        force_zero_scaling = false,
    },
})


---------------
---- INPUT ----
---------------

-- https://wiki.hypr.land/Configuring/Basics/Variables/#input
hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll     = false,
            disable_while_typing = false,
            clickfinger_behavior = 1,
        },
    },
})

hl.config({
    gestures = {
        -- workspace_swipe = false,
        -- workspace_swipe_fingers = 4,
        workspace_swipe_forever      = true,
        workspace_swipe_cancel_ratio = 0.15,
    },
})

hl.gesture({
    fingers     = 3,
    direction   = "horizontal",
    action      = "workspace",
})

hl.config({
    binds = {
        workspace_back_and_forth = true,
    },
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

hl.device({
    name   = "wacom-intuos-bt-m-pen",
    output = "DP-10",
})


---------------------
---- KEYBINDINGS ----
---------------------

-- See https://wiki.hypr.land/Configuring/Basics/Binds/
local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + Return",       hl.dsp.exec_cmd(terminal .. " +new-window"))
hl.bind(mainMod .. " + SHIFT + Q",    hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + E",    hl.dsp.exit())
hl.bind(mainMod .. " + E",            hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",            hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + SHIFT + P",    hl.dsp.window.pseudo()) -- dwindle
-- hl.bind(mainMod .. " + SHIFT + J",    hl.dsp.layout("togglesplit")) -- dwindle
hl.bind(mainMod .. " + X",            hl.dsp.exec_cmd("hyprlock"))
-- NOTE: Duplicate of the bind below; kept for parity with old config.
-- hl.bind(mainMod .. " + P",            hl.dsp.exec_cmd("hyprshot region"))
hl.bind(mainMod .. " + V",            hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy"))

-- Open Lumo
hl.bind(mainMod .. " + SHIFT + A",    hl.dsp.exec_cmd("brave --app=https://lumo.proton.me"))

-- Switch tabs
hl.bind("ALT + Tab",                  hl.dsp.window.cycle_next())
hl.bind("SHIFT + ALT + Tab",          hl.dsp.window.cycle_next({ next = false }))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + h",            hl.dsp.focus({ direction = "left"  }))
hl.bind(mainMod .. " + l",            hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + k",            hl.dsp.focus({ direction = "up"    }))
hl.bind(mainMod .. " + j",            hl.dsp.focus({ direction = "down"  }))
hl.bind(mainMod .. " + left",         hl.dsp.focus({ direction = "left"  }))
hl.bind(mainMod .. " + right",        hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",           hl.dsp.focus({ direction = "up"    }))
hl.bind(mainMod .. " + down",         hl.dsp.focus({ direction = "down"  }))

-- Move window with mainMod + shift + arrow keys
hl.bind(mainMod .. " + SHIFT + h",    hl.dsp.window.move({ direction = "left"  }))
hl.bind(mainMod .. " + SHIFT + l",    hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + k",    hl.dsp.window.move({ direction = "up"    }))
hl.bind(mainMod .. " + SHIFT + j",    hl.dsp.window.move({ direction = "down"  }))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left"  }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up",   hl.dsp.window.move({ direction = "up"    }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down"  }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",            hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S",    hl.dsp.window.move({ workspace = "special:magic" }))

-- Full screen applications with Super + F
-- For Brave, fullscreen the window but keep the client in non-fullscreen mode so
-- tabs + URL bar stay visible (prevents Chromium's presentation mode).
hl.bind(mainMod .. " + F", function()
    local w = hl.get_active_window()
    if w and w.class == "brave-browser" then
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 2, client = 0, action = "toggle" }))
    else
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
    end
end)

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272",    hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",    hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume",       hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",       hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),         { locked = true, repeating = true })
hl.bind("XF86AudioMute",              hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),        { locked = true, repeating = true })

hl.bind("XF86AudioMicMute",           hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),      { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",        hl.dsp.exec_cmd("brightnessctl s 10%+"),                               { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",      hl.dsp.exec_cmd("brightnessctl s 10%-"),                               { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",              hl.dsp.exec_cmd("playerctl next"),      { locked = true })
hl.bind("XF86AudioPause",             hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",              hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",              hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/ for more
-- See https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/ for workspace rules

-- Example windowrule v1
-- hl.window_rule({ match = { class = "kitty" }, float = true })

-- hl.window_rule({ match = { class = "Brave-browser" }, fullscreen = true })

-- Example windowrule v2
-- hl.window_rule({ match = { class = "kitty", title = "kitty" }, float = true })

-- Ignore maximize requests from apps. You'll probably like this.
-- hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Fix some dragging issues with XWayland
-- hl.window_rule({
--     name  = "fix-xwayland-drags",
--     match = {
--         class      = "^$",
--         title      = "^$",
--         xwayland   = true,
--         float      = true,
--         fullscreen = false,
--         pin        = false,
--     },
--     no_focus = true,
-- })

---- Screenshots ----

hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("hyprshot -m window"))
hl.bind("PRINT",               hl.dsp.exec_cmd("hyprshot -m output"))
hl.bind(mainMod .. " + p",     hl.dsp.exec_cmd("hyprshot -m region"))

---- Virtual devices ----
hl.device({
    name       = "ydotoold-virtual-device",
    kb_layout  = "us",
    kb_variant = "",
    kb_options = "",
})

hl.config({
    cursor = {
        no_hardware_cursors = 1,
    },
})
