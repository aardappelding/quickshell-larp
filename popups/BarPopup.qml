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
    property int radius: 20
    property bool closeButton: true
    default property alias content: holder.data

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: bar.height
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    readonly property bool shown: Popups.current === name
    // Stays visible while the closing animation plays.
    visible: shown || frame.px > 0.001 || frame.py > 0.001
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        enabled: root.shown
        acceptedButtons: Qt.AllButtons
        onClicked: Popups.close()
    }

    // Grows out of the pill like a drop of liquid: it spreads sideways first,
    // then stretches down and settles with a small wobble.
    Rectangle {
        id: frame
        x: root.side === "right" ? parent.width - width - 20 : (parent.width - width) / 2
        width: root.popupWidth
        height: root.popupHeight
        radius: root.radius
        color: Theme.surface
        border.color: Theme.surfaceContainer
        border.width: 2

        property real px: root.shown ? 1 : 0
        property real py: root.shown ? 1 : 0
        Behavior on px { NumberAnimation { duration: root.shown ? 340 : 170; easing.type: root.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.3 } }
        Behavior on py { NumberAnimation { duration: root.shown ? 480 : 200; easing.type: root.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.6 } }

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
