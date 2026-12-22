import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.widgets
import qs.popups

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

    // The bar strip; pills: 10 px gap above, none below, so windows sit as close as with the other styles
    readonly property int barHeight: pills ? 36 + Style.margin : 44

    // With dynamic islands the layer reaches down the whole screen: the bar
    // draws the islands' backgrounds itself, so the bar and a popup growing
    // out of it are one translucent surface, blurred once. Only the strip
    // reserves space and takes clicks; the buffer keeps its size, so opening
    // a popup never resizes the layer.
    anchors { top: true; left: true; right: true }
    implicitHeight: Settings.dynamicIsland ? Math.max(barHeight, screen ? screen.height : 0) : barHeight
    exclusiveZone: barHeight
    mask: Region { item: strip }
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    // Each screen has its own bar; popups find it through Popups.bars.
    Component.onCompleted: Popups.bars = Popups.bars.concat([bar])
    Component.onDestruction: Popups.bars = Popups.bars.filter(b => b !== bar)

    // Segment bar: the three segments' visible x ranges, so an island knows which one to extend.
    readonly property var segments: [
        { x0: leftSeg.baseX, x1: leftSeg.baseX + leftSeg.baseWidth },
        { x0: centerSeg.baseX, x1: centerSeg.baseX + centerSeg.baseWidth },
        { x0: rightSeg.baseX, x1: rightSeg.baseX + rightSeg.baseWidth }
    ]

    readonly property var solidAttach: Popups.attachFor("solid", null, -1, bar)
    readonly property bool solidAttached: style === "solid" && solidAttach !== null

    // While an island grows out of a segment, the bar draws the segment and
    // the popup as one shape (IslandShape.qml) and the segment itself steps aside.
    component Segment: Rectangle {
        property int index: 0
        readonly property bool attached: Popups.attachFor("segments", null, index, bar) !== null
        property real baseX: 0
        property real baseWidth: 0
        x: baseX
        width: baseWidth
        visible: bar.style === "segments" && !attached
        y: -bar.radius
        height: bar.barHeight + bar.radius
        radius: bar.radius
        color: Style.panel(Theme.surface)
        border.color: Theme.outline
        border.width: 1
    }

    // Island backgrounds, under the strip's widgets.
    Repeater {
        // Only the islands of this screen's popups.
        model: Popups.allIslands.filter(i => i.bar === bar)
        IslandShape { required property var modelData; src: modelData }
    }

    Item {
        id: strip
        width: bar.width
        height: bar.barHeight

        // Clicking empty bar space closes an open popup.
        MouseArea { anchors.fill: parent; onClicked: Popups.close() }

        // A dynamic island hanging below the bar (see popups/Island.qml).


        // Solid: one bar across the whole width. Its bottom line leaves a gap
        // where an island hangs from it.
        Rectangle {
            visible: bar.style === "solid"
            anchors.fill: parent
            color: Style.panel(Theme.surface)
            Rectangle {
                anchors { left: parent.left; bottom: parent.bottom }
                width: bar.solidAttached ? Math.max(0, bar.solidAttach.x0) : parent.width
                height: 1
                color: Theme.surfaceContainer
            }
            Rectangle {
                visible: bar.solidAttached
                anchors { right: parent.right; bottom: parent.bottom }
                width: bar.solidAttached ? Math.max(0, parent.width - bar.solidAttach.x1) : 0
                height: 1
                color: Theme.surfaceContainer
            }
        }

        // Segments: the corners that touch the screen edges are pushed off screen,
        // so only the inner corners are rounded.
        // When an island extends a segment, the segment squares the corners it
        // joins at and drops its bottom border along the seam.
        Segment {   // left
            id: leftSeg
            index: 0
            baseX: -bar.radius
            baseWidth: area.x + leftRow.x + leftRow.width + bar.edge + bar.radius
        }
        Segment {   // centre
            id: centerSeg
            index: 1
            baseX: area.x + centerRow.x - bar.edge
            baseWidth: centerRow.width + bar.edge * 2
        }
        Segment {   // right
            id: rightSeg
            index: 2
            baseX: area.x + rightRow.x - bar.edge
            baseWidth: bar.width - baseX + bar.radius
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
                VpnPill { flat: bar.flat; barItem: true }
                WifiPill { flat: bar.flat; barItem: true }
                BatteryPill { flat: bar.flat; barItem: true }
                QuickSettingsButton { flat: bar.flat; barItem: true }
            }
        }
    }
}
