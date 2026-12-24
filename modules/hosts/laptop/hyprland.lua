hl.monitor({
    output   = "",
    mode     = "1920x1080@60",
    position = "0x0",
    scale    = "1.25",
})

hl.device({
    name = "htix5288:00-093a:0255-touchpad",
    natural_scroll = true
})
hl.config({
    input = {
        touchpad = {
            disable_while_typing = false,
        }
    }
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})
hl.gesture({
    fingers = 3,
    direction = "down",
    action = function()
        hl.exec_cmd("playerctl play-pause")
    end
})
local volume_gesture = function(change)
    hl.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " ..
        math.abs(change) .. "%" .. (change < 0 and "-" or "+"))
end
hl.gesture({
    fingers = 4,
    direction = "vertical",
    action = {
        start = function(e) volume_gesture(-0.25 * e.delta.y) end,
        update = function(e) volume_gesture(-0.25 * e.delta.y) end
    }
})
hl.gesture({
    fingers = 4,
    direction = "right",
    action = function()
        hl.exec_cmd("playerctl next")
    end
})
hl.gesture({
    fingers = 4,
    direction = "left",
    action = function()
        hl.exec_cmd("playerctl previous")
    end
})
local SECONDS_PER_UNIT = 0.15 -- sensitivity: seconds seeked per unit of finger movement
local STEP_THRESHOLD   = 1    -- only call playerctl once at least this many seconds have built up

local acc              = 0

local function seek(dx)
    acc = acc + dx * SECONDS_PER_UNIT
    if math.abs(acc) >= STEP_THRESHOLD then
        local secs = math.floor(math.abs(acc))
        hl.exec_cmd(string.format("playerctl position %d%s", secs, acc > 0 and "+" or "-"))
        acc = acc - (acc > 0 and secs or -secs)
    end
end

hl.gesture({
    fingers   = 4,
    direction = "horizontal",
    mods      = "SHIFT",
    action    = {
        start  = function(e)
            acc = 0; seek(e.delta.x)
        end,
        update = function(e) seek(e.delta.x) end,
        finish = function(e) acc = 0 end,
    },
})

hl.bind("switch:on:Lid Switch", hl.dsp.global("quickshell:lock"));

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })


local touchpad_name = "htix5288:00-093a:0255-touchpad"
local touchpad_enabled = true
hl.bind("SHIFT + SUPER + f23", function()
    touchpad_enabled = not touchpad_enabled
    hl.device({
        name = touchpad_name,
        enabled = touchpad_enabled
    })
    -- Optional: Send a desktop notification to confirm the toggle state
    hl.dispatch(hl.dsp.exec_cmd("notify-send -t 1000 'Touchpad' '" ..
        (touchpad_enabled and "Enabled" or "Disabled") .. "'"))
end)
