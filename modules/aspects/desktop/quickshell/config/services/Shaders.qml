pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Lists the .frag files in Config.shaderDir and switches Hyprland's
// decoration:screen_shader at runtime. The last choice is also written to
// Config.shaderStateFile, which config.lua reads back on reload/start.
Singleton {
    id: root

    property var files: []
    property string current: ""
    property bool scanning: false
    property bool loading: true
    property string error: ""
    property var applyQueue: []

    function displayName(path) {
        const base = path.split("/").pop().replace(/\.frag$/i, "")
        return base.split(/[-_]/).filter(part => part.length > 0)
            .map(part => part.charAt(0).toUpperCase() + part.slice(1)).join(" ")
    }

    function scan() {
        if (scanProc.running)
            return
        scanning = true
        scanProc.running = true
    }

    function refreshState() {
        if (!queryProc.running)
            queryProc.running = true
    }

    function reload() {
        scan()
        refreshState()
    }

    // path === "" disables the shader
    function set(path) {
        if (path === undefined)
            return
        error = ""
        current = path
        saveShader(path)
        applyQueue = applyQueue.concat([path])
        nextApply()
    }

    function luaString(s) {
        return '"' + s.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"'
    }

    function nextApply() {
        if (applyProc.running || applyQueue.length === 0)
            return
        const path = applyQueue[0]
        applyQueue = applyQueue.slice(1)
        applyProc.command = [
            "hyprctl", "eval",
            "hl.config({ decoration = { screen_shader = " + luaString(path) + " } })"
        ]
        applyProc.running = true
    }

    function saveShader(path) {
        Quickshell.execDetached([
            "sh", "-c",
            'mkdir -p "$1" && printf "%s" "$2" > "$3"',
            "sh",
            Config.shaderStateDir, path, Config.shaderStateFile
        ])
    }

    Timer {
        id: queryDelay
        interval: 200
        onTriggered: root.refreshState()
    }

    Process {
        id: scanProc
        command: [
            "find", "-L", Config.shaderDir, "-maxdepth", "1", "-type", "f",
            "-iname", "*.frag", "-print"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.files = text.split("\n")
                    .filter(line => line.length > 0)
                    .sort((a, b) => root.displayName(a).localeCompare(root.displayName(b)))
                root.scanning = false
            }
        }
        stderr: StdioCollector {
            onStreamFinished: root.scanning = false
        }
    }

    // `hyprctl -j getoption decoration:screen_shader` → {"str": "...", ...}
    Process {
        id: queryProc
        command: ["hyprctl", "-j", "getoption", "decoration:screen_shader"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text)
                    root.current = result.str || ""
                    root.loading = false
                    root.error = ""
                } catch (e) {
                    root.loading = false
                    root.error = "Could not read the Hyprland screen shader"
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length > 0) {
                root.loading = false
                root.error = text.trim()
            }
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                const result = text.trim()
                if (result.length > 0 && result !== "ok")
                    root.error = result
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length > 0)
                root.error = text.trim()
        }
        onRunningChanged: if (!running) {
            Qt.callLater(root.nextApply)
            if (root.applyQueue.length === 0)
                queryDelay.restart()
        }
    }

    Component.onCompleted: reload()
}
