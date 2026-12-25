import QtQuick
import qs.core
import qs.components
import qs.services

BarButton {
    id: root

    readonly property bool wired: Net.wiredConnected
    readonly property bool wifi: Net.wifiConnected
    readonly property bool connected: wired || wifi
    readonly property color iconColor: connected ? Theme.fg
        : Net.wifiDevice !== null && Net.wifiOn && Net.wifiHardwareOn ? Theme.peach
        : Theme.fgMuted

    BarIcon {
        text: root.wired ? "\uf0e8" : "\uf1eb"
        color: root.iconColor
        Behavior on color {
            ColorAnimation {
                duration: Theme.animNormal
            }
        }
    }

    onClicked: Shortcuts.openControlCenterPage("wifi")
}
