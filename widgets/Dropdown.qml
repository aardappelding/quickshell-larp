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
    // Longer lists scroll.
    property real maxMenuHeight: 340
    // Show each option in its own font (for font pickers).
    property bool previewFonts: false
    // Long lists get a search field at the top: type to filter.
    property bool searchable: model.length > 12
    property string query: ""
    readonly property var shown: query === "" ? model
        : model.filter(o => String(o.label).toLowerCase().includes(query.toLowerCase()))
    signal selected(string key)

    implicitHeight: 30
    implicitWidth: row.implicitWidth + 22
    radius: Style.r(height / 2)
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
        menu.width = Math.min(Math.max(root.width, widest + 36 + 12 + (root.model.length > 11 ? 10 : 0)), 360);
        const host = overlay.parent;
        const below = root.mapToItem(host, 0, root.height + 4);
        const above = root.mapToItem(host, 0, -menu.height - 4);
        menu.x = Math.max(4, Math.min(below.x, host.width - menu.width - 4));
        menu.y = (below.y + menu.height > host.height - 4) ? above.y : below.y;
        root.query = "";
        search.text = "";
        open = true;
        if (root.searchable) search.forceActiveFocus();
        const i = root.model.findIndex(o => o.key === root.currentKey);
        list.currentIndex = -1;
        if (i >= 0) Qt.callLater(() => list.positionViewAtIndex(i, ListView.Center));
    }

    TextMetrics { id: metrics; font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale }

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
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
            color: Theme.onSurfaceColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "" // chevron
            font.family: Fonts.iconFamily; font.pointSize: 7 * Fonts.scale
            color: Theme.onSurfaceVariantColor
            rotation: root.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Style.d(150) } }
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
            // Fixed while typing, so the list doesn't jump around.
            height: Math.min(root.maxMenuHeight, root.model.length * 30 - 2) + 12 + (root.searchable ? searchBox.height + 6 : 0)
            radius: Style.r(12)
            color: Theme.surface
            border.color: Theme.outline
            border.width: 2
            opacity: root.open ? 1 : 0
            scale: root.open ? 1 : 0.94
            transformOrigin: Item.Top
            Behavior on opacity { NumberAnimation { duration: Style.d(120) } }
            Behavior on scale { NumberAnimation { duration: Style.d(120); easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent } // keep clicks inside from closing it

            Rectangle {
                id: searchBox
                visible: root.searchable
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                height: root.searchable ? 32 : 0
                radius: Style.r(8)
                color: Theme.surfaceHigh
                border.width: 1
                border.color: search.activeFocus ? Theme.primary : "transparent"

                Text {
                    id: searchIcon
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: "\uf002"
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.iconFamily; font.pointSize: 9 * Fonts.scale
                }
                TextInput {
                    id: search
                    anchors { left: searchIcon.right; leftMargin: 8; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    color: Theme.onSurfaceColor
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimaryColor
                    clip: true
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                    onTextChanged: { root.query = text; list.currentIndex = 0; list.positionViewAtBeginning(); }
                    // Enter picks the first match, Esc closes, arrows move through the list.
                    Keys.onReturnPressed: list.pick(list.currentIndex)
                    Keys.onEnterPressed: list.pick(list.currentIndex)
                    Keys.onEscapePressed: root.open = false
                    Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                    Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: !search.text
                        text: "Search…"
                        color: Theme.onSurfaceVariantColor
                        font: search.font
                    }
                }
            }

            Text {
                anchors { top: searchBox.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
                visible: root.searchable && list.count === 0
                text: "No matches"
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
            }

            ListView {
                id: list
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                anchors.top: root.searchable ? searchBox.bottom : parent.top
                anchors.topMargin: 6
                currentIndex: -1
                highlightMoveDuration: 0
                function pick(i) {
                    if (i < 0 || i >= count) return;
                    root.open = false;
                    root.selected(root.shown[i].key);
                }
                spacing: 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.shown

                delegate: Rectangle {
                    id: option
                    required property var modelData
                    readonly property bool current: modelData.key === root.currentKey
                    width: ListView.view.width
                    height: 28
                    radius: Style.r(8)
                    required property int index
                    color: current ? Theme.primary
                        : optionMouse.containsMouse || (root.query !== "" && index === ListView.view.currentIndex) ? Theme.surfaceHigh : "transparent"

                    Text {
                        id: optionText
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        width: parent.width - 24
                        elide: Text.ElideRight
                        text: option.modelData.label
                        textFormat: Text.PlainText
                        font.family: root.previewFonts ? option.modelData.key : Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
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
