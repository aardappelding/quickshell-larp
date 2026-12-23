import QtQuick
import qs.config
import qs.services

// Only shown while a VPN is connected. Click: the VPN settings.
Pill {
    visible: Network.vpns.length > 0
    icon: "\u{f099d}"
    tooltipText: Network.vpnText
    onHoveredChanged: if (hovered) Network.refresh()
    onClicked: Popups.openSettings("vpn")
}
