import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.config
import qs.services
import qs.widgets

BarPopup {
    id: popup
    name: "quicksettings"
    side: "right"
    closeButton: false
    // Sized from its content (at least 380 wide), so nothing runs over the edge
    // and it grows with the font from config/fonts.json.
    popupWidth: Math.max(380, content.implicitWidth + 40)
    // Fits its content, so it grows when a Wi-Fi / Bluetooth list is open.
    popupHeight: content.implicitHeight + 40

    // "wifi", "bluetooth" or "" (no list open)
    property string expanded: ""
    function toggleList(name) {
        expanded = expanded === name ? "" : name;
        // Show the networks NetworkManager already knows, then look for new ones.
        if (expanded === "wifi") { Wifi.scan(false); rescan.restart(); }
    }
    onShownChanged: if (shown) Power.refresh(); else expanded = ""

    readonly property var btAdapter: Bluetooth.defaultAdapter
    // Paired devices only; new ones are paired from Settings.
    readonly property var btDevices: btAdapter ? btAdapter.devices.values.filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name)) : []

    Timer { id: rescan; interval: 400; onTriggered: Wifi.scan(true) }
    Timer { interval: 10000; running: popup.expanded === "wifi"; repeat: true; onTriggered: Wifi.scan(false) }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 20
        spacing: Style.s(15)

        RowLayout {
            spacing: Style.s(15); Layout.fillWidth: true
            WifiTile {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                expanded: popup.expanded === "wifi"
                onExpandClicked: popup.toggleList("wifi")
            }
            BluetoothTile {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                expanded: popup.expanded === "bluetooth"
                onExpandClicked: popup.toggleList("bluetooth")
            }
        }

        // ---- Network / device list ----
        Rectangle {
            id: listPanel
            visible: popup.expanded !== ""
            Layout.fillWidth: true
            Layout.preferredHeight: height
            height: Math.min(listCol.implicitHeight, 5 * 44) + header.height + 24
            radius: Style.r(14)
            color: Theme.surfaceContainer

            RowLayout {
                id: header
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                Text {
                    Layout.fillWidth: true
                    text: popup.expanded === "wifi"
                        ? (Wifi.scanning ? "Scanning..." : "Wi-Fi networks")
                        : "Bluetooth devices"
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 9.5 * Fonts.scale; font.weight: Fonts.boldWeight
                }
                Text {
                    text: "More settings"
                    color: Theme.primary
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Popups.openSettings(popup.expanded === "wifi" ? "network" : "bluetooth")
                    }
                }
            }

            Flickable {
                anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom; margins: 6; topMargin: 6 }
                contentHeight: listCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: listCol
                    width: parent.width

                    // Messages
                    Text {
                        width: parent.width; leftPadding: 6; topPadding: 4; bottomPadding: 8
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        text: popup.expanded === "wifi"
                            ? (!SystemState.isWifiOn ? "Wi-Fi is off." : Wifi.error !== "" ? Wifi.error
                               : Wifi.networks.length === 0 ? (Wifi.scanning ? "Looking for networks..." : "No networks found.") : "")
                            : (!popup.btAdapter || !popup.btAdapter.enabled ? "Bluetooth is off."
                               : popup.btDevices.length === 0 ? "No paired devices. Pair one in Settings." : "")
                        color: Wifi.error !== "" && popup.expanded === "wifi" ? Theme.danger : Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                    }

                    // Wi-Fi rows
                    Repeater {
                        model: popup.expanded === "wifi" && SystemState.isWifiOn ? Wifi.networks : []
                        ListRow {
                            required property var modelData
                            icon: SystemState.getWifiIcon(modelData.signal)
                            title: modelData.ssid
                            subtitle: Wifi.busySsid === modelData.ssid ? "Connecting..."
                                : modelData.active ? "Connected"
                                : modelData.saved ? "Saved" : modelData.secure ? "Secured" : "Open"
                            highlighted: modelData.active
                            trailing: modelData.secure ? "" : ""
                            onClicked: {
                                if (modelData.active || Wifi.busySsid !== "") return;
                                // A new secured network needs a password: do that in Settings.
                                if (modelData.secure && !modelData.saved) Popups.openSettings("network");
                                else Wifi.connect(modelData, "");
                            }
                        }
                    }

                    // Bluetooth rows
                    Repeater {
                        model: popup.expanded === "bluetooth" && popup.btAdapter && popup.btAdapter.enabled ? popup.btDevices : []
                        ListRow {
                            required property var modelData
                            icon: /headset|headphone/.test(modelData.icon) ? "" : /mouse/.test(modelData.icon) ? "󰍽"
                                : /keyboard/.test(modelData.icon) ? "" : /phone/.test(modelData.icon) ? "" : ""
                            title: modelData.name || modelData.address
                            subtitle: (modelData.state === BluetoothDeviceState.Connecting ? "Connecting..."
                                : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting..."
                                : modelData.connected ? "Connected" : "Not connected")
                                + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                            highlighted: modelData.connected
                            trailing: modelData.connected ? "" : ""
                            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                        }
                    }
                }
            }
        }

        BrightnessSlider {}
        VolumeSlider {}

        // ---- TLP power mode ----
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: ""
                    color: Theme.onSurfaceColor
                    font.family: Fonts.iconFamily; font.pointSize: Qt.application.font.pointSize * Fonts.scale
                }
                Text {
                    Layout.fillWidth: true
                    text: "Power mode" + (Power.mode === "auto" ? (Power.onAC ? " · on charger" : " · on battery") : "")
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                }
            }
            SegmentedControl {
                Layout.fillWidth: true
                model: [
                    { key: "ac", label: "AC" },
                    { key: "bat", label: "Battery" },
                    { key: "auto", label: "Auto" }
                ]
                currentKey: Power.mode
                enabled: !Power.busy
                onSelected: (key) => Power.setMode(key)
            }
            Text {
                visible: Power.error !== ""
                Layout.fillWidth: true
                text: Power.error
                color: Theme.danger
                wrapMode: Text.Wrap
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter; spacing: 15
            Pill { icon: ""; text: "Media"; onClicked: Popups.toggle("mediaplayer") }
            Pill { icon: "\uf1fc"; text: "Theme"; onClicked: Popups.openSettings("wallpaper") }
            Pill { icon: ""; text: "Settings"; onClicked: Popups.openSettings() }
        }

        PowerButtons {
            Layout.fillWidth: true; Layout.alignment: Qt.AlignHCenter
        }
    }
}
