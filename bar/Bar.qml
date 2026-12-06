import QtQuick
import Quickshell
import qs.services
import qs.widgets

PanelWindow {
    anchors { top: true; left: true; right: true }
    implicitHeight: 56
    color: "transparent"

    // Clicking empty bar space closes an open popup.
    MouseArea { anchors.fill: parent; onClicked: Popups.close() }

    Item {
        anchors.fill: parent
        anchors.topMargin: 10; anchors.leftMargin: 20; anchors.rightMargin: 20

        // Left
        Row {
            anchors.left: parent.left
            spacing: 10
            LauncherPill {}
            Workspaces {}
            CpuPill {}
            TempPill {}
            MemoryPill {}
        }

        // Center
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            ClockPill {}
        }

        // Right
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            MediaPill {}
            VolumePill {}
            EthernetPill {}
            WifiPill {}
            BatteryPill {}
            QuickSettingsButton {}
        }
    }
}
