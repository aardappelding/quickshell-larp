import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// App launcher with four tabs: apps, open windows, clipboard history and emoji.
// Open with Super+D (qs ipc call launcher toggle) or `launcher open windows`.
//
// Keys: type to search · ↑ ↓ PgUp PgDn to move · Enter to open
//       Tab / Shift+Tab or Ctrl+1..4 to switch tab · Ctrl+P pin an app
//       Shift+Delete close a window / remove a clipboard item or recent emoji · Esc close
//       Emoji: arrows move through the grid, Ctrl+← → switch group
PanelWindow {
    id: root
    required property var bar

    readonly property bool shown: Popups.current === "launcher" && bar.screen !== null && Popups.screenName === bar.screen.name
    readonly property var tabs: [
        { key: "apps", label: "Apps", icon: "\uf00a" },
        { key: "windows", label: "Windows", icon: "\uf2d2" },
        { key: "clipboard", label: "Clipboard", icon: "\uf0ea" },
        { key: "emoji", label: "Emoji", icon: "\uf118" }
    ]
    property int tab: 0
    property string query: ""
    property int emojiGroup: 1       // index in Emoji.groups
    readonly property bool isEmoji: tab === 3
    readonly property var view: isEmoji ? grid : list   // the view that shows the results

    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (tab === 0) return Apps.search(query);
        if (tab === 1) {
            const wins = ToplevelManager.toplevels.values.slice();
            return q === "" ? wins : wins.filter(w =>
                ((w.title || "") + " " + (w.appId || "") + " " + Apps.nameForAppId(w.appId)).toLowerCase().includes(q));
        }
        if (isEmoji) return Emoji.family === "" ? [] : q === "" ? Emoji.inGroup(Emoji.groups[emojiGroup].name) : Emoji.search(q);
        return q === "" ? Clipboard.entries : Clipboard.entries.filter(e => !e.isImage && e.text.toLowerCase().includes(q));
    }

    function open(tabKey) {
        Popups.launcherTab = tabKey || "apps";
        Popups.show("launcher");
    }
    function setTab(i) {
        tab = (i + tabs.length) % tabs.length;
        toTop();
        if (tab === 2) Clipboard.refresh();
        if (isEmoji) emojiGroup = Emoji.recent.length > 0 ? 0 : 1;
    }
    function setEmojiGroup(i) {
        emojiGroup = (i + Emoji.groups.length) % Emoji.groups.length;
        toTop();
    }
    function toTop() {
        list.currentIndex = 0;
        list.positionViewAtBeginning();
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }
    function activate(i) {
        const item = results[i];
        if (!item) return;
        if (tab === 0) Apps.launch(item);
        else if (tab === 1) item.activate();
        else if (isEmoji) Emoji.copy(item);
        else Clipboard.copy(item);
        Popups.close();
    }
    function removeCurrent() {
        const item = results[view.currentIndex];
        if (!item) return;
        if (tab === 1) item.close();
        else if (tab === 2) Clipboard.remove(item);
        else if (isEmoji && query === "" && emojiGroup === 0) Emoji.forget(item);
    }

    // ---- Dynamic island: grows out of the clock in the bar ----
    property bool island: false
    property bool pendingOpen: false
    readonly property int boxW: Math.round(660 * Fonts.scale)
    readonly property int boxH: island ? Math.min(Math.round(600 * Fonts.scale), height - bar.barHeight - 40)
                                       : Math.min(Math.round(600 * Fonts.scale), height - Math.round(height * 0.18) - 40)
    function startOpen() { pendingOpen = false; islandOpen.restart(); }
    onBackingWindowVisibleChanged: if (backingWindowVisible && pendingOpen) startTimer.restart()
    // In case the window was already mapped and that signal never comes.
    Timer { id: fallbackStart; interval: 120; onTriggered: if (root.pendingOpen && root.shown) root.startOpen() }
    Timer { id: startTimer; interval: 16; onTriggered: if (root.pendingOpen && root.shown) root.startOpen() }
    NumberAnimation {
        id: islandOpen
        target: islandShape; property: "p"; to: 1
        duration: Style.d(460); easing.type: Easing.OutBack; easing.overshoot: 0.7
    }
    Connections {
        target: islandShape
        function onSnapClosed() { islandOpen.stop(); islandClose.stop(); islandShape.p = 0; }
    }
    NumberAnimation {
        id: islandClose
        target: islandShape; property: "p"; to: 0
        duration: Style.d(280); easing.type: Easing.InOutCubic
    }

    onShownChanged: {
        if (shown) {
            const ti = tabs.findIndex(t => t.key === Popups.launcherTab);
            setTab(ti >= 0 ? ti : 0);
            islandClose.stop();
            const item = Popups.originItem;
            const wasIsland = island;
            island = Settings.dynamicIsland && Settings.animations && item !== null;
            if (island) {
                islandShape.prepare(item, Popups.attachOf("launcher", item));
                if (!wasIsland) islandShape.p = 0;
                islandShape.beginOpen();
                islandShape.takeOver();
                if (backingWindowVisible) startOpen(); else { pendingOpen = true; fallbackStart.restart(); }
            }
        } else {
            pendingOpen = false;
            islandOpen.stop();
            if (island) { islandShape.beginClose(); islandClose.restart(); }
        }
        if (shown) {
            query = "";
            search.text = "";
            toTop();
            Clipboard.refresh();
            search.forceActiveFocus();
        }
    }

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: shown || islandOpen.running || islandClose.running || (!island && box.opacity > 0)
    color: "transparent"

    // Click outside closes.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Popups.close()
    }

    // The launcher as a dynamic island hanging from the clock.
    Island {
        id: islandShape
        opening: root.shown && root.island
        visible: root.island
        bar: root.bar
        popupWidth: root.boxW
        popupHeight: root.boxH
        centered: true
    }

    // Without the island: a box that fades and grows in near the top middle.
    Rectangle {
        id: box
        visible: !root.island
        x: Math.round((parent.width - width) / 2)
        y: Math.round(parent.height * 0.18)
        width: root.boxW
        height: root.boxH
        radius: Style.r(22)
        color: Style.panel(Theme.surface)
        border.width: 2
        border.color: Theme.outline
        opacity: root.island ? 0 : root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.94
        transformOrigin: Item.Top
        Behavior on opacity { enabled: !root.island; NumberAnimation { duration: Style.d(160); easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: !root.island; NumberAnimation { duration: Style.d(220); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons } // clicks inside don't close
    }

    // The content: in the box, or moved into the island's body.
    Item {
        parent: root.island ? islandShape.slot : box
        width: root.boxW
        height: root.boxH

        ColumnLayout {
            anchors { fill: parent; margins: 16 }
            spacing: Style.s(12)

            // ---- Search ----
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: Style.r(14)
                color: Theme.surfaceContainer
                border.width: 1
                border.color: search.activeFocus ? Theme.primary : "transparent"

                Text {
                    id: searchIcon
                    anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
                    text: "\uf002"
                    color: Theme.primary
                    font.family: Fonts.iconFamily; font.pointSize: 12 * Fonts.scale
                }
                TextInput {
                    id: search
                    anchors { left: searchIcon.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    color: Theme.onSurfaceColor
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimaryColor
                    clip: true
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 12 * Fonts.scale
                    onTextChanged: { root.query = text; root.toTop(); }

                    Keys.onPressed: ev => {
                        const ctrl = ev.modifiers & Qt.ControlModifier;
                        const shift = ev.modifiers & Qt.ShiftModifier;
                        const row = root.isEmoji ? grid.columns : 1;
                        const page = row * Math.max(1, Math.floor(root.view.height / (root.isEmoji ? grid.cellHeight : 56)));
                        if (ev.key === Qt.Key_Escape) Popups.close();
                        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) root.activate(root.view.currentIndex);
                        else if (root.isEmoji && ctrl && root.query === "" && ev.key === Qt.Key_Left) root.setEmojiGroup(root.emojiGroup - 1);
                        else if (root.isEmoji && ctrl && root.query === "" && ev.key === Qt.Key_Right) root.setEmojiGroup(root.emojiGroup + 1);
                        else if (root.isEmoji && !ctrl && !shift && ev.key === Qt.Key_Left) grid.move(-1);
                        else if (root.isEmoji && !ctrl && !shift && ev.key === Qt.Key_Right) grid.move(1);
                        else if (ev.key === Qt.Key_Down || (ctrl && ev.key === Qt.Key_J) || (ctrl && ev.key === Qt.Key_N)) root.view.move(row);
                        else if (ev.key === Qt.Key_Up || (ctrl && ev.key === Qt.Key_K)) root.view.move(-row);
                        else if (ev.key === Qt.Key_PageDown) root.view.move(page);
                        else if (ev.key === Qt.Key_PageUp) root.view.move(-page);
                        else if (ev.key === Qt.Key_Tab) root.setTab(root.tab + 1);
                        else if (ev.key === Qt.Key_Backtab) root.setTab(root.tab - 1);
                        else if (ctrl && ev.key >= Qt.Key_1 && ev.key <= Qt.Key_4) root.setTab(ev.key - Qt.Key_1);
                        else if (ctrl && ev.key === Qt.Key_P && root.tab === 0 && root.results[list.currentIndex]) Apps.togglePin(root.results[list.currentIndex]);
                        else if (shift && ev.key === Qt.Key_Delete) root.removeCurrent();
                        else return;
                        ev.accepted = true;
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: !search.text
                        text: root.tab === 0 ? "Search apps…" : root.tab === 1 ? "Search windows…" : root.isEmoji ? "Search emoji…" : "Search clipboard…"
                        color: Theme.onSurfaceVariantColor
                        font: search.font
                    }
                }
            }

            // ---- Tabs ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: root.tabs
                    Rectangle {
                        id: tabBtn
                        required property var modelData
                        required property int index
                        readonly property bool current: root.tab === index
                        readonly property int count: index === 0 ? Apps.all.length
                            : index === 1 ? ToplevelManager.toplevels.values.length
                            : index === 2 ? Clipboard.entries.length : Emoji.all.length
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: Style.r(12)
                        color: current ? Theme.primary : tabMouse.containsMouse ? Theme.surfaceHigh : Theme.surfaceContainer
                        Behavior on color { ColorAnimation { duration: Style.d(120) } }
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabBtn.modelData.icon
                                color: tabBtn.current ? Theme.onPrimaryColor : Theme.primary
                                font.family: Fonts.iconFamily; font.pointSize: 10 * Fonts.scale
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabBtn.modelData.label
                                textFormat: Text.PlainText
                                color: tabBtn.current ? Theme.onPrimaryColor : Theme.onSurfaceColor
                                font.family: Fonts.family; font.weight: tabBtn.current ? Fonts.boldWeight : Fonts.weight; font.pointSize: 10 * Fonts.scale
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabBtn.count
                                opacity: 0.6
                                color: tabBtn.current ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                            }
                        }
                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.setTab(tabBtn.index); search.forceActiveFocus(); }
                        }
                    }
                }
            }

            // ---- Emoji groups ----
            RowLayout {
                visible: root.isEmoji && root.query === "" && Emoji.family !== ""
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: Emoji.groups
                    Rectangle {
                        id: groupBtn
                        required property var modelData
                        required property int index
                        readonly property bool current: root.emojiGroup === index
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Style.r(10)
                        color: current ? Theme.hoverFill : groupMouse.containsMouse ? Theme.surfaceContainer : "transparent"
                        border.width: current ? 1 : 0
                        border.color: Theme.primary
                        Text {
                            anchors.centerIn: parent
                            text: groupBtn.modelData.icon || "\uf017"
                            color: Theme.primary
                            font.family: groupBtn.modelData.icon ? Emoji.family : Fonts.iconFamily
                            font.pointSize: 12 * Fonts.scale
                        }
                        MouseArea {
                            id: groupMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.setEmojiGroup(groupBtn.index); search.forceActiveFocus(); }
                        }
                    }
                }
            }

            // ---- Results ----
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: list
                    anchors.fill: parent
                    visible: !root.isEmoji
                    clip: true
                    spacing: 2
                    model: root.isEmoji ? [] : root.results
                    currentIndex: 0
                    highlightMoveDuration: 0
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {
                        policy: list.contentHeight > list.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: Theme.outline }
                    }

                    function move(d) {
                        if (count === 0) return;
                        currentIndex = Math.max(0, Math.min(count - 1, currentIndex + d));
                        positionViewAtIndex(currentIndex, ListView.Contain);
                    }

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool selected: ListView.isCurrentItem
                        readonly property bool isApp: root.tab === 0
                        readonly property bool isWindow: root.tab === 1
                        readonly property bool isClip: root.tab === 2
                        readonly property bool pinned: isApp && Apps.isPinned(modelData)
                        // Line between the pinned apps and the rest.
                        readonly property bool lastPin: pinned && root.query === "" && !(root.results[index + 1] && Apps.isPinned(root.results[index + 1]))

                        width: ListView.view.width - 8
                        height: (isClip && modelData.isImage ? 86 : 54) + (lastPin ? 9 : 0)
                        radius: Style.r(12)
                        color: "transparent"

                        Rectangle {
                            anchors { left: parent.left; right: parent.right; top: parent.top }
                            height: parent.height - (row.lastPin ? 9 : 0)
                            radius: parent.radius
                            color: row.selected ? Theme.hoverFill : rowMouse.containsMouse ? Theme.surfaceContainer : "transparent"
                            border.width: row.selected ? 1 : 0
                            border.color: Theme.primary

                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                spacing: 12

                                // Icon or image preview
                                Item {
                                    Layout.preferredWidth: row.isClip && row.modelData.isImage ? 100 : 34
                                    Layout.preferredHeight: row.isClip && row.modelData.isImage ? 70 : 34
                                    Image {
                                        anchors.fill: parent
                                        visible: !row.isClip
                                        source: row.isApp ? Apps.icon(row.modelData.icon)
                                              : row.isWindow ? Apps.iconForAppId(row.modelData.appId) : ""
                                        sourceSize.width: 64; sourceSize.height: 64
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        smooth: true
                                    }
                                    Image {
                                        anchors.fill: parent
                                        visible: row.isClip && !!row.modelData.isImage
                                        source: row.isClip && row.modelData.isImage
                                            ? "file://" + row.modelData.thumb + "?" + Clipboard.thumbsVersion : ""
                                        sourceSize.width: 200
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: row.isClip && !row.modelData.isImage
                                        text: "\uf0ea"
                                        color: Theme.primary
                                        font.family: Fonts.iconFamily; font.pointSize: 14 * Fonts.scale
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.isApp ? row.modelData.name
                                            : row.isWindow ? (row.modelData.title || row.modelData.appId)
                                            : row.modelData.isImage ? "Image" : (row.modelData.text || "").replace(/\s+/g, " ").trim()
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        textFormat: Text.PlainText
                                        color: Theme.onSurfaceColor
                                        // A copied emoji: the default font may not be able to draw it.
                                        font.family: row.isClip && Emoji.family !== "" && Emoji.isEmoji(row.modelData.text) ? Emoji.family : Fonts.family
                                        font.weight: row.selected ? Fonts.boldWeight : Fonts.weight; font.pointSize: 10.5 * Fonts.scale
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: row.isApp ? (row.modelData.genericName || row.modelData.comment || "")
                                            : row.isWindow ? Apps.nameForAppId(row.modelData.appId) + (row.modelData.activated ? " · focused" : "")
                                            : row.modelData.isImage ? row.modelData.size : ""
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        textFormat: Text.PlainText
                                        color: Theme.onSurfaceVariantColor
                                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                                    }
                                }

                                // Pin (apps) / close window / delete clip
                                Rectangle {
                                    visible: row.pinned || rowMouse.containsMouse || row.selected
                                    implicitWidth: 30; implicitHeight: 30
                                    radius: Style.r(10)
                                    color: actionMouse.containsMouse ? Theme.surfaceHigh : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: row.isApp ? "\udb81\udc03" : row.isWindow ? "\uf00d" : "\uf1f8"
                                        color: row.isApp ? (row.pinned ? Theme.primary : Theme.onSurfaceVariantColor)
                                             : actionMouse.containsMouse ? Theme.danger : Theme.onSurfaceVariantColor
                                        rotation: row.isApp && !row.pinned ? 45 : 0
                                        font.family: Fonts.iconFamily; font.pointSize: 11 * Fonts.scale
                                    }
                                    MouseArea {
                                        id: actionMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (row.isApp) Apps.togglePin(row.modelData);
                                            else { list.currentIndex = row.index; root.removeCurrent(); }
                                            search.forceActiveFocus();
                                        }
                                    }
                                    z: 2
                                }
                            }

                            // Under the row's buttons, so the pin / close / delete buttons get their own clicks.
                            MouseArea {
                                id: rowMouse
                                z: -1
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ev => {
                                    if (ev.button === Qt.RightButton && row.isApp) Apps.togglePin(row.modelData);
                                    else root.activate(row.index);
                                }
                                onPositionChanged: list.currentIndex = row.index
                            }
                        }

                        Rectangle {
                            visible: row.lastPin
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 4; leftMargin: 12; rightMargin: 12 }
                            height: 1
                            color: Theme.outline
                        }
                    }
                }

                GridView {
                    id: grid
                    readonly property int columns: Math.max(1, Math.floor(width / Math.round(56 * Fonts.scale)))
                    anchors.fill: parent
                    visible: root.isEmoji
                    clip: true
                    cellWidth: Math.floor((width - 8) / columns)
                    cellHeight: Math.round(54 * Fonts.scale)
                    model: root.isEmoji ? root.results : []
                    currentIndex: 0
                    highlightMoveDuration: 0
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {
                        policy: grid.contentHeight > grid.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                        contentItem: Rectangle { implicitWidth: 4; radius: 2; color: Theme.outline }
                    }

                    function move(d) {
                        if (count === 0) return;
                        currentIndex = Math.max(0, Math.min(count - 1, currentIndex + d));
                        positionViewAtIndex(currentIndex, GridView.Contain);
                    }

                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index
                        width: grid.cellWidth
                        height: grid.cellHeight
                        Rectangle {
                            anchors { fill: parent; margins: 2 }
                            radius: Style.r(12)
                            color: cell.GridView.isCurrentItem ? Theme.hoverFill : "transparent"
                            border.width: cell.GridView.isCurrentItem ? 1 : 0
                            border.color: Theme.primary
                        }
                        Text {
                            anchors.centerIn: parent
                            text: cell.modelData ? cell.modelData.char || "" : ""
                            textFormat: Text.PlainText
                            color: Theme.onSurfaceColor
                            font.family: Emoji.family; font.pointSize: 20 * Fonts.scale
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activate(cell.index)
                            onPositionChanged: grid.currentIndex = cell.index
                        }
                    }
                }

                // Empty states
                Column {
                    anchors.centerIn: parent
                    visible: root.results.length === 0
                    spacing: 10
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.tab === 2 && !Clipboard.available ? "\uf0ea" : root.isEmoji ? "\uf118" : "\uf002"
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.iconFamily; font.pointSize: 26 * Fonts.scale
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: root.tab === 2 && !Clipboard.available
                            ? "Clipboard history needs cliphist:\nsudo xbps-install cliphist"
                            : root.isEmoji && Emoji.family === ""
                            ? (Emoji.fontChecked ? "Emoji need a colour font:\nsudo xbps-install noto-fonts-emoji" : "")
                            : root.query !== "" ? "Nothing matches “" + root.query + "”"
                            : root.tab === 1 ? "No open windows" : root.isEmoji ? "No recent emoji yet" : "Nothing copied yet"
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                    }
                }
            }

            // ---- Key hints ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Repeater {
                    model: [
                        ["↵", root.tab === 0 ? "open" : root.tab === 1 ? "focus" : "copy"],
                        ["Tab", "switch"],
                        root.tab === 0 ? ["Ctrl P", "pin"]
                            : root.isEmoji && (root.query !== "" || root.emojiGroup !== 0) ? ["Ctrl ← →", "group"] : ["Shift Del", root.tab === 1 ? "close" : "remove"],
                        ["Esc", "close"]
                    ]
                    Row {
                        required property var modelData
                        spacing: 6
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: keyText.implicitWidth + 10; height: 20
                            radius: Style.r(5)
                            color: Theme.surfaceContainer
                            border.width: 1; border.color: Theme.outline
                            Text {
                                id: keyText
                                anchors.centerIn: parent
                                text: parent.parent.modelData[0]
                                color: Theme.onSurfaceColor
                                font.family: Fonts.family; font.weight: Fonts.boldWeight; font.pointSize: 7.5 * Fonts.scale
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData[1]
                            color: Theme.onSurfaceVariantColor
                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                        }
                    }
                }
                Item { Layout.fillWidth: !emojiName.visible }
                Text {
                    id: emojiName
                    readonly property var item: root.isEmoji ? root.results[grid.currentIndex] : undefined
                    visible: item !== undefined
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: item ? item.name || "" : ""
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                }
                Text {
                    visible: root.tab === 2 && Clipboard.entries.length > 0
                    text: "Clear all"
                    color: clearMouse.containsMouse ? Theme.danger : Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                    MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Clipboard.clear() }
                }
            }
        }
    }
}
