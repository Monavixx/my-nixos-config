import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services

SubPage {
    id: root

    name: "shaders"
    title: "Screen Shaders"

    // "" is the "None" entry that disables the shader.
    property string selected: ""
    readonly property var options: [""].concat(Shaders.files)

    function moveSelection(delta) {
        const list = options;
        if (list.length === 0)
            return;
        let index = list.indexOf(selected);
        if (index < 0)
            index = delta > 0 ? 0 : list.length - 1;
        else
            index = Math.max(0, Math.min(list.length - 1, index + delta));
        selected = list[index];
        shaderList.positionViewAtIndex(index, ListView.Contain);
    }

    function activate(path) {
        if (path === undefined)
            return;
        selected = path;
        Shaders.set(path);
    }

    onShownChanged: if (shown) {
        selected = Shaders.current;
        Shaders.reload();
    }

    Connections {
        target: Shaders
        function onCurrentChanged() {
            if (root.shown)
                root.selected = Shaders.current;
        }
    }

    onKeyPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        switch (event.key) {
        case Qt.Key_Up:
            moveSelection(-1);
            break;
        case Qt.Key_Down:
            moveSelection(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            activate(selected);
            break;
        case Qt.Key_R:
            Shaders.reload();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    BarText {
        Layout.fillWidth: true
        text: Shaders.error !== "" ? Shaders.error
            : Shaders.current === "" ? "No shader active"
            : "Active: " + Shaders.displayName(Shaders.current)
        color: Shaders.error !== "" ? Theme.red
            : Shaders.current === "" ? Theme.fgMuted : Theme.accent
        font.pixelSize: Config.fontSize - 2
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }

    ListView {
        id: shaderList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 260)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            values: root.options
        }

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool isNone: row.modelData === ""
            readonly property bool selected: root.selected === row.modelData
            readonly property bool active: Shaders.current === row.modelData

            width: shaderList.width
            height: 52
            radius: 12
            color: row.selected ? Theme.pressed : rowHover.hovered ? Theme.hover : "transparent"
            Behavior on color {
                ColorAnimation { duration: Theme.animFast }
            }

            HoverHandler { id: rowHover }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.PointingHandCursor
                onClicked: root.activate(row.modelData)
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: 10
                    rightMargin: 10
                }
                spacing: 10

                BarIcon {
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: row.isNone ? "\uf05e" : "\uf1fc"
                    color: row.active ? Theme.accent : Theme.fgDim
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    BarText {
                        Layout.fillWidth: true
                        text: row.isNone ? "None" : Shaders.displayName(row.modelData)
                        font.bold: row.active || row.selected
                        elide: Text.ElideRight
                    }
                    BarText {
                        Layout.fillWidth: true
                        text: row.isNone ? "Disable the screen shader"
                            : row.active ? "Active · " + row.modelData.split("/").pop()
                            : row.modelData.split("/").pop()
                        color: row.active ? Theme.green : Theme.fgMuted
                        font.pixelSize: Config.fontSize - 3
                        elide: Text.ElideRight
                    }
                }

                BarIcon {
                    visible: row.active
                    text: "\uf00c"
                    color: Theme.accent
                    font.pixelSize: Config.fontSize - 1
                }
            }
        }
    }

    BarText {
        Layout.fillWidth: true
        visible: !Shaders.scanning && Shaders.files.length === 0
        text: "No shaders found in " + Config.shaderDir
        color: Theme.fgMuted
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
    }

    BarText {
        Layout.fillWidth: true
        text: "↑↓ select  ·  Enter apply  ·  R refresh  ·  Esc back"
        color: Theme.fgMuted
        font.pixelSize: Config.fontSize - 3
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }
}
