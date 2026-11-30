import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core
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
    implicitHeight: 116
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
        opacity: Lyrics.isPlaying && Lyrics.currentLine !== null ? 1 : 0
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

            Text {
                Layout.fillWidth: true
                text: Lyrics.lineIndex > 0 ? Lyrics.lines[Lyrics.lineIndex - 1].text : ""
                visible: text.length > 0
                horizontalAlignment: Text.AlignHCenter
                color: Theme.alpha(Theme.text, 0.62)
                font.family: Theme.fontFamily
                font.pixelSize: 16
                elide: Text.ElideRight
                opacity: 0.72
            }

            Text {
                id: currentLyric
                Layout.fillWidth: true
                text: Lyrics.currentLine ? Lyrics.currentLine.text : ""
                horizontalAlignment: Text.AlignHCenter
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 24
                font.bold: true
                elide: Text.ElideRight
                maximumLineCount: 2
                scale: 1
                Behavior on scale {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }
                Connections {
                    target: Lyrics
                    function onCurrentLineChanged() {
                        currentLyric.scale = 1.04;
                        scaleReset.restart();
                    }
                }
                Timer {
                    id: scaleReset
                    interval: Theme.animNormal
                    onTriggered: currentLyric.scale = 1
                }
            }

            Text {
                Layout.fillWidth: true
                text: Lyrics.lineIndex >= 0 && Lyrics.lineIndex + 1 < Lyrics.lines.length
                    ? Lyrics.lines[Lyrics.lineIndex + 1].text : ""
                visible: text.length > 0
                horizontalAlignment: Text.AlignHCenter
                color: Theme.alpha(Theme.text, 0.62)
                font.family: Theme.fontFamily
                font.pixelSize: 16
                elide: Text.ElideRight
                opacity: 0.72
            }
        }
    }
}
