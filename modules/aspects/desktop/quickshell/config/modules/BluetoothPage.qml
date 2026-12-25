import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.core
import qs.components
import qs.services

SubPage {
    id: root

    name: "bluetooth"
    title: "Bluetooth" + (Bt.connectedCount > 0 ? "  ·  " + Bt.connectedCount : "")

    property var selectedDevice: null
    readonly property var devices: Bt.devices
    readonly property bool powered: Bt.powered

    function ensureSelection() {
        if (devices.length === 0) {
            selectedDevice = null;
            return;
        }
        if (!selectedDevice || devices.indexOf(selectedDevice) < 0)
            selectedDevice = devices[0];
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

    function actionEnabled(device) {
        return !!device
            && device.state !== BluetoothDeviceState.Connecting
            && device.state !== BluetoothDeviceState.Disconnecting;
    }

    function activate(device) {
        if (!device)
            return;
        selectedDevice = device;
        if (device.pairing) {
            device.cancelPair();
            return;
        }
        if (device.state === BluetoothDeviceState.Connecting
                || device.state === BluetoothDeviceState.Disconnecting)
            return;
        if (device.connected) {
            device.disconnect();
            return;
        }
        if (device.paired || device.bonded) {
            device.connect();
            return;
        }
        device.pair();
    }

    function actionLabel(device) {
        if (!device)
            return "";
        if (device.pairing)
            return "Cancel";
        if (device.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (device.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (device.connected)
            return "Disconnect";
        if (device.paired || device.bonded)
            return "Connect";
        return "Pair";
    }

    function meta(device) {
        if (!device)
            return "";
        const parts = [Bt.stateLabel(device)];
        if (device.batteryAvailable)
            parts.push(Math.round(device.battery * 100) + "%");
        return parts.join(" · ");
    }

    onShownChanged: {
        if (shown) {
            selectedDevice = null;
            ensureSelection();
            if (Bt.powered)
                Bt.setDiscovering(true);
        } else {
            Bt.setDiscovering(false);
        }
    }

    onDevicesChanged: if (shown) ensureSelection()
    onPoweredChanged: if (shown && powered) Bt.setDiscovering(true)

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

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        QuickTile {
            glyph: "\uf293"
            label: Bt.powered ? "Bluetooth on" : "Bluetooth off"
            on: Bt.powered
            onColor: Theme.blue
            onClicked: Bt.togglePowered()
        }
        QuickTile {
            glyph: "\uf021"
            label: Bt.discovering ? "Scanning…" : "Scan"
            on: Bt.discovering
            enabled: Bt.powered
            opacity: enabled ? 1 : 0.5
            onClicked: Bt.setDiscovering(!Bt.discovering)
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: !Bt.available
        text: "No Bluetooth adapter found"
        color: Theme.peach
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Bt.available && Bt.blocked
        text: "Bluetooth is blocked by rfkill"
        color: Theme.peach
        font.pixelSize: Config.fontSize - 1
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Bt.available && !Bt.powered && !Bt.blocked
        text: "Turn Bluetooth on to see devices"
        color: Theme.fgMuted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }

    ListView {
        id: deviceList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 252)
        visible: Bt.available && Bt.powered && root.devices.length > 0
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

            width: deviceList.width
            height: 52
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
                cursorShape: root.actionEnabled(row.modelData) || row.modelData.pairing
                    ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.activate(row.modelData)
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 8
                    rightMargin: 8
                }
                spacing: 8

                BarIcon {
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: Bt.glyphFor(row.modelData)
                    color: row.modelData.connected ? Theme.blue : Theme.fgDim
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    BarText {
                        Layout.fillWidth: true
                        text: Bt.displayName(row.modelData)
                        font.bold: row.modelData.connected || row.selected
                        elide: Text.ElideRight
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: root.meta(row.modelData)
                        color: row.modelData.connected ? Theme.green : Theme.fgMuted
                        font.pixelSize: Config.fontSize - 3
                        elide: Text.ElideRight
                    }
                }

                BarButton {
                    horizontalPadding: 7
                    visible: (row.modelData.paired || row.modelData.bonded)
                        && !row.modelData.pairing
                        && !row.modelData.connected && rowHover.hovered
                        && root.actionEnabled(row.modelData)
                    tint: Theme.red
                    onClicked: row.modelData.forget()

                    BarIcon {
                        text: "\uf1f8"
                        color: Theme.red
                        font.pixelSize: Config.fontSize - 2
                    }
                }

                BarButton {
                    horizontalPadding: 8
                    enabled: root.actionEnabled(row.modelData)
                    onClicked: root.activate(row.modelData)

                    BarText {
                        text: root.actionLabel(row.modelData)
                        font.pixelSize: Config.fontSize - 2
                        color: root.actionEnabled(row.modelData) ? Theme.fg : Theme.fgMuted
                    }
                }
            }
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: Bt.available && Bt.powered && root.devices.length === 0
        text: Bt.discovering ? "Scanning for devices…" : "No devices found"
        color: Theme.fgMuted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Bt.available && Bt.powered && root.devices.length === 0 && !Bt.discovering
        text: "Put the device in pairing mode and press Scan"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }

    BarText {
        Layout.fillWidth: true
        text: "↑↓ select  ·  Enter connect/pair  ·  Esc back"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
}
