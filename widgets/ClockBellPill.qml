import QtQuick
import qs.config
import qs.services

// Date/time and notification bell in one pill; each half has its own click.
// Hovering a half outlines just that half: the outer border on its side plus a
// solid divider line closing it off.
Rectangle {
    id: root
    property bool flat: false   // no background (segmented and solid bar)

    readonly property bool bellShown: bell.visible
    readonly property int hoveredHalf: root.flat ? 0 : clock.hovered ? 1 : bell.hovered ? 2 : 0

    implicitHeight: 36
    implicitWidth: row.implicitWidth
    radius: Style.r(height / 2)
    // Joined to a dynamic island: the bar draws this pill and the popup as
    // one shape, so the pill's own background steps aside.
    readonly property var attach: Popups.attachFor("pills", root)
    color: flat || attach ? "transparent" : Style.panel(Theme.surfaceContainer)
    // In the bar: the same outline as the popups.
    border.width: 2
    border.color: flat || attach || hoveredHalf !== 0 ? "transparent" : Theme.outline

    // The clock opens the calendar and the launcher, the bell the notification
    // center; their islands hang from this whole pill.
    Component.onDestruction: { Popups.unregister(clock); Popups.unregister(bell); }
    Component.onCompleted: {
        Popups.register("calendar", clock, root);
        Popups.register("launcher", clock, root);
        Popups.register("notifications", bell, root);
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        ClockPill { id: clock; flat: true; hoverColor: root.flat ? Theme.hoverFill : "transparent" }
        Item { width: divider.width; height: 1; visible: root.bellShown }
        NotifPill { id: bell; flat: true; hoverColor: root.flat ? Theme.hoverFill : "transparent" }
    }

    // Divider: faint by default, a solid accent line while either half is hovered.
    Rectangle {
        id: divider
        visible: root.bellShown
        x: clock.width
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: root.hoveredHalf ? root.height : 18
        color: root.hoveredHalf ? Theme.primary : Theme.onSurfaceVariantColor
        opacity: root.hoveredHalf ? 1 : 0.3
    }

    // Outline of the hovered half: a full-size border clipped to that half.
    Item {
        visible: root.hoveredHalf !== 0
        clip: true
        x: root.hoveredHalf === 2 ? divider.x : 0
        width: !root.bellShown ? root.width
             : root.hoveredHalf === 2 ? root.width - divider.x : divider.x + divider.width
        height: root.height
        Rectangle {
            x: -parent.x
            width: root.width; height: root.height
            radius: root.radius
            color: "transparent"
            border.width: 2
            border.color: Theme.primary
        }
    }
}
