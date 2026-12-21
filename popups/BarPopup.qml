import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// Shared window for every popup. The window covers the screen below the bar,
// so a click anywhere outside the popup closes it.
PanelWindow {
    id: root
    required property var bar
    required property string name
    property string side: "center" // "center" or "right"
    property int popupWidth: 300
    property int popupHeight: 300
    property int radius: Style.r(20)
    property bool closeButton: true
    // Dynamic island: centre on the screen instead of under the bar item.
    property bool centered: false
    default property alias content: holder.data

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    readonly property bool shown: Popups.current === name && bar.screen !== null && Popups.screenName === bar.screen.name
    // Only mapped while open or closing: a full-screen surface per popup kept
    // around all the time cost memory and compositing on every redraw.
    // The window also covers the bar (the island's curved corners reach into
    // it), but only takes clicks below the bar and on the popup itself.
    visible: shown || openAnim.running || closeAnim.running || islandOpen.running || islandClose.running
    mask: Region {
        item: root.shown ? catcher : null
        Region { item: root.shown && root.island ? islandShape.bodyItem : null }
    }
    color: "transparent"

    // Dynamic island (decided each time it opens) or the plain drop-down.
    property bool island: false

    property bool pendingOpen: false
    onShownChanged: {
        if (shown) {
            closeAnim.stop(); islandClose.stop();
            const item = Popups.originItem;
            const wasIsland = island;
            island = Settings.dynamicIsland && Settings.animations && item !== null;
            if (island) {
                island_prepare(item);
                if (!wasIsland) islandShape.p = 0;
                islandShape.beginOpen();
                islandShape.takeOver();
            } else if (wasIsland) {
                frame.px = 0; frame.py = 0;
            }
            if (backingWindowVisible && (island || frame.px > 0)) startOpen();
            else { pendingOpen = true; fallbackStart.restart(); }
        } else {
            pendingOpen = false;
            openAnim.stop(); islandOpen.stop();
            if (island) { islandShape.beginClose(); islandClose.restart(); } else closeAnim.restart();
        }
    }
    function island_prepare(item) {
        const a = Popups.attachOf(root.name, item);
        islandShape.prepare(item, a && a.visible ? a : item);
    }
    function startOpen() {
        pendingOpen = false;
        if (island) islandOpen.restart(); else openAnim.restart();
    }
    onBackingWindowVisibleChanged: if (backingWindowVisible && pendingOpen) startTimer.restart()
    // In case the window was already mapped and that signal never comes.
    Timer { id: fallbackStart; interval: 120; onTriggered: if (root.pendingOpen && root.shown) root.startOpen() }
    // One frame after mapping, so the first animated frame is not the slow one.
    Timer {
        id: startTimer
        interval: 16
        onTriggered: if (root.pendingOpen && root.shown) root.startOpen()
    }

    ParallelAnimation {
        id: openAnim
        NumberAnimation { target: frame; property: "px"; to: 1; duration: Style.d(280); easing.type: Easing.OutCubic }
        NumberAnimation { target: frame; property: "py"; to: 1; duration: Style.d(380); easing.type: Easing.OutBack; easing.overshoot: 0.5 }
    }
    ParallelAnimation {
        id: closeAnim
        NumberAnimation { target: frame; property: "px"; to: 0; duration: Style.d(170); easing.type: Easing.InCubic }
        NumberAnimation { target: frame; property: "py"; to: 0; duration: Style.d(200); easing.type: Easing.InCubic }
    }
    NumberAnimation {
        id: islandOpen
        target: islandShape; property: "p"; to: 1
        duration: Style.d(440); easing.type: Easing.OutBack; easing.overshoot: 0.7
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

    // Click below the bar, outside the popup: close.
    MouseArea {
        id: catcher
        anchors.fill: parent
        anchors.topMargin: root.bar.barHeight
        enabled: root.shown
        acceptedButtons: Qt.AllButtons
        onClicked: Popups.close()
    }

    // ---- Dynamic island ----
    Island {
        id: islandShape
        opening: root.shown && root.island
        visible: root.island
        bar: root.bar
        popupWidth: root.popupWidth
        popupHeight: root.popupHeight
        centered: root.centered
    }

    // ---- Plain drop-down: grows out of the pill like a drop of liquid,
    // spreading sideways first, then stretching down with a slight overshoot.
    Rectangle {
        id: frame
        visible: !root.island
        property real px: 0
        property real py: 0

        x: root.side === "right" ? parent.width - width - Style.margin * 2 : (parent.width - width) / 2
        y: root.bar.barHeight
        width: root.popupWidth
        height: root.popupHeight
        Behavior on height { NumberAnimation { duration: Style.d(200); easing.type: Easing.OutCubic } }
        radius: root.radius
        color: Style.panel(Theme.surface)
        border.color: Theme.outline
        border.width: 2

        readonly property real originX: Popups.originX >= 0 && root.side !== "center" ? Popups.originX - x : width / 2
        transform: Scale {
            origin.x: frame.originX
            origin.y: 0
            xScale: 0.12 + 0.88 * frame.px
            yScale: 0.08 + 0.92 * frame.py
        }
        opacity: Math.min(1, frame.px * 4)

        // Stops clicks inside the popup from closing it.
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        CloseButton {
            visible: root.closeButton
            opacity: holder.opacity
            anchors { top: parent.top; right: parent.right; margins: 12 }
        }
    }

    // The content: inside the drop-down, or moved into the island's body.
    Item {
        id: holder
        parent: root.island ? islandShape.slot : frame
        width: root.popupWidth
        height: root.popupHeight
        opacity: root.island ? 1 : Math.max(0, Math.min(1, (frame.py - 0.45) * 2.2))
    }
}
