import QtQuick
import Quickshell
import qs.config
import qs.services

// Left click toggles, right click opens the manager.
Rectangle {
    implicitHeight: 60; radius: 12
    color: SystemState.isWifiOn ? Theme.primary : Theme.surfaceContainer
    Text { anchors.centerIn: parent; text: "  Wi-Fi"; font.bold: true; color: SystemState.isWifiOn ? Theme.onPrimaryColor : Theme.onSurfaceColor; font.family: "Symbols Nerd Font" }
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton) SystemState.toggleWifi();
            else { Quickshell.execDetached(["nm-connection-editor"]); Popups.close(); }
        }
    }
}
