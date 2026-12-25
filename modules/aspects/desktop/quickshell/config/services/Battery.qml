pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Shared UPower state for the bar battery widget and the control center.
Singleton {
    id: root

    // The display device is an aggregate and does not expose battery health.
    readonly property var battery: {
        const all = UPower.devices.values;
        let fallback = null;
        for (let i = 0; i < all.length; i++) {
            const device = all[i];
            if (!device.isPresent || device.type !== UPowerDeviceType.Battery)
                continue;
            if (device.isLaptopBattery)
                return device;
            if (!fallback)
                fallback = device;
        }
        return fallback;
    }

    readonly property var display: UPower.displayDevice
    readonly property var statusDevice: display && display.ready && display.isPresent
        ? display : battery

    readonly property bool present: !!battery && battery.isPresent
    readonly property real percentage: statusDevice ? statusDevice.percentage : 0   // 0..1
    readonly property int state: statusDevice ? statusDevice.state : UPowerDeviceState.Unknown
    readonly property bool charging: state === UPowerDeviceState.Charging
        || state === UPowerDeviceState.PendingCharge
        || state === UPowerDeviceState.FullyCharged
    readonly property real timeToEmpty: statusDevice ? statusDevice.timeToEmpty : 0 // seconds
    readonly property real timeToFull: statusDevice ? statusDevice.timeToFull : 0
    readonly property real energy: statusDevice ? statusDevice.energy : 0
    readonly property real energyCapacity: statusDevice ? statusDevice.energyCapacity : 0
    readonly property string model: battery && battery.model ? battery.model : ""
    readonly property bool healthSupported: !!battery && battery.healthSupported
        && battery.healthPercentage > 0
    readonly property real health: battery ? battery.healthPercentage : 0          // 0..100

    readonly property string glyph: percentage > 0.875 ? "\uf240"
        : percentage > 0.625 ? "\uf241"
        : percentage > 0.375 ? "\uf242"
        : percentage > 0.125 ? "\uf243" : "\uf244"

    readonly property string stateLabel: {
        switch (root.state) {
        case UPowerDeviceState.Charging:
            return "Charging";
        case UPowerDeviceState.Discharging:
            return "Discharging";
        case UPowerDeviceState.Empty:
            return "Empty";
        case UPowerDeviceState.FullyCharged:
            return "Fully charged";
        case UPowerDeviceState.PendingCharge:
            return "Pending charge";
        case UPowerDeviceState.PendingDischarge:
            return "Pending discharge";
        default:
            return "Unknown";
        }
    }

    readonly property string timeToEmptyLabel: root.present && root.timeToEmpty > 0
        ? root.formatDuration(root.timeToEmpty) : "—"
    readonly property string timeToFullLabel: root.present && root.timeToFull > 0
        ? root.formatDuration(root.timeToFull) : "—"
    readonly property string healthLabel: root.healthSupported
        ? Math.round(root.health) + "%" : "Not supported"
    readonly property string energyLabel: root.present && root.energyCapacity > 0
        ? root.energy.toFixed(1) + " / " + root.energyCapacity.toFixed(1) + " Wh" : "—"

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const total = Math.max(1, Math.round(seconds / 60));
        const hours = Math.floor(total / 60);
        const minutes = total % 60;
        return hours > 0
            ? hours + "h " + (minutes < 10 ? "0" : "") + minutes + "m"
            : minutes + "m";
    }
}
