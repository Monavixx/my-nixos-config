import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.core
import qs.components
import qs.services

SubPage {
    id: root

    name: "wifi"
    title: "Wi-Fi"

    // Selection for keyboard navigation; the prompt is inline so it can
    // borrow the popup's focus grab without opening another window.
    property var selectedNetwork: null
    property var promptNetwork: null
    property var pendingNetwork: null
    property string promptError: ""
    property string notice: ""

    readonly property var networks: Net.networks
    readonly property bool promptOpen: promptNetwork !== null

    signal focusRequested()
    signal closeRequested()

    function startScan() {
        if (Net.wifiOn && Net.wifiHardwareOn)
            Net.setScanning(true);
    }

    function moveSelection(delta) {
        const list = networks;
        if (list.length === 0)
            return;
        let index = list.indexOf(selectedNetwork);
        if (index < 0)
            index = delta > 0 ? 0 : list.length - 1;
        else
            index = Math.max(0, Math.min(list.length - 1, index + delta));
        selectedNetwork = list[index];
        listView.positionViewAtIndex(index, ListView.Contain);
    }

    function activate(network) {
        if (!network || promptOpen)
            return;
        selectedNetwork = network;
        if (network.connected
                || network.state === ConnectionState.Connecting
                || network.state === ConnectionState.Disconnecting
                || network.stateChanging) {
            return;
        }
        notice = "";
        promptError = "";
        pendingNetwork = null;
        if (network.known || Net.isOpen(network)
                || network.security === WifiSecurityType.Unknown) {
            notice = "Connecting to " + network.name + "…";
            network.connect();
            return;
        }
        if (Net.usesPsk(network)) {
            askPassword(network, "");
            return;
        }
        // Enterprise/WEP networks need more settings than the native panel
        // collects; nmtui remains available at the bottom of the page.
        notice = "This network needs extra settings — use Advanced (nmtui) below.";
    }

    function askPassword(network, error) {
        promptNetwork = network;
        promptError = error;
        notice = "";
        passwordInput.text = "";
        focusPrompt.restart();
    }

    function cancelPassword() {
        focusPrompt.stop();
        if (!promptOpen)
            return;
        promptNetwork = null;
        pendingNetwork = null;
        promptError = "";
        passwordInput.text = "";
        focusRequested();
    }

    function submitPassword() {
        if (!promptOpen || passwordInput.text.length === 0)
            return;
        focusPrompt.stop();
        const network = promptNetwork;
        const psk = passwordInput.text;
        pendingNetwork = network;
        promptNetwork = null;
        promptError = "";
        passwordInput.text = "";
        notice = "Connecting to " + network.name + "…";
        network.connectWithPsk(psk);
        focusRequested();
    }

    function handleFailure(network, reason) {
        if (!root.shown)
            return;
        if (reason === ConnectionFailReason.NoSecrets) {
            const retry = pendingNetwork === network;
            pendingNetwork = null;
            askPassword(network, retry
                ? "Incorrect password. Try again."
                : "A password is required for this network.");
            return;
        }
        pendingNetwork = null;
        notice = Net.failureLabel(reason) + (network && network.name ? " · " + network.name : "");
    }

    function meta(network) {
        if (!network)
            return "";
        const parts = [];
        if (network.connected)
            parts.push("Connected");
        else if (network.state === ConnectionState.Connecting
                || (network.stateChanging && network.state !== ConnectionState.Disconnecting))
            parts.push("Connecting…");
        else if (network.state === ConnectionState.Disconnecting)
            parts.push("Disconnecting…");
        else if (network.known)
            parts.push("Saved");
        parts.push(Net.securityLabel(network));
        parts.push(Math.round((network.signalStrength || 0) * 100) + "%");
        return parts.join(" · ");
    }

    // Called by ControlCenter before it navigates back, so Escape first
    // dismisses an open password prompt.
    function handleEscape() {
        if (promptOpen) {
            cancelPassword();
            return true;
        }
        return false;
    }

    onShownChanged: {
        if (shown) {
            notice = "";
            promptNetwork = null;
            pendingNetwork = null;
            promptError = "";
            selectedNetwork = Net.activeWifi || Net.networks[0] || null;
            startScan();
        } else {
            focusPrompt.stop();
            promptNetwork = null;
            pendingNetwork = null;
            promptError = "";
            notice = "";
            Net.setScanning(false);
        }
    }

    onNetworksChanged: {
        if (promptNetwork && networks.indexOf(promptNetwork) < 0)
            cancelPassword();
        if (!root.shown)
            return;
        if (selectedNetwork && networks.indexOf(selectedNetwork) < 0)
            selectedNetwork = Net.activeWifi || networks[0] || null;
        else if (!selectedNetwork)
            selectedNetwork = Net.activeWifi || networks[0] || null;
    }

    Connections {
        target: Net

        function onWifiOnChanged() {
            if (!root.shown)
                return;
            if (Net.wifiOn)
                root.startScan();
            else if (root.promptOpen)
                root.cancelPassword();
        }

        function onWifiDeviceChanged() {
            if (root.shown && Net.wifiOn && Net.wifiHardwareOn)
                root.startScan();
        }

        function onWifiHardwareOnChanged() {
            if (root.shown && Net.wifiOn && Net.wifiHardwareOn)
                root.startScan();
        }

        function onActiveWifiChanged() {
            if (Net.activeWifi) {
                root.pendingNetwork = null;
                root.notice = "";
            }
        }
    }

    onKeyPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        if (promptOpen)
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
            activate(selectedNetwork);
            break;
        case Qt.Key_R:
            notice = "";
            Net.setScanning(true);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Timer {
        id: focusPrompt
        interval: 60
        onTriggered: {
            passwordInput.forceActiveFocus();
            passwordInput.selectAll();
        }
    }

    Timer {
        id: advancedTimer
        interval: 150
        onTriggered: Quickshell.execDetached(Config.terminal.concat(Config.networkTui))
    }

    // ── top controls ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        QuickTile {
            glyph: "\uf1eb"
            label: Net.wifiOn ? "Wi-Fi on" : "Wi-Fi off"
            on: Net.wifiOn
            onClicked: Net.toggleWifi()
        }
        QuickTile {
            glyph: "\uf021"
            label: Net.scanning ? "Scanning…" : "Scan"
            on: Net.scanning
            enabled: Net.wifiOn && Net.wifiDevice !== null && Net.wifiHardwareOn
            opacity: enabled ? 1 : 0.5
            onClicked: Net.setScanning(!Net.scanning)
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: Net.wifiDevice === null
        text: "No Wi-Fi adapter found"
        color: Theme.peach
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Net.wifiDevice !== null && !Net.wifiHardwareOn
        text: "Wi-Fi is blocked by the hardware switch (rfkill)"
        color: Theme.peach
        font.pixelSize: Config.fontSize - 1
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Net.wiredConnected
        text: "Ethernet connected" + (Net.wiredName !== "" ? " · " + Net.wiredName : "")
        color: Theme.green
        font.pixelSize: Config.fontSize - 1
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
    BarText {
        Layout.fillWidth: true
        visible: Net.wifiDevice !== null && !Net.wifiOn
        text: "Turn Wi-Fi on to see nearby networks"
        color: Theme.fgMuted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }

    // ── inline password prompt ──
    Rectangle {
        visible: root.promptOpen
        Layout.fillWidth: true
        implicitHeight: promptColumn.implicitHeight + 20
        radius: 14
        color: Theme.capsule
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.55)

        ColumnLayout {
            id: promptColumn
            anchors {
                fill: parent
                leftMargin: 12
                rightMargin: 12
                topMargin: 10
                bottomMargin: 10
            }
            spacing: 6

            BarText {
                Layout.fillWidth: true
                text: "Password for " + (root.promptNetwork ? root.promptNetwork.name : "")
                font.bold: true
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 17
                    color: Theme.base
                    border.width: 1
                    border.color: passwordInput.activeFocus ? Theme.accent : Theme.capsuleBorder
                    Behavior on border.color {
                        ColorAnimation { duration: Theme.animFast }
                    }

                    TextInput {
                        id: passwordInput
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Config.fontSize - 1
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.crust
                        onAccepted: root.submitPassword()
                        Keys.onEscapePressed: event => {
                            root.cancelPassword();
                            event.accepted = true;
                        }

                        BarText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: passwordInput.text.length === 0
                            text: "Password"
                            color: Theme.fgMuted
                            font.pixelSize: Config.fontSize - 2
                        }
                    }
                }
                BarButton {
                    horizontalPadding: 10
                    enabled: passwordInput.text.length > 0
                    tint: Theme.accent
                    onClicked: root.submitPassword()

                    BarIcon {
                        text: "\uf00c"
                        color: passwordInput.text.length > 0 ? Theme.accent : Theme.fgMuted
                    }
                }
            }
            BarText {
                Layout.fillWidth: true
                visible: root.promptError !== ""
                text: root.promptError
                color: Theme.red
                font.pixelSize: Config.fontSize - 2
                wrapMode: Text.Wrap
            }
            BarText {
                Layout.fillWidth: true
                text: "Enter connects · Esc cancels"
                color: Theme.fgMuted
                font.pixelSize: Config.fontSize - 3
            }
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: root.notice !== "" && !root.promptOpen
        text: root.notice
        color: root.notice.indexOf("Advanced") >= 0 ? Theme.peach : Theme.fgMuted
        font.pixelSize: Config.fontSize - 2
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
    }

    // ── nearby networks ──
    ListView {
        id: listView
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 216)
        visible: Net.wifiDevice !== null && Net.wifiOn && root.networks.length > 0
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: root.networks
        }

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool selected: root.selectedNetwork === modelData

            width: listView.width
            height: 52
            radius: 12
            color: row.selected ? Theme.pressed : rowHover.hovered ? Theme.hover : "transparent"
            Behavior on color {
                ColorAnimation { duration: Theme.animFast }
            }

            HoverHandler { id: rowHover }

            Connections {
                target: row.modelData
                function onConnectionFailed(reason) {
                    root.handleFailure(row.modelData, reason);
                }
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 8
                    rightMargin: 10
                }
                spacing: 10

                SignalBars {
                    Layout.alignment: Qt.AlignVCenter
                    value: row.modelData.signalStrength
                    tint: row.modelData.connected ? Theme.accent : Theme.fgDim
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        BarIcon {
                            visible: Net.isLocked(row.modelData)
                            text: "\uf023"
                            color: Theme.fgMuted
                            font.pixelSize: Config.fontSize - 3
                        }
                        BarText {
                            Layout.fillWidth: true
                            text: row.modelData.name || "(hidden network)"
                            font.bold: row.modelData.connected || row.selected
                            elide: Text.ElideRight
                        }
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: root.meta(row.modelData)
                        color: row.modelData.connected ? Theme.green : Theme.fgMuted
                        font.pixelSize: Config.fontSize - 3
                        elide: Text.ElideRight
                    }
                }

                BarIcon {
                    visible: row.modelData.connected
                    text: "\uf00c"
                    color: Theme.accent
                    font.pixelSize: Config.fontSize - 1
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: row.modelData.connected ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: root.activate(row.modelData)
            }
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: Net.wifiDevice !== null && Net.wifiOn
            && root.networks.length === 0 && !root.promptOpen
        text: Net.scanning ? "Scanning for networks…" : "No networks found"
        color: Theme.fgMuted
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }
    BarText {
        Layout.fillWidth: true
        visible: Net.wifiDevice !== null && Net.wifiOn
            && root.networks.length === 0 && !Net.scanning
        text: "Press Scan to look for networks"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
    }

    // ── advanced fallback ──
    MenuRow {
        glyph: "\uf120"
        label: "Advanced"
        detail: "nmtui"
        onClicked: {
            root.closeRequested();
            advancedTimer.restart();
        }
    }

    BarText {
        Layout.fillWidth: true
        text: "↑↓ select  ·  Enter connect  ·  R rescan  ·  Esc back"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
}
