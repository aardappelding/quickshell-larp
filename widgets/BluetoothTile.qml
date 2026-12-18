import QtQuick
import Quickshell.Bluetooth
import qs.config
import qs.services

// Click toggles Bluetooth, the chevron lists devices, right click opens settings.
ToggleTile {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: adapter ? adapter.devices.values.filter(d => d.connected) : []

    icon: active ? "" : "󰂲"
    label: "Bluetooth"
    sublabel: !active ? "Off"
        : connected.length === 1 ? connected[0].name
        : connected.length > 1 ? connected.length + " devices"
        : "On"
    active: adapter ? adapter.enabled : false
    onToggled: if (adapter) adapter.enabled = !adapter.enabled
    onSecondaryClicked: Popups.openSettings("bluetooth")
}
