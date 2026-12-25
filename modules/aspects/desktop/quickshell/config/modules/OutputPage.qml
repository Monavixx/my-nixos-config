import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services

SubPage {
    id: root

    name: "output"
    title: "Output Device"

    property var selectedDevice: null
    readonly property var devices: Audio.outputs

    function ensureSelection() {
        if (devices.length === 0) {
            selectedDevice = null;
            return;
        }
        if (!selectedDevice || devices.indexOf(selectedDevice) < 0) {
            const current = Audio.sink;
            selectedDevice = current && devices.indexOf(current) >= 0 ? current : devices[0];
        }
    }

    function moveSelection(delta) {
        const list = devices;
        if (list.length === 0)
            return;
        let index = list.indexOf(selectedDevice);
        if (index < 0)
            index = delta > 0 ? 0 : list.length - 1;
        else
            index = Math.max(0, Math.min(list.length - 1, index + delta));
        selectedDevice = list[index];
        deviceList.positionViewAtIndex(index, ListView.Contain);
    }

    function activate(device) {
        if (!device)
            return;
        selectedDevice = device;
        Audio.setOutput(device);
    }

    onShownChanged: {
        if (shown) {
            selectedDevice = null;
            ensureSelection();
        }
    }
    onDevicesChanged: if (shown) ensureSelection()

    onKeyPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        switch (event.key) {
        case Qt.Key_Up:
            moveSelection(-1);
            break;
        case Qt.Key_Down:
            moveSelection(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            activate(selectedDevice);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    BarText {
        Layout.fillWidth: true
        visible: root.devices.length === 0
        text: "No audio output devices found"
        color: Theme.peach
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }

    ListView {
        id: deviceList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 260)
        visible: root.devices.length > 0
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: root.devices
        }

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool selected: root.selectedDevice === modelData
            readonly property bool current: Audio.sink === modelData

            width: deviceList.width
            height: 54
            radius: 12
            color: row.selected ? Theme.pressed : rowHover.hovered ? Theme.hover : "transparent"
            Behavior on color {
                ColorAnimation { duration: Theme.animFast }
            }

            HoverHandler { id: rowHover }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.PointingHandCursor
                onClicked: root.activate(row.modelData)
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 10
                    rightMargin: 10
                }
                spacing: 10

                BarIcon {
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: "\uf028"
                    color: row.current ? Theme.accent : Theme.fgDim
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    BarText {
                        Layout.fillWidth: true
                        text: Audio.displayName(row.modelData)
                        font.bold: row.current || row.selected
                        elide: Text.ElideRight
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: row.current ? "Currently in use" : "Select as default output"
                        color: row.current ? Theme.green : Theme.fgMuted
                        font.pixelSize: Config.fontSize - 3
                        elide: Text.ElideRight
                    }
                }

                BarIcon {
                    visible: row.current
                    text: "\uf00c"
                    color: Theme.accent
                    font.pixelSize: Config.fontSize - 1
                }
            }
        }
    }

    BarText {
        Layout.fillWidth: true
        text: "↑↓ select  ·  Enter choose  ·  Esc back"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
}
