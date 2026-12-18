import QtQuick
import Quickshell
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
    readonly property int radius: 16
    readonly property int edge: pills ? 20 : 10   // space between the screen edge and the first module

    anchors { top: true; left: true; right: true }
    implicitHeight: pills ? 46 : 44   // pills: 10 px gap above, none below, so windows sit as close as with the other styles
    color: "transparent"

    // Clicking empty bar space closes an open popup.
    MouseArea { anchors.fill: parent; onClicked: Popups.close() }

    // Solid: one bar across the whole width.
    Rectangle {
        visible: bar.style === "solid"
        anchors.fill: parent
        color: Theme.surface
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
        color: Theme.surface
        border.color: Theme.surfaceContainer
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
        anchors.topMargin: bar.pills ? 10 : 4
        anchors.bottomMargin: bar.pills ? 0 : 4
        anchors.leftMargin: bar.edge
        anchors.rightMargin: bar.edge

        // Left
        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: bar.pills ? 10 : 2
            LauncherPill { flat: bar.flat }
            Workspaces { flat: bar.flat }
            CpuPill { flat: bar.flat }
            TempPill { flat: bar.flat }
            MemoryPill { flat: bar.flat }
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
            spacing: bar.pills ? 10 : 2
            MediaPill { flat: bar.flat }
            VolumePill { flat: bar.flat }
            EthernetPill { flat: bar.flat }
            WifiPill { flat: bar.flat }
            BatteryPill { flat: bar.flat }
            QuickSettingsButton { flat: bar.flat }
        }
    }
}
