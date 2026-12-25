import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services

PopupPanel {
    id: root

    property string page: "main"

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

    contentWidth: 320
    contentHeight: pageHeight + 28
    windowHeight: maxPageHeight + 28

    onVisibleChanged: if (!visible) {
        page = "main";
    }

    escapeCloses: page === "main"
    onEscapePressed: if (page !== "main")
        page = "main";
    onPageChanged: if (page === "main")
        Qt.callLater(focusFrame);

    onKeyPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        if (page === "main")
            return;
        const kids = viewport.children;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].shown === true && kids[i].name === page) {
                kids[i].keyPressed(event);
                return;
            }
        }
    }

    Timer {
        id: mixerTimer
        interval: 150
        onTriggered: Quickshell.execDetached(Config.audioMixer)
    }

    Item {
        id: viewport
        width: parent.width
        height: root.pageHeight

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
                spacing: 10

                MenuRow {
                    glyph: "\uf028"
                    label: "Output"
                    detail: Audio.outputName
                    onClicked: root.page = "output"
                }
                MenuRow {
                    glyph: "\uf1de"
                    label: "Audio mixer"
                    detail: {
                        const cmd = Config.audioMixer;
                        if (!cmd || cmd.length === 0)
                            return "";
                        return String(cmd[cmd.length - 1]).split("/").pop();
                    }
                    onClicked: {
                        root.open = false;
                        mixerTimer.restart();
                    }
                }
            }
        }

        OutputPage {
            id: outputPage
            current: root.page
            onBack: root.page = "main"
        }
    }
}
