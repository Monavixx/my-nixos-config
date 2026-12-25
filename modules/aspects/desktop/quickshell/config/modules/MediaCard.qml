import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.core
import qs.components

Rectangle {
    id: root

    property bool active: false       // popup open → keep the position ticking
    property string pickedPlayerId: ""   // explicit choice from the player picker
    property bool pickerOpen: false

    readonly property var allPlayers: Mpris.players.values
    // playerctld only mirrors the active player under another MPRIS name
    readonly property var players: {
        const direct = allPlayers.filter(p => p.dbusName !== "org.mpris.MediaPlayer2.playerctld");
        return direct.length > 0 ? direct : allPlayers;
    }
    // Keep an explicit pick while it exists; otherwise prefer the playing player, else the first
    readonly property var player: {
        if (pickedPlayerId !== "") {
            const picked = players.find(p => p.dbusName === pickedPlayerId);
            if (picked)
                return picked;
        }
        return players.find(p => p.isPlaying) || players[0] || null;
    }
    readonly property bool canGoPrevious: player !== null && player.canControl && player.canGoPrevious
    readonly property bool canTogglePlaying: player !== null && player.canControl && player.canTogglePlaying
    readonly property bool canGoNext: player !== null && player.canControl && player.canGoNext
    readonly property bool hasLength: player !== null && player.lengthSupported && player.length > 0
    readonly property bool hasPosition: player !== null && player.positionSupported
    readonly property bool canSeek: player !== null && player.canControl && player.canSeek
        && hasLength && hasPosition
    readonly property real elapsed: {
        if (!hasPosition)
            return 0;
        const pos = Math.max(0, Number(player.position) || 0);
        return hasLength ? Math.min(pos, player.length) : pos;
    }
    readonly property bool showTimes: player !== null && (hasPosition || hasLength)
    readonly property string elapsedLabel: hasPosition ? formatTime(elapsed) : "--:--"
    readonly property string totalLabel: hasLength ? formatTime(player.length) : "--:--"

    // File name without folders or extension, from the xesam:url metadata
    function fileName(p) {
        const url = p.metadata ? p.metadata["xesam:url"] : "";
        if (!url)
            return "";
        try {
            return decodeURIComponent(String(url)).split("/").pop().replace(/\.[^.]+$/, "");
        } catch (e) {
            return "";
        }
    }
    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        const ss = s < 10 ? "0" + s : String(s);
        if (h > 0)
            return h + ":" + (m < 10 ? "0" + m : String(m)) + ":" + ss;
        return m + ":" + ss;
    }
    function choosePlayer(p) {
        pickedPlayerId = p && p.dbusName ? p.dbusName : "";
        pickerOpen = false;
    }

    onActiveChanged: {
        if (active) {
            if (player)
                player.positionChanged();
        } else {
            pickerOpen = false;
        }
    }
    onPlayersChanged: {
        if (pickedPlayerId !== "" && !players.some(p => p.dbusName === pickedPlayerId))
            pickedPlayerId = "";
        if (players.length === 0)
            pickerOpen = false;
    }

    // "Artist - Title", then file name, then the player name
    readonly property string display: {
        if (!player)
            return "";
        const t = player.trackTitle;
        const a = player.trackArtist;
        if (t && a)
            return a + " - " + t;
        return t || a || fileName(player) || player.identity;
    }

    visible: player !== null
    Layout.fillWidth: true
    implicitHeight: content.implicitHeight + 24
    radius: 16
    color: Theme.capsule
    border.width: 1
    border.color: Theme.capsuleBorder

    // MPRIS position doesn't update itself
    Timer {
        running: root.active && root.player !== null && root.player.isPlaying
        interval: 1000
        repeat: true
        onTriggered: if (root.player)
            root.player.positionChanged()
    }

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 10

        RowLayout {
            spacing: 12

            ClippingRectangle {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                radius: 12
                color: Theme.surface0

                Image {
                    id: art
                    anchors.fill: parent
                    source: root.player ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                BarIcon {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: "\uf001"
                    color: Theme.fgMuted
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                BarText {
                    Layout.fillWidth: true
                    text: root.display
                    font.bold: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                // Player picker: current player, expands the list below the card header
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    radius: 8
                    color: pickerMouse.containsMouse || root.pickerOpen ? Theme.hover : "transparent"
                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 4
                            rightMargin: 4
                        }
                        spacing: 4

                        BarText {
                            Layout.fillWidth: true
                            text: root.player ? (root.player.identity || "Unknown player") : ""
                            color: pickerMouse.containsMouse || root.pickerOpen ? Theme.fg : Theme.fgMuted
                            font.pixelSize: Config.fontSize - 2
                            elide: Text.ElideRight
                        }
                        BarIcon {
                            text: root.pickerOpen ? "\uf077" : "\uf078"
                            color: Theme.fgMuted
                            font.pixelSize: Config.fontSize - 5
                        }
                    }

                    MouseArea {
                        id: pickerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickerOpen = !root.pickerOpen
                    }
                }

                RowLayout {
                    spacing: 2
                    BarButton {
                        horizontalPadding: 9
                        enabled: root.canGoPrevious
                        opacity: enabled ? 1 : 0.4
                        onClicked: if (root.player && root.canGoPrevious)
                            root.player.previous()
                        BarIcon {
                            text: "\uf048"
                        }
                    }
                    BarButton {
                        horizontalPadding: 11
                        enabled: root.canTogglePlaying
                        opacity: enabled ? 1 : 0.4
                        onClicked: if (root.player && root.canTogglePlaying)
                            root.player.togglePlaying()
                        BarIcon {
                            text: root.player && root.player.isPlaying ? "\uf04c" : "\uf04b"
                            color: Theme.accent
                        }
                    }
                    BarButton {
                        horizontalPadding: 9
                        enabled: root.canGoNext
                        opacity: enabled ? 1 : 0.4
                        onClicked: if (root.player && root.canGoNext)
                            root.player.next()
                        BarIcon {
                            text: "\uf051"
                        }
                    }
                }
            }
        }

        // Player picker list: choose which MPRIS player the card controls
        Rectangle {
            visible: root.pickerOpen && root.players.length > 0
            Layout.fillWidth: true
            implicitHeight: playerList.implicitHeight + 12
            radius: 12
            color: Theme.capsule
            border.width: 1
            border.color: Theme.capsuleBorder

            Column {
                id: playerList
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 6
                }
                spacing: 2

                Repeater {
                    model: root.players

                    delegate: Rectangle {
                        id: playerRow
                        required property var modelData
                        readonly property bool current: root.player === modelData

                        width: playerList.width
                        height: 42
                        radius: 9
                        color: rowMouse.containsMouse ? Theme.hover
                            : playerRow.current ? Theme.pressed : "transparent"
                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 8
                                rightMargin: 8
                            }
                            spacing: 8

                            BarIcon {
                                Layout.preferredWidth: 18
                                horizontalAlignment: Text.AlignHCenter
                                text: "\uf001"
                                color: playerRow.current ? Theme.accent : Theme.fgDim
                                font.pixelSize: Config.fontSize
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                BarText {
                                    Layout.fillWidth: true
                                    text: playerRow.modelData.identity || "Unknown player"
                                    font.bold: playerRow.current
                                    elide: Text.ElideRight
                                }
                                BarText {
                                    Layout.fillWidth: true
                                    text: playerRow.modelData.isPlaying ? "Playing" : "Paused"
                                    color: playerRow.modelData.isPlaying ? Theme.green : Theme.fgMuted
                                    font.pixelSize: Config.fontSize - 4
                                    elide: Text.ElideRight
                                }
                            }

                            BarIcon {
                                visible: playerRow.current
                                text: "\uf00c"
                                color: Theme.accent
                                font.pixelSize: Config.fontSize - 2
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.choosePlayer(playerRow.modelData)
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: root.showTimes

            BarText {
                Layout.preferredWidth: 44
                text: root.elapsedLabel
                color: Theme.fgMuted
                font.pixelSize: Config.fontSize - 3
            }
            GlassSlider {
                Layout.fillWidth: true
                visible: root.hasLength
                enabled: root.canSeek
                opacity: enabled ? 1 : 0.5
                value: root.hasLength ? root.elapsed / root.player.length : 0
                onMoved: v => {
                    if (root.canSeek)
                        root.player.position = v * root.player.length;
                }
            }
            Item {
                Layout.fillWidth: true
                visible: !root.hasLength
                implicitHeight: 1
            }
            BarText {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: root.totalLabel
                color: Theme.fgMuted
                font.pixelSize: Config.fontSize - 3
            }
        }
    }
}
