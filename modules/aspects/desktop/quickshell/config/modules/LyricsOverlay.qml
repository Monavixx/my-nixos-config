import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    anchors {
        bottom: true
        left: true
        right: true
    }
    margins {
        bottom: 72
    }
    implicitHeight: 140
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.namespace: "qs-lyrics"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        width: 0
        height: 0
    }

    Item {
        anchors.fill: parent
        opacity: Lyrics.isPlaying
            && Lyrics.currentLine !== null
            && !WorkspaceState.hasWindows(root.screen)
            ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 450
                easing.type: Easing.InOutCubic
            }
        }

        ColumnLayout {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
            }
            width: Math.min(parent.width - 48, 760)
            spacing: 5

            LyricLine {
                Layout.fillWidth: true
                lyric: Lyrics.lineIndex > 0 ? Lyrics.lines[Lyrics.lineIndex - 1].text : ""
            }

            LyricLine {
                Layout.fillWidth: true
                lyric: Lyrics.currentLine ? Lyrics.currentLine.text : ""
                activeLine: true
            }

            LyricLine {
                Layout.fillWidth: true
                lyric: Lyrics.lineIndex >= 0 && Lyrics.lineIndex + 1 < Lyrics.lines.length
                    ? Lyrics.lines[Lyrics.lineIndex + 1].text : ""
            }
        }
    }
}
