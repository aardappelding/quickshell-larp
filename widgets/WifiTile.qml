import QtQuick
import qs.config
import qs.services

// Click toggles Wi-Fi, the chevron lists networks, right click opens settings.
ToggleTile {
    icon: active ? SystemState.getWifiIcon(Network.wifiSignal) : "󰤮"
    label: "Wi-Fi"
    sublabel: !active ? "Off" : Wifi.active ? Wifi.active.name : "Not connected"
    active: Wifi.enabled
    onToggled: Wifi.toggle()
    onSecondaryClicked: Popups.openSettings("network")
}
