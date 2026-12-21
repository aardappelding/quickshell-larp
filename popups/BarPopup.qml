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
    default property alias content: holder.data

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: bar.height
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    readonly property bool shown: Popups.current === name
    // The window stays mapped all the time (invisible and click-through while
    // closed). Mapping it on first open made the first animation run slow and
    // overshoot: the surface was still being sized and its content prepared
    // while the animation played.
    visible: true
    mask: Region { item: root.shown ? catcher : null }
    color: "transparent"

    onShownChanged: {
        if (shown) { closeAnim.stop(); openAnim.restart(); }
        else { openAnim.stop(); closeAnim.restart(); }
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

    MouseArea {
        id: catcher
        anchors.fill: parent
        enabled: root.shown
        acceptedButtons: Qt.AllButtons
        onClicked: Popups.close()
    }

    // Grows out of the pill like a drop of liquid: it spreads sideways first,
    // then stretches down and settles with a slight overshoot.
    Rectangle {
        id: frame
        x: root.side === "right" ? parent.width - width - Style.margin * 2 : (parent.width - width) / 2
        width: root.popupWidth
        height: root.popupHeight
        Behavior on height { NumberAnimation { duration: Style.d(200); easing.type: Easing.OutCubic } }
        radius: root.radius
        color: Style.panel(Theme.surface)
        border.color: Theme.outline
        border.width: 2

        property real px: 0
        property real py: 0

        readonly property real originX: Popups.originX >= 0 ? Popups.originX - x : width / 2
        transform: Scale {
            origin.x: frame.originX
            origin.y: 0
            xScale: 0.12 + 0.88 * frame.px
            yScale: 0.08 + 0.92 * frame.py
        }
        opacity: Math.min(1, frame.px * 4)

        // Stops clicks inside the popup from closing it.
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
            id: holder
            anchors.fill: parent
            opacity: Math.max(0, Math.min(1, (frame.py - 0.45) * 2.2))
        }

        CloseButton {
            visible: root.closeButton
            opacity: holder.opacity
            anchors { top: parent.top; right: parent.right; margins: 12 }
        }
    }
}
