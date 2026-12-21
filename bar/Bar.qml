import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets

// Three looks, chosen in Settings > Bar:
//   pills    - floating pills with a gap to the screen edges
//   segments - left, centre and right blocks flush with the screen edges
//   solid    - one full-width bar
PanelWindow {
    id: bar
    readonly property string style: Settings.barStyle
    readonly property bool pills: style !== "segments" && style !== "solid"
    readonly property bool flat: !pills
    readonly property int radius: Style.r(16)
    readonly property int edge: pills ? Style.margin * 2 : Style.margin   // space between the screen edge and the first module

    anchors { top: true; left: true; right: true }
    implicitHeight: pills ? 36 + Style.margin : 44   // pills: 10 px gap above, none below, so windows sit as close as with the other styles
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    // Clicking empty bar space closes an open popup.
    MouseArea { anchors.fill: parent; onClicked: Popups.close() }

    // Solid: one bar across the whole width.
    Rectangle {
        visible: bar.style === "solid"
        anchors.fill: parent
        color: Style.panel(Theme.surface)
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.surfaceContainer
        }
    }

    // Segments: the corners that touch the screen edges are pushed off screen,
    // so only the inner corners are rounded.
    component Segment: Rectangle {
        visible: bar.style === "segments"
        y: -bar.radius
        height: bar.height + bar.radius
        radius: bar.radius
        color: Style.panel(Theme.surface)
        border.color: Theme.outline
        border.width: 1
    }
    Segment {   // left
        x: -bar.radius
        width: area.x + leftRow.x + leftRow.width + bar.edge + bar.radius
    }
    Segment {   // centre
        x: area.x + centerRow.x - bar.edge
        width: centerRow.width + bar.edge * 2
    }
    Segment {   // right
        x: area.x + rightRow.x - bar.edge
        width: bar.width - x + bar.radius
    }

    Item {
        id: area
        anchors.fill: parent
        anchors.topMargin: bar.pills ? Style.margin : 4
        anchors.bottomMargin: bar.pills ? 0 : 4
        anchors.leftMargin: bar.edge
        anchors.rightMargin: bar.edge

        // Left
        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: bar.pills ? Style.s(10) : Style.s(2)
            LauncherPill { flat: bar.flat; barItem: true }
            Workspaces { flat: bar.flat }
            CpuPill { flat: bar.flat; barItem: true }
            TempPill { flat: bar.flat; barItem: true }
            MemoryPill { flat: bar.flat; barItem: true }
        }

        // Center
        Row {
            id: centerRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            ClockBellPill { flat: bar.flat }
        }

        // Right
        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: bar.pills ? Style.s(10) : Style.s(2)
            MediaPill { flat: bar.flat; barItem: true }
            VolumePill { flat: bar.flat; barItem: true }
            EthernetPill { flat: bar.flat; barItem: true }
            WifiPill { flat: bar.flat; barItem: true }
            BatteryPill { flat: bar.flat; barItem: true }
            QuickSettingsButton { flat: bar.flat; barItem: true }
        }
    }
}
