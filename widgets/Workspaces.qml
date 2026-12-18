import QtQuick
import Quickshell.I3
import qs.config
import qs.services

// --- Animated Native IPC Workspaces Module ---
Rectangle {
    id: wsPill
    height: 36
    width: wsRow.width + 16
    radius: height / 2
    property bool flat: false
    color: flat ? "transparent" : Theme.surfaceContainer

    property int activeNum: I3.focusedWorkspace ? I3.focusedWorkspace.number : 1

    Rectangle {
        width: 28; height: 28; radius: 14; y: 4
        color: Theme.primary
        x: 8 + (Math.max(0, Math.min(wsPill.activeNum - 1, Settings.workspaceCount - 1)) * 36)
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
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

                Text {
                    anchors.centerIn: parent
                    text: (parent.index + 1).toString()
                    color: parent.isActive ? Theme.onPrimaryColor : Theme.onSurfaceColor
                    font.family: "Fira Code"
                    font.bold: true
                    Behavior on color { ColorAnimation { duration: 300 } }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: { Popups.close(); I3.dispatch("workspace number " + (parent.index + 1)) }
                }
            }
        }
    }
}
