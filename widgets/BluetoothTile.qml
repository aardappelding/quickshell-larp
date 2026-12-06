import QtQuick
import Quickshell
import qs.config
import qs.services

// Left click toggles, right click opens the manager.
Rectangle {
    implicitHeight: 60; radius: 12
    color: SystemState.isBtOn ? Theme.primary : Theme.surfaceContainer
    Text { anchors.centerIn: parent; text: "  Bluetooth"; font.bold: true; color: SystemState.isBtOn ? Theme.onPrimaryColor : Theme.onSurfaceColor; font.family: "Symbols Nerd Font" }
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton) SystemState.toggleBluetooth();
            else { Quickshell.execDetached(["blueman-manager"]); Popups.close(); }
        }
    }
}
