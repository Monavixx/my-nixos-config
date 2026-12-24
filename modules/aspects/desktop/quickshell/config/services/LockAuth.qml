pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.core

// Authentication state for the lock screen.
// Two independent PAM sessions run side by side: the password one starts when you press
// Enter, the fingerprint one runs the whole time the screen is locked. First success wins.
Singleton {
    id: root

    property bool engaged: false       // the screen is locked
    property bool busy: false          // a password check is running
    property bool unlocking: false     // authenticated; fading out
    property string error: ""
    property string fpMessage: ""
    property bool fpAvailable: true
    property bool capsLock: false
    property string pending: ""        // the password being checked; cleared right after

    // Incremented whenever the lock is engaged/released or authentication
    // succeeds. PAM callbacks are only accepted while the generation that
    // started them is still the current, engaged lock.
    property int generation: 0
    property int pwGeneration: -1
    property int fpGeneration: -1
    property bool pwErrorHandled: false
    property bool fpErrorHandled: false

    readonly property bool fingerprint: Host.fingerprintEnabled

    signal failed()
    signal succeeded()

    function isCurrent(gen) {
        return engaged && !unlocking && generation === gen
    }

    function reset() {
        generation += 1
        pwGeneration = -1
        fpGeneration = -1
        pwErrorHandled = false
        fpErrorHandled = false
        abortAll()
        error = ""
        pending = ""
        busy = false
        unlocking = false
        fpMessage = ""
        fpAvailable = true
        engaged = true
        if (fingerprint) startFp()
        refreshCaps()
    }

    function finish() {
        generation += 1
        pwGeneration = -1
        fpGeneration = -1
        engaged = false
        unlocking = false
        busy = false
        pending = ""
        abortAll()
    }

    function submit(password) {
        if (!engaged || busy || unlocking || password.length === 0) return
        pending = password
        error = ""
        busy = true
        pwErrorHandled = false
        pwGeneration = generation
        if (!pamPw.start()) {
            pwGeneration = -1
            busy = false
            pending = ""
            error = "Authentication is unavailable"
            failed()
        }
    }

    function succeed() {
        if (!engaged || unlocking) return
        generation += 1
        unlocking = true
        busy = false
        pending = ""
        abortAll()
        succeeded()
    }

    function startFp() {
        if (!engaged || unlocking || !fpAvailable || pamFp.active) return
        fpGeneration = generation
        pamFp.start()
    }

    function abortAll() {
        retryTimer.stop()
        if (pamPw.active) pamPw.abort()
        if (pamFp.active) pamFp.abort()
    }

    function reportPasswordError() {
        if (pwErrorHandled) return
        pwErrorHandled = true
        pending = ""
        busy = false
        error = "Authentication error"
        failed()
    }

    function reportFingerprintError() {
        if (fpErrorHandled) return
        fpErrorHandled = true
        fpMessage = ""
        fpAvailable = false
    }

    function refreshCaps() { if (!capsProc.running) capsProc.running = true }
    function capsKey() { capsTimer.restart() }

    // ── password ──
    PamContext {
        id: pamPw
        config: Config.lockPamPassword

        onPamMessage: {
            if (!root.isCurrent(root.pwGeneration)) return
            if (pamPw.responseRequired) pamPw.respond(root.pending)
        }
        onCompleted: result => {
            if (!root.isCurrent(root.pwGeneration)) return
            if (result === PamResult.Error) {
                root.reportPasswordError()
                return
            }
            root.pending = ""
            root.busy = false
            if (result === PamResult.Success) {
                root.succeed()
            } else {
                root.error = result === PamResult.MaxTries ? "Too many attempts" : "Wrong password"
                root.failed()
            }
        }
        onError: err => {
            if (!root.isCurrent(root.pwGeneration)) return
            root.reportPasswordError()
        }
    }

    // ── fingerprint ──
    PamContext {
        id: pamFp
        config: Config.lockPamFingerprint

        onPamMessage: {
            if (!root.isCurrent(root.fpGeneration)) return
            root.fpMessage = pamFp.message
        }
        onCompleted: result => {
            if (!root.isCurrent(root.fpGeneration)) return
            if (result === PamResult.Error) {
                root.reportFingerprintError()
                return
            }
            if (result === PamResult.Success) {
                root.succeed()
                return
            }
            root.fpMessage = "Fingerprint not recognized"
            if (root.isCurrent(root.fpGeneration)) retryTimer.restart()
        }
        onError: err => {
            if (!root.isCurrent(root.fpGeneration)) return
            root.reportFingerprintError()  // no reader or no PAM service: stop retrying
        }
    }

    Timer {
        id: retryTimer
        interval: 800
        onTriggered: if (root.engaged && !root.unlocking) root.startFp()
    }

    // ── caps lock (Hyprland knows the LED state) ──
    Timer { id: capsTimer; interval: 80; onTriggered: root.refreshCaps() }

    Process {
        id: capsProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kbs = JSON.parse(text).keyboards
                    const main = kbs.find(k => k.main) || kbs[0]
                    root.capsLock = !!(main && main.capsLock)
                } catch (e) {}
            }
        }
    }
}
