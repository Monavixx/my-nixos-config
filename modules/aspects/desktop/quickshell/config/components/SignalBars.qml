import QtQuick
import qs.core

// Four ascending bars for Wi-Fi signal strength. `value` is the 0..1
// signalStrength reported by Quickshell.Networking.
Item {
    id: root

    property real value: 0
    property color tint: Theme.fgDim
    property int bars: 4
    readonly property real clamped: Math.max(0, Math.min(1, value))

    implicitWidth: bars * 3 + (bars - 1) * 2
    implicitHeight: 14

    Repeater {
        model: root.bars

        Rectangle {
            required property int index
            readonly property bool lit: index < Math.ceil(root.clamped * root.bars)

            x: index * 5
            y: root.implicitHeight - height
            width: 3
            height: 5 + index * 3
            radius: 1.5
            color: lit ? root.tint : Theme.alpha(Theme.text, 0.16)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animFast
                }
            }
        }
    }
}
