pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Per-screen workspace state shared by widgets that behave differently on
// occupied and empty workspaces.
Singleton {
    id: root

    function hasWindows(screen) {
        if (!screen)
            return false;
        const monitor = Hyprland.monitorFor(screen);
        const workspace = monitor ? monitor.activeWorkspace : null;
        return workspace !== null && workspace.toplevels.values.length > 0;
    }
}
