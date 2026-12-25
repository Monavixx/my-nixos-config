local colors = require("themes.catppuccin")

local function rgba(hex, alpha)
    return "rgba(" .. hex .. alpha .. ")"
end

-- Screen shader picked from the Quickshell control center. The picker writes
-- the selected path (or an empty file for "None") to this state file and
-- applies it live; reading it back makes the choice survive reloads/restarts.
local function saved_screen_shader()
    local home = os.getenv("HOME")
    if not home then return "" end
    local state_home = os.getenv("XDG_STATE_HOME") or (home .. "/.local/state")
    local state = io.open(state_home .. "/quickshell/screen-shader", "r")
    if not state then return "" end
    local path = state:read("*l") or ""
    state:close()
    if path == "" then return "" end
    local shader = io.open(path, "r")
    if not shader then return "" end
    shader:close()
    return path
end

hl.config({
    -- Uncomment if using time-dependent shaders.
    -- debug = {
    --     damage_tracking = 0,
    --     vfr = false,
    -- },
    xwayland = {
        force_zero_scaling = true
    },
    general = {
        gaps_in          = 5,
        gaps_out         = 10,

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "master",
        border_size      = 0,
    },

    decoration = {
        rounding           = 10,
        rounding_power     = 2,

        active_opacity     = 0.9,
        inactive_opacity   = 0.85,
        fullscreen_opacity = 1,
        screen_shader      = saved_screen_shader(),

        shadow             = {
            enabled = true,
            color = {
                colors = {
                    rgba(colors.accentAlpha, "5a"),
                    rgba(colors.mauveAlpha, "5a"),
                },
                angle = 45,
            },
            color_inactive = rgba(colors.surface2Alpha, "5a"),
            range = 8,
            render_power = 4
        },
        blur               = {
            enabled  = true,
            size     = 4,
            passes   = 2,
            vibrancy = 0.1696,
            special  = true,
            variant  = "water",
            water    = {
                duration = 15,
            },
        },
        motion_blur        = {
            enabled = true,
        },
        wobble             = {
            enabled = true,
            stiffness = 700,
            -- value_epsilon = 8,
        },
    },

    animations = {
        enabled = true,
        workspace_wraparound = true,
    },

    ecosystem = {
        no_donation_nag = true
    }
})
hl.config({
    master = {
        new_status = "inherit",
        mfact = 0.75,
        orientation = "left",
        focus_master_on_close = true
    },
})
hl.config({
    dwindle = {
        preserve_split = true,
    },
})
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})
hl.config({
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
        focus_on_activate       = true,
    },
})
hl.config({
    input = {
        kb_layout          = "us,ru",
        kb_variant         = "",
        kb_model           = "",
        kb_options         = "caps:escape",
        kb_rules           = "",

        follow_mouse       = 1,

        sensitivity        = 0, -- -1.0 - 1.0, 0 means no modification.

        numlock_by_default = false
    },
})
