import QtQuick
import qs.core

// A single lyric line sized to the space it is given. The largest font size
// that fits is used; if even the minimum size does not fit, the line is hidden.
// Line changes and mode switches fade/slide, and font size changes animate.
Item {
    id: root

    property string lyric: ""
    property string shownLyric: ""
    property int fittedPixelSize: 0
    property int shownPixelSize: Config.lyricsBarMinFontSize

    readonly property int minPixelSize: Config.lyricsBarMinFontSize
    readonly property int maxPixelSize: Config.lyricsBarMaxFontSize

    visible: opacity > 0
    opacity: 0
    clip: true
    implicitHeight: Config.barHeight

    Behavior on shownPixelSize {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    TextMetrics {
        id: metrics
        font.family: Theme.fontFamily
        font.pixelSize: root.maxPixelSize
    }

    function updateFittedSize() {
        if (lyric.length === 0 || width <= 0 || maxPixelSize < minPixelSize) {
            fittedPixelSize = 0;
        } else {
            metrics.text = lyric;
            fittedPixelSize = 0;
            for (let size = maxPixelSize; size >= minPixelSize; --size) {
                metrics.font.pixelSize = size;
                if (metrics.width <= width) {
                    fittedPixelSize = size;
                    break;
                }
            }
        }
        updateLyric();
    }

    function updateLyric() {
        const canShow = lyric.length > 0 && fittedPixelSize > 0;

        if (!canShow) {
            enterAnimation.stop();
            changeAnimation.stop();
            if (opacity > 0 && !exitAnimation.running) {
                exitAnimation.restart();
            } else if (opacity <= 0 && !exitAnimation.running) {
                shownLyric = "";
            }
            return;
        }

        if (shownLyric === lyric) {
            changeAnimation.stop();
            exitAnimation.stop();
            shownPixelSize = fittedPixelSize;
            if (opacity < 1 && !enterAnimation.running)
                enterAnimation.restart();
            return;
        }

        if (opacity <= 0) {
            enterAnimation.stop();
            changeAnimation.stop();
            exitAnimation.stop();
            shownLyric = lyric;
            shownPixelSize = fittedPixelSize;
            lineOffset.y = 6;
            opacity = 0;
            enterAnimation.restart();
        } else {
            enterAnimation.stop();
            exitAnimation.stop();
            changeAnimation.restart();
        }
    }

    onLyricChanged: updateFittedSize()
    onWidthChanged: updateFittedSize()
    onMinPixelSizeChanged: updateFittedSize()
    onMaxPixelSizeChanged: updateFittedSize()
    Component.onCompleted: updateFittedSize()

    ParallelAnimation {
        id: enterAnimation

        NumberAnimation {
            target: root
            property: "opacity"
            to: 1
            duration: Theme.animNormal
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: lineOffset
            property: "y"
            to: 0
            duration: Theme.animNormal + 20
            easing.type: Easing.OutCubic
        }
    }

    SequentialAnimation {
        id: changeAnimation

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: 110
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: lineOffset
                property: "y"
                to: -4
                duration: 120
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                root.shownLyric = root.lyric;
                root.shownPixelSize = root.fittedPixelSize;
                lineOffset.y = 6;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 1
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: lineOffset
                property: "y"
                to: 0
                duration: Theme.animNormal + 20
                easing.type: Easing.OutCubic
            }
        }
    }

    SequentialAnimation {
        id: exitAnimation

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: 140
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: lineOffset
                property: "y"
                to: -4
                duration: 140
                easing.type: Easing.InCubic
            }
        }
        ScriptAction {
            script: {
                root.shownLyric = "";
            }
        }
    }

    Text {
        anchors.fill: parent
        text: root.shownLyric
        font.family: Theme.fontFamily
        font.pixelSize: root.shownPixelSize
        color: Theme.fg
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.NoWrap
        elide: Text.ElideNone
        transform: Translate {
            id: lineOffset
        }
    }
}
