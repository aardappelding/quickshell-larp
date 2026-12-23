import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.config
import qs.widgets

Page {
    id: page
    title: "Bluetooth"
    subtitle: "Pair and connect Bluetooth devices."

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values.slice().sort((a, b) =>
        (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)) : []

    // Stop scanning when leaving the page.
    onVisibleChanged: if (!visible && adapter && adapter.discovering) adapter.discovering = false

    // A device may connect by itself once it is trusted, so only after pairing worked.
    property var pairingDevice: null
    Connections {
        target: page.pairingDevice
        function onPairedChanged() {
            if (page.pairingDevice.paired) page.pairingDevice.trusted = true;
            page.pairingDevice = null;
        }
    }

    function deviceIcon(icon) {
        if (/headset|headphone/.test(icon)) return "";
        if (/audio|speaker/.test(icon)) return "󰓃";
        if (/keyboard/.test(icon)) return "";
        if (/mouse/.test(icon)) return "󰍽";
        if (/phone/.test(icon)) return "";
        if (/computer/.test(icon)) return "";
        if (/game/.test(icon)) return "";
        return "";
    }

    SettingsCard {
        title: "Adapter"

        Text {
            visible: !page.adapter
            text: "No Bluetooth adapter found. Is bluetoothd running?"
            color: Theme.danger
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        }

        SettingsItem {
            visible: !!page.adapter
            title: "Enabled"
            description: page.adapter ? "Adapter: " + page.adapter.name : ""
            ToggleSwitch {
                checked: page.adapter ? page.adapter.enabled : false
                onToggled: page.adapter.enabled = !page.adapter.enabled
            }
        }

        SettingsItem {
            visible: !!page.adapter && page.adapter.enabled
            title: "Search for devices"
            description: page.adapter && page.adapter.discovering ? "Searching... put your device in pairing mode." : "Find new devices nearby."
            ToggleSwitch {
                checked: page.adapter ? page.adapter.discovering : false
                onToggled: page.adapter.discovering = !page.adapter.discovering
            }
        }
    }

    SettingsCard {
        visible: !!page.adapter && page.adapter.enabled
        title: "Devices"

        Text {
            visible: page.devices.length === 0
            text: "No devices yet. Turn on search to find some."
            color: Theme.onSurfaceVariantColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        }

        Repeater {
            model: page.devices

            RowLayout {
                id: row
                required property var modelData
                readonly property var dev: modelData
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: page.deviceIcon(row.dev.icon)
                    color: row.dev.connected ? Theme.primary : Theme.onSurfaceColor
                    font.family: Fonts.iconFamily; font.pointSize: 15 * Fonts.scale
                    Layout.preferredWidth: 24
                    horizontalAlignment: Text.AlignHCenter
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: row.dev.name || row.dev.address
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.pointSize: 10.5 * Fonts.scale; font.weight: (row.dev.connected) ? Fonts.boldWeight : Fonts.weight
                    }
                    Text {
                        text: (row.dev.pairing ? "Pairing..." : row.dev.connected ? "Connected" : row.dev.paired ? "Paired" : "Not paired")
                            + (row.dev.batteryAvailable ? " · " + Math.round(row.dev.battery * 100) + "% battery" : "")
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                    }
                }
                Pill {
                    visible: row.dev.paired
                    text: "Forget"
                    onClicked: row.dev.forget()
                }
                Pill {
                    text: row.dev.connected ? "Disconnect" : row.dev.paired ? "Connect" : "Pair"
                    onClicked: {
                        if (row.dev.connected) row.dev.disconnect();
                        else if (row.dev.paired) row.dev.connect();
                        else { page.pairingDevice = row.dev; row.dev.pair(); }
                    }
                }
            }
        }
    }
}
