pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Shared NetworkManager state for the bar widget and the Wi-Fi page.
// Quickshell.Networking talks to NetworkManager over D-Bus, so no
// nmcli processes or parsers are needed.
Singleton {
    id: root

    readonly property var wifiDevice: {
        const all = Networking.devices.values;
        let first = null;
        for (let i = 0; i < all.length; i++) {
            if (all[i].type !== DeviceType.Wifi)
                continue;
            if (all[i].connected)
                return all[i];
            if (!first)
                first = all[i];
        }
        return first;
    }

    readonly property var wiredDevice: {
        const all = Networking.devices.values;
        let first = null;
        for (let i = 0; i < all.length; i++) {
            if (all[i].type !== DeviceType.Wired)
                continue;
            if (all[i].connected)
                return all[i];
            if (!first)
                first = all[i];
        }
        return first;
    }

    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property bool wifiHardwareOn: Networking.wifiHardwareEnabled
    readonly property bool scanning: wifiDevice ? wifiDevice.scannerEnabled : false
    readonly property bool wifiConnected: wifiDevice ? wifiDevice.connected : false
    readonly property bool wiredConnected: wiredDevice ? wiredDevice.connected : false
    readonly property string wiredName: wiredDevice && wiredDevice.network ? wiredDevice.network.name : ""

    readonly property var activeWifi: {
        if (!wifiDevice)
            return null;
        const list = wifiDevice.networks.values;
        for (let i = 0; i < list.length; i++)
            if (list[i].connected)
                return list[i];
        return null;
    }

    // Connected first, then strongest signal, then name.
    readonly property var networks: {
        if (!wifiDevice)
            return [];
        const list = Array.from(wifiDevice.networks.values);
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.signalStrength !== b.signalStrength)
                return b.signalStrength - a.signalStrength;
            return (a.name || "").localeCompare(b.name || "");
        });
        return list;
    }

    function toggleWifi() {
        if (wifiDevice)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Scanning only makes sense while the radio is on and not rfkill-blocked.
    function setScanning(on) {
        if (wifiDevice)
            wifiDevice.scannerEnabled = on && Networking.wifiEnabled && Networking.wifiHardwareEnabled;
    }

    function isOpen(network) {
        return !!network && (network.security === WifiSecurityType.Open
            || network.security === WifiSecurityType.Owe);
    }

    function isLocked(network) {
        return !!network && !root.isOpen(network);
    }

    function usesPsk(network) {
        if (!network)
            return false;
        return network.security === WifiSecurityType.WpaPsk
            || network.security === WifiSecurityType.Wpa2Psk
            || network.security === WifiSecurityType.Sae;
    }

    function securityLabel(network) {
        if (!network)
            return "";
        switch (network.security) {
        case WifiSecurityType.Open:
            return "Open";
        case WifiSecurityType.Owe:
            return "OWE";
        case WifiSecurityType.WpaPsk:
            return "WPA";
        case WifiSecurityType.Wpa2Psk:
            return "WPA2";
        case WifiSecurityType.Sae:
            return "WPA3";
        case WifiSecurityType.WpaEap:
            return "WPA Enterprise";
        case WifiSecurityType.Wpa2Eap:
            return "WPA2 Enterprise";
        case WifiSecurityType.Wpa3SuiteB192:
            return "WPA3 Suite B";
        case WifiSecurityType.StaticWep:
            return "WEP";
        case WifiSecurityType.DynamicWep:
            return "Dynamic WEP";
        case WifiSecurityType.Leap:
            return "LEAP";
        default:
            return "Unknown security";
        }
    }

    function failureLabel(reason) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return "Password required";
        case ConnectionFailReason.WifiClientDisconnected:
            return "Wi-Fi client disconnected";
        case ConnectionFailReason.WifiClientFailed:
            return "Wi-Fi authentication failed";
        case ConnectionFailReason.WifiAuthTimeout:
            return "Authentication timed out";
        case ConnectionFailReason.WifiNetworkLost:
            return "The network disappeared";
        default:
            return "Connection failed";
        }
    }
}
