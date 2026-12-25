import QtQuick
import qs.core
import qs.components
import qs.services

BarButton {
    id: root

    BarIcon {
        text: "\uf293"
        color: !Bt.powered ? Theme.fgMuted : Bt.connectedCount > 0 ? Theme.blue : Theme.fg
        Behavior on color {
            ColorAnimation {
                duration: Theme.animNormal
            }
        }
    }
    BarText {
        visible: Bt.connectedCount > 0
        text: Bt.connectedCount
        color: Theme.blue
    }

    onClicked: Shortcuts.openControlCenterPage("bluetooth")
}
