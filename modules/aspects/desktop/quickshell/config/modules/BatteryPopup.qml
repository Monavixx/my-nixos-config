import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services

PopupPanel {
    id: root

    readonly property color levelColor: Battery.charging ? Theme.green
        : Battery.percentage <= 0.15 ? Theme.red
        : Battery.percentage <= 0.30 ? Theme.peach : Theme.fg
    readonly property color healthColor: Battery.health >= 80 ? Theme.green
        : Battery.health >= 60 ? Theme.yellow : Theme.red

    contentWidth: 300
    contentHeight: col.implicitHeight + 28

    component InfoRow: RowLayout {
        id: info
        property string label
        property string value
        property color valueColor: Theme.fg

        Layout.fillWidth: true
        spacing: 12

        BarText {
            text: info.label
            color: Theme.fgMuted
            font.pixelSize: Config.fontSize - 1
        }
        BarText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: info.value
            color: info.valueColor
            font.pixelSize: Config.fontSize - 1
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            BarIcon {
                text: Battery.glyph
                color: root.levelColor
                font.pixelSize: Config.fontSize + 6
            }
            BarText {
                text: Math.round(Battery.percentage * 100) + "%"
                font.pixelSize: Config.fontSize + 8
                font.bold: true
            }
            Item {
                Layout.fillWidth: true
            }
            BarText {
                text: Battery.stateLabel
                color: Battery.charging ? Theme.green : Theme.fgDim
                font.pixelSize: Config.fontSize - 1
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.capsuleBorder
        }

        InfoRow {
            label: "Time to empty"
            value: Battery.timeToEmptyLabel
        }
        InfoRow {
            label: "Time to full"
            value: Battery.timeToFullLabel
        }
        InfoRow {
            label: "Health"
            value: Battery.healthLabel
            valueColor: Battery.healthSupported ? root.healthColor : Theme.fgMuted
        }
        InfoRow {
            label: "Energy"
            value: Battery.energyLabel
        }
        InfoRow {
            label: "Model"
            value: Battery.model !== "" ? Battery.model : "—"
        }
    }
}
