import QtQuick
import Quickshell.I3
import qs.config
import qs.services

// --- Animated Native IPC Workspaces Module ---
Rectangle {
    id: wsPill
    height: 36
    width: wsRow.width + 16
    radius: Style.r(height / 2)
    property bool flat: false
    color: flat ? "transparent" : Style.panel(Theme.surfaceContainer)
    // The same outline as the popups.
    border.width: 2
    border.color: flat ? "transparent" : Theme.outline

    property int activeNum: I3.focusedWorkspace ? I3.focusedWorkspace.number : 1

    Rectangle {
        width: 28; height: 28; radius: 14; y: 4
        color: Theme.primary
        x: 8 + (Math.max(0, Math.min(wsPill.activeNum - 1, Settings.workspaceCount - 1)) * 36)
        Behavior on x { NumberAnimation { duration: Style.d(300); easing.type: Easing.OutCubic } }
    }

    Row {
        id: wsRow
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: Settings.workspaceCount
            Item {
                required property int index
                width: 28; height: 28
                property bool isActive: wsPill.activeNum === (index + 1)

                // Same hover as the other buttons on the segmented and solid bar
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    visible: wsPill.flat && !parent.isActive
                    color: wsArea.containsMouse ? Theme.hoverFill : "transparent"
                    Behavior on color { ColorAnimation { duration: Style.d(150) } }
                }

                Text {
                    anchors.centerIn: parent
                    text: (parent.index + 1).toString()
                    color: parent.isActive ? Theme.onPrimaryColor : Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: Qt.application.font.pointSize * Fonts.scale
                    font.weight: Fonts.boldWeight
                    Behavior on color { ColorAnimation { duration: Style.d(300) } }
                }

                MouseArea {
                    id: wsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { Popups.close(); I3.dispatch("workspace number " + (parent.index + 1)) }
                }
            }
        }
    }
}
