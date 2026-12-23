import QtQuick
import qs.config
import qs.services

Pill {
    icon: SystemState.getWifiIcon(Network.wifiConnected ? Network.wifiSignal : 0)
    tooltipText: Network.wifiText
    onHoveredChanged: if (hovered) Network.refresh()
    onClicked: Popups.close()
}
