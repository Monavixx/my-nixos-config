import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services

PopupPanel {
    id: root

    // Router state: "main" or a submenu name
    property string page: "main"
    property string hint: ""

    // Height of the page being shown / of the tallest page (the window is sized
    // for the tallest one so the frame can animate between heights smoothly)
    readonly property real pageHeight: {
        const kids = viewport.children;
        for (let i = 0; i < kids.length; i++)
            if (kids[i].shown === true)
                return kids[i].implicitHeight;
        return 0;
    }
    readonly property real maxPageHeight: {
        let m = 0;
        const kids = viewport.children;
        for (let i = 0; i < kids.length; i++)
            if (kids[i].shown !== undefined)
                m = Math.max(m, kids[i].implicitHeight);
        return m;
    }

    contentWidth: 340
    contentHeight: pageHeight + 28
    windowHeight: maxPageHeight + 28

    // Open the panel straight onto a subpage (used by the bar network and
    // Bluetooth widgets).
    function openPage(name) {
        page = name;
        open = true;
    }

    onOpenChanged: {
        SystemStats.active = open;
        Timers.active = open;
        if (open) {
            Wallpaper.refreshState();
            Tasks.refresh();
            Timers.refresh();
            Shaders.refreshState();
        }
    }
    // Start on the main page next time (changes while hidden, so nobody sees it)
    onVisibleChanged: if (!visible) {
        page = "main";
    }

    onKeyPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        const kids = viewport.children;

        if (page !== "main") {
            for (let i = 0; i < kids.length; i++) {
                if (kids[i].shown === true && kids[i].name === page) {
                    kids[i].keyPressed(event);
                    return;
                }
            }
            return;
        }

        for (let i = 0; i < kids.length; i++) {
            const k = kids[i].key;
            if (k && event.key === k.toUpperCase().charCodeAt(0)) {
                page = kids[i].name;
                event.accepted = true;
                return;
            }
        }
    }

    // After returning from a submenu, make sure Escape and the letter keys work again
    onPageChanged: if (page === "main") {
        Qt.callLater(focusFrame);
    }

    escapeCloses: page === "main"
    onEscapePressed: if (page !== "main") {
        const kids = viewport.children;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].shown === true && kids[i].handleEscape && kids[i].handleEscape())
                return;
        }
        page = "main";
    }

    component StatRing: ColumnLayout {
        id: sr
        property real value: 0
        property color tint: Theme.accent
        property string center: ""
        property string label: ""
        property string detail: ""

        Layout.fillWidth: true
        spacing: 3

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 58
            Layout.preferredHeight: 58
            Ring {
                anchors.fill: parent
                value: sr.value
                tint: sr.tint
            }
            BarText {
                anchors.centerIn: parent
                text: sr.center
                font.pixelSize: Config.fontSize - 2
                font.bold: true
            }
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: sr.label
            font.pixelSize: Config.fontSize - 1
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: sr.detail
            color: Theme.fgMuted
            font.pixelSize: Config.fontSize - 3
        }
    }

    // All pages live here and slide horizontally
    Item {
        id: viewport
        width: parent.width
        height: root.pageHeight

        // ── main page ──
        Item {
            id: mainPage
            readonly property bool shown: root.page === "main"

            width: parent.width
            height: implicitHeight
            implicitHeight: mainCol.implicitHeight
            x: shown ? 0 : -(width + 24)
            opacity: shown ? 1 : 0
            visible: opacity > 0.01
            enabled: shown

            Behavior on x {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }

            ColumnLayout {
                id: mainCol
                width: parent.width
                spacing: 12

                MediaCard {
                    active: root.open
                }

                // ── output volume ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    BarButton {
                        horizontalPadding: 8
                        onClicked: Audio.toggleMute()
                        BarIcon {
                            Layout.preferredWidth: 20
                            horizontalAlignment: Text.AlignHCenter
                            text: Audio.muted || Audio.volume < 0.01 ? "\uf026" : Audio.volume < 0.5 ? "\uf027" : "\uf028"
                            color: Audio.muted ? Theme.fgMuted : Theme.fg
                        }
                    }
                    GlassSlider {
                        Layout.fillWidth: true
                        value: Audio.volume
                        tint: Audio.muted ? Theme.fgMuted : Theme.accent
                        onMoved: v => Audio.setVolume(v)
                    }
                    BarText {
                        Layout.preferredWidth: 38
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(Audio.volume * 100) + "%"
                        color: Theme.fgDim
                    }
                }

                // ── microphone ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    opacity: Audio.micAvailable ? 1 : 0.45

                    BarButton {
                        horizontalPadding: 8
                        enabled: Audio.micAvailable
                        onClicked: Audio.toggleMicMute()
                        BarIcon {
                            Layout.preferredWidth: 20
                            horizontalAlignment: Text.AlignHCenter
                            text: Audio.micMuted || Audio.micVolume < 0.01 ? "\uf131" : "\uf130"
                            color: Audio.micMuted ? Theme.fgMuted : Theme.fg
                        }
                    }
                    GlassSlider {
                        Layout.fillWidth: true
                        enabled: Audio.micAvailable
                        value: Audio.micVolume
                        tint: Audio.micMuted ? Theme.fgMuted : Theme.accent
                        onMoved: v => Audio.setMicVolume(v)
                    }
                    BarText {
                        Layout.preferredWidth: 38
                        horizontalAlignment: Text.AlignRight
                        text: Audio.micAvailable ? Math.round(Audio.micVolume * 100) + "%" : "--"
                        color: Theme.fgDim
                    }
                }

                // ── quick toggles ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    QuickTile {
                        glyph: "\uf1eb"
                        label: "Wi-Fi"
                        on: Net.wifiOn
                        details: true
                        onClicked: Net.toggleWifi()
                        onDetailsClicked: root.page = "wifi"
                    }
                    QuickTile {
                        glyph: "\uf293"
                        label: "Bluetooth"
                        on: Bt.powered
                        onColor: Theme.blue
                        details: true
                        onClicked: Bt.togglePowered()
                        onDetailsClicked: root.page = "bluetooth"
                    }
                    QuickTile {
                        glyph: "\uf1f6"
                        label: "DND"
                        on: Notifs.dnd
                        onColor: Theme.mauve
                        onClicked: Notifs.dnd = !Notifs.dnd
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    CircleButton {
                        glyph: "\uf03e"
                        label: "Wallpaper"
                        key: wallpaperPage.key
                        badge: Wallpaper.timerActive
                        onClicked: root.page = "wallpaper"
                        onHoveredChanged: root.hint = hovered ? hintText : ""
                    }
                    CircleButton {
                        glyph: "\uf0ae"
                        label: "Tasks"
                        key: tasksPage.key
                        badge: Tasks.overdue > 0
                        badgeColor: Theme.red
                        onClicked: root.page = "tasks"
                        onHoveredChanged: root.hint = hovered ? hintText : ""
                    }
                    CircleButton {
                        glyph: "\uf0f3"
                        label: "Notifications"
                        key: notificationsPage.key
                        badge: Notifs.unread > 0
                        badgeColor: Theme.peach
                        onClicked: root.page = "notifications"
                        onHoveredChanged: root.hint = hovered ? hintText : ""
                    }
                    CircleButton {
                        glyph: "\uf017"
                        label: "Timers"
                        key: timersPage.key
                        badge: Timers.count > 0
                        badgeColor: Theme.accent
                        onClicked: root.page = "timers"
                        onHoveredChanged: root.hint = hovered ? hintText : ""
                    }
                    CircleButton {
                        glyph: "\uf1fc"
                        label: "Shaders"
                        key: shadersPage.key
                        badge: Shaders.current !== ""
                        badgeColor: Theme.mauve
                        onClicked: root.page = "shaders"
                        onHoveredChanged: root.hint = hovered ? hintText : ""
                    }

                    BarText {
                        Layout.fillWidth: true
                        text: root.hint
                        color: Theme.fgMuted
                        font.pixelSize: Config.fontSize - 1
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.capsuleBorder
                }

                // ── system stats ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    StatRing {
                        value: SystemStats.cpu
                        tint: Theme.blue
                        center: Math.round(SystemStats.cpu * 100) + "%"
                        label: "CPU"
                    }
                    StatRing {
                        value: SystemStats.memUsed / SystemStats.memTotal
                        tint: Theme.mauve
                        center: Math.round(SystemStats.memUsed / SystemStats.memTotal * 100) + "%"
                        label: "RAM"
                        detail: SystemStats.memUsed.toFixed(1) + "/" + SystemStats.memTotal.toFixed(0) + "G"
                    }
                    StatRing {
                        value: SystemStats.temp / 100
                        tint: SystemStats.temp >= 80 ? Theme.red : SystemStats.temp >= 60 ? Theme.yellow : Theme.green
                        center: SystemStats.temp < 0 ? "--" : Math.round(SystemStats.temp) + "°"
                        label: "Temp"
                    }
                    StatRing {
                        value: SystemStats.diskUsed / SystemStats.diskTotal
                        tint: Theme.teal
                        center: Math.round(SystemStats.diskUsed / SystemStats.diskTotal * 100) + "%"
                        label: "Disk"
                        detail: SystemStats.diskUsed.toFixed(0) + "/" + SystemStats.diskTotal.toFixed(0) + "G"
                    }
                    StatRing {
                        visible: Battery.healthSupported
                        value: Battery.health / 100
                        tint: Battery.health >= 80 ? Theme.green : Battery.health >= 60 ? Theme.yellow : Theme.red
                        center: Battery.healthLabel
                        label: "Battery\nHealth"
                    }
                }
            }
        }

        // ── submenus (add new pages here) ──
        WallpaperPage {
            id: wallpaperPage
            key: "w"
            current: root.page
            onBack: root.page = "main"
        }
        TasksPage {
            id: tasksPage
            key: "t"
            current: root.page
            onBack: root.page = "main"
        }
        NotificationsPage {
            id: notificationsPage
            key: "n"
            current: root.page
            onBack: root.page = "main"
        }
        TimersPage {
            id: timersPage
            key: "a"
            current: root.page
            onBack: root.page = "main"
        }
        WifiPage {
            id: wifiPage
            key: "i"
            current: root.page
            onBack: root.page = "main"
            onFocusRequested: root.focusFrame()
            onCloseRequested: root.open = false
        }
        BluetoothPage {
            id: bluetoothPage
            key: "b"
            current: root.page
            onBack: root.page = "main"
        }
        ShadersPage {
            id: shadersPage
            key: "s"
            current: root.page
            onBack: root.page = "main"
        }
    }
}
