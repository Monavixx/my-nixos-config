pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared state for the quick toggles (so multiple bars never fight).
// Wi-Fi comes from Net.qml, which wraps Quickshell.Networking.
Singleton {
    id: root

    property bool caffeine: false

    // Holding a systemd idle inhibitor == "caffeine" (hypridle honors it by default).
    Process {
        running: root.caffeine
        command: ["systemd-inhibit", "--what=idle", "--who=quickshell",
                  "--why=Caffeine toggle", "sleep", "infinity"]
    }
}
