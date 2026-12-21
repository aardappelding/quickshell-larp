import QtQuick
import qs.config
import qs.services

// Pill-shaped button that opens a list of options.
// model: [{ key, label }]. The list is drawn on top of the whole window,
// so it is never clipped by the layout it sits in.
Rectangle {
    id: root
    property var model: []
    property string currentKey: ""
    property string icon: ""
    property string text: {
        const found = root.model.find(o => o.key === root.currentKey);
        return found ? found.label : root.currentKey;
    }
    property bool open: false
    property real maxTextWidth: 260
    signal selected(string key)

    implicitHeight: 30
    implicitWidth: row.implicitWidth + 22
    radius: height / 2
    color: Theme.surfaceHigh
    border.color: (mouse.containsMouse || root.open) ? Theme.primary : "transparent"
    border.width: 1

    onVisibleChanged: if (!visible) open = false
    Connections {
        target: Popups
        function onCurrentChanged() { root.open = false }
    }

    function toggle() {
        if (open) { open = false; return; }
        let widest = 0;
        for (const o of root.model) { metrics.text = o.label; widest = Math.max(widest, metrics.advanceWidth); }
        menu.width = Math.max(root.width, widest + 36 + 12);
        const host = overlay.parent;
        const below = root.mapToItem(host, 0, root.height + 4);
        const above = root.mapToItem(host, 0, -menu.height - 4);
        menu.x = Math.max(4, Math.min(below.x, host.width - menu.width - 4));
        menu.y = (below.y + menu.height > host.height - 4) ? above.y : below.y;
        open = true;
    }

    TextMetrics { id: metrics; font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Text {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            font.family: Fonts.iconFamily; font.pointSize: 11 * Fonts.scale
            color: Theme.primary
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxTextWidth)
            elide: Text.ElideRight
            text: root.text
            textFormat: Text.PlainText
            font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale
            color: Theme.onSurfaceColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "" // chevron
            font.family: Fonts.iconFamily; font.pointSize: 7 * Fonts.scale
            color: Theme.onSurfaceVariantColor
            rotation: root.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 150 } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggle()
    }

    // Lives in the window's root item so it can overlap everything else.
    Item {
        id: overlay
        parent: root.Window.contentItem
        anchors.fill: parent
        z: 10000
        visible: root.open || menu.opacity > 0

        // Click outside the list closes it.
        MouseArea {
            anchors.fill: parent
            enabled: root.open
            acceptedButtons: Qt.AllButtons
            onClicked: root.open = false
        }

        Rectangle {
            id: menu
            height: list.implicitHeight + 12
            radius: 12
            color: Theme.surface
            border.color: Theme.outline
            border.width: 2
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.94
            transformOrigin: Item.Top
            Behavior on opacity { NumberAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent } // keep clicks inside from closing it

            Column {
                id: list
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: root.model
                    Rectangle {
                        id: option
                        required property var modelData
                        readonly property bool current: modelData.key === root.currentKey
                        width: menu.width - 12
                        height: 28
                        radius: 8
                        color: current ? Theme.primary
                            : optionMouse.containsMouse ? Theme.surfaceHigh : "transparent"

                        Text {
                            id: optionText
                            anchors.verticalCenter: parent.verticalCenter
                            x: 12
                            text: option.modelData.label
                            textFormat: Text.PlainText
                            font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale
                            color: option.current ? Theme.onPrimaryColor : Theme.onSurfaceColor
                        }

                        MouseArea {
                            id: optionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.open = false;
                                root.selected(option.modelData.key);
                            }
                        }
                    }
                }
            }
        }
    }
}
