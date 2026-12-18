import QtQuick
import qs.config
import qs.services

// Click toggles Wi-Fi, the chevron lists networks, right click opens settings.
ToggleTile {
    icon: SystemState.isWifiOn ? SystemState.getWifiIcon(Network.wifiSignal) : "󰤮"
    label: "Wi-Fi"
    sublabel: !SystemState.isWifiOn ? "Off" : Network.wifiConnected ? (Network.info.wifi_ssid || "Connected") : "Not connected"
    active: SystemState.isWifiOn
    onToggled: SystemState.toggleWifi()
    onSecondaryClicked: Popups.openSettings("network")
}
