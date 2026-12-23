import QtQuick
import qs.config
import qs.services

// Only shown while a cable connection is up.
Pill {
    visible: Network.ethConnected
    icon: "󰈀"
    tooltipText: Network.ethText
    onHoveredChanged: if (hovered) Network.refresh()
    onClicked: Popups.close()
}
