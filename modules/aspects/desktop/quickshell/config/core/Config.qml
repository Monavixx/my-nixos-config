pragma Singleton
import Quickshell

// Everything you're likely to tweak lives here.
Singleton {
    // Catppuccin: "latte" | "frappe" | "macchiato" | "mocha"
    readonly property string flavor: "mocha"
    // Any palette key: mauve, blue, lavender, pink, peach, teal, sky, ...
    readonly property string accent: "flamingo"

    readonly property string fontFamily: "FantasqueSansM Nerd Font"
    readonly property int fontSize: 13

    readonly property int barHeight: 40
    readonly property int workspaceCount: 5
    readonly property real glassOpacity: 0.55

    // Lyrics in the bar: shrink to fit the free space, hide below the minimum.
    readonly property int lyricsBarMinFontSize: 10
    readonly property int lyricsBarMaxFontSize: 16

    // Commands
    readonly property var terminal: ["kitty", "-e"]   // used as: terminal + command
    readonly property var audioMixer: ["pavucontrol"]
    readonly property var networkTui: ["nmtui"]   // advanced fallback, launched from the Wi-Fi page
    readonly property string webSearchUrlTemplate: "https://www.google.com/search?q={query}"

    readonly property string cpuTempPath: ""
    readonly property string diskPath: "/"

    readonly property string wallpaperDir: Quickshell.env("XDG_PICTURES_DIR") + "/wallpapers"
    // TODO: randomize transition
    readonly property var awwwArgs: ["--transition-type", "grow", "--transition-duration", "1.2"]
    readonly property var randomCommand: ["awww-random"]
    readonly property string wallpaperTimer: "awww-random.timer"

    // Hyprland screen shaders. The state file remembers the picker's last
    // choice so config.lua can restore it on Hyprland reload/restart.
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string shaderDir: configHome + "/hypr/shaders"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
    readonly property string shaderStateDir: stateHome + "/quickshell"
    readonly property string shaderStateFile: shaderStateDir + "/screen-shader"

    readonly property var taskFilter: ["status:pending"]   // e.g. ["+READY"] or ["project:home", "status:pending"]

    readonly property int notifTimeout: 6        // seconds, when the app doesn't specify one
    readonly property int notifMaxPopups: 4
    readonly property int notifCriticalTimeout: 0   // seconds for critical popups that don't set their own timeout; 0 = never
    readonly property bool notifDebug: false        // logs every incoming notification
    readonly property int notifMaxHistory: 30

    readonly property string lockPamPassword: "quickshell-lock"
    readonly property string lockPamFingerprint: "quickshell-fprint"
    readonly property string avatarPath: Quickshell.env("HOME") + "/.face"
}
