import QtQuick
import qs.core

Text {
    id: root

    property string lyric: ""
    property string shownText: ""
    property bool activeLine: false
    readonly property real targetOpacity: lyric.length > 0 ? (activeLine ? 1 : 0.62) : 0

    text: shownText
    visible: lyric.length > 0 || shownText.length > 0 || opacity > 0
    opacity: 0
    scale: 1
    transform: Translate {
        id: lineOffset
    }
    horizontalAlignment: Text.AlignHCenter
    color: activeLine ? Theme.text : Theme.alpha(Theme.text, 0.7)
    style: Text.Outline
    styleColor: Theme.alpha("#000000", activeLine ? 0.96 : 0.72)
    font.family: "FantasqueSansM Nerd Font Mono"
    font.pixelSize: activeLine ? 48 : 20
    font.bold: activeLine
    font.letterSpacing: activeLine ? 0.8 : 0
    wrapMode: activeLine ? Text.Wrap : Text.NoWrap
    maximumLineCount: activeLine ? 2 : 1
    elide: Text.ElideRight

    function updateLyric() {
        if (lyric === shownText)
            return;

        if (shownText.length === 0) {
            shownText = lyric;
            opacity = 0;
            lineOffset.y = activeLine ? 18 : 5;
            scale = activeLine ? 0.88 : 1;
            enterAnimation.restart();
        } else {
            changeAnimation.restart();
        }
    }

    onLyricChanged: updateLyric()
    Component.onCompleted: updateLyric()

    ParallelAnimation {
        id: enterAnimation
        NumberAnimation {
            target: root
            property: "opacity"
            to: root.targetOpacity
            duration: root.activeLine ? 420 : 260
            easing.type: root.activeLine ? Easing.OutCubic : Easing.OutQuad
        }
        NumberAnimation {
            target: lineOffset
            property: "y"
            to: 0
            duration: root.activeLine ? 480 : 240
            easing.type: root.activeLine ? Easing.OutBack : Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "scale"
            to: 1
            duration: root.activeLine ? 480 : 240
            easing.type: Easing.OutBack
        }
    }

    SequentialAnimation {
        id: changeAnimation

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: root.activeLine ? 140 : 110
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: lineOffset
                property: "y"
                to: root.activeLine ? -12 : -4
                duration: root.activeLine ? 180 : 130
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: root
                property: "scale"
                to: root.activeLine ? 0.94 : 1
                duration: 150
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                root.shownText = root.lyric;
                lineOffset.y = root.activeLine ? 18 : 5;
                root.scale = root.activeLine ? 0.88 : 1;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: root.targetOpacity
                duration: root.activeLine ? 420 : 260
                easing.type: root.activeLine ? Easing.OutCubic : Easing.OutQuad
            }
            NumberAnimation {
                target: lineOffset
                property: "y"
                to: 0
                duration: root.activeLine ? 480 : 240
                easing.type: root.activeLine ? Easing.OutBack : Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "scale"
                to: 1
                duration: root.activeLine ? 480 : 240
                easing.type: Easing.OutBack
            }
        }
    }
}
