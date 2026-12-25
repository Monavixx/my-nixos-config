pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Shared BlueZ state for the bar widget and the Bluetooth page.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: !!adapter
    readonly property bool powered: adapter ? adapter.enabled === true : false
    readonly property bool blocked: adapter ? adapter.state === BluetoothAdapterState.Blocked : false
    readonly property bool discovering: adapter ? adapter.discovering === true : false

    // Connected devices first, then paired devices, then the rest by name.
    readonly property var devices: {
        if (!adapter || !adapter.devices)
            return [];
        const list = [];
        const all = adapter.devices.values;
        for (let i = 0; i < all.length; i++) {
            const device = all[i];
            if (device.blocked)
                continue;
            if (!device.name && !device.deviceName && !device.paired
                    && !device.bonded && !device.connected)
                continue;
            list.push(device);
        }
        const rank = d => d.connected ? 0 : (d.paired || d.bonded) ? 1 : 2;
        list.sort((a, b) => {
            const ra = rank(a);
            const rb = rank(b);
            if (ra !== rb)
                return ra - rb;
            return (a.name || a.deviceName || a.address || "")
                .toLowerCase().localeCompare((b.name || b.deviceName || b.address || "").toLowerCase());
        });
        return list;
    }

    readonly property int connectedCount: {
        const list = devices || [];
        let count = 0;
        for (let i = 0; i < list.length; i++)
            if (list[i].connected)
                count++;
        return count;
    }

    function togglePowered() {
        if (!adapter)
            return;
        if (!adapter.enabled && adapter.state === BluetoothAdapterState.Blocked)
            return;
        adapter.enabled = !adapter.enabled;
    }

    function setDiscovering(on) {
        if (!adapter || (!adapter.enabled && on))
            return;
        adapter.discovering = on;
    }

    function displayName(device) {
        if (!device)
            return "";
        return device.name || device.deviceName || device.address || "Unknown device";
    }

    function stateLabel(device) {
        if (!device)
            return "";
        if (device.pairing)
            return "Pairing…";
        if (device.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (device.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (device.connected)
            return "Connected";
        if (device.paired || device.bonded)
            return "Paired";
        return "Available";
    }

    function glyphFor(device) {
        const icon = device && device.icon ? device.icon : "";
        if (icon.indexOf("headset") >= 0 || icon.indexOf("headphone") >= 0 || icon.indexOf("audio") >= 0)
            return "\uf025";
        if (icon.indexOf("keyboard") >= 0)
            return "\uf11c";
        if (icon.indexOf("mouse") >= 0)
            return "\uf8cc";
        if (icon.indexOf("phone") >= 0)
            return "\uf10b";
        if (icon.indexOf("computer") >= 0)
            return "\uf108";
        if (icon.indexOf("game") >= 0 || icon.indexOf("joystick") >= 0)
            return "\uf11b";
        if (icon.indexOf("printer") >= 0)
            return "\uf02f";
        if (icon.indexOf("video") >= 0 || icon.indexOf("display") >= 0)
            return "\uf108";
        return "\uf293";
    }
}
