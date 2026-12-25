import QtQuick
import qs.core
import qs.components
import qs.services

BarButton {
    id: root

    visible: Battery.present
    active: popup.open

    BarIcon {
        text: Battery.glyph
        color: Battery.charging ? Theme.green : Battery.percentage <= 0.15 ? Theme.red : Battery.percentage <= 0.30 ? Theme.peach : Theme.fg
        Behavior on color { ColorAnimation { duration: Theme.animNormal } }
    }
    BarIcon {
        visible: Battery.charging
        text: "\uf0e7"
        color: Theme.green
        font.pixelSize: Config.fontSize
    }
    BarText { text: Math.round(Battery.percentage * 100) + "%" }

    onClicked: popup.toggle()
    onVisibleChanged: if (!visible)
        popup.open = false;

    BatteryPopup {
        id: popup
        anchorItem: root
    }
}
