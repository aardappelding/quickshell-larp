import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Network"
    subtitle: "Wi-Fi networks, VPN profiles and connection details."

    property string passwordFor: ""   // SSID whose password field is open

    property string tab: "wifi"       // wifi, vpn

    // A settings search can point at something on the other tab: show that one first.
    readonly property var vpnTitles: ["VPN connections", "Import a profile", "Make a new profile"]
    function pickTab() {
        if (Popups.settingsFocus !== "") tab = vpnTitles.indexOf(Popups.settingsFocus) >= 0 ? "vpn" : "wifi";
    }
    Connections { target: Popups; function onSettingsFocusChanged() { page.pickTab() } }

    Component.onCompleted: { pickTab(); Wifi.scan(true); }
    Timer { interval: 10000; running: page.visible; repeat: true; onTriggered: Wifi.scan(false) }

    SegmentedControl {
        Layout.preferredWidth: 260
        model: [{ key: "wifi", label: "Wi-Fi" }, { key: "vpn", label: "VPN" }]
        currentKey: page.tab
        onSelected: key => page.tab = key
    }

    VpnSection {
        visible: page.tab === "vpn"
        Layout.fillWidth: true
    }

    ColumnLayout {
        visible: page.tab === "wifi"
        Layout.fillWidth: true
        spacing: Style.s(16)

        SettingsCard {
            title: "Wi-Fi"

            SettingsItem {
                title: "Enabled"
                description: "Turn the wireless radio on or off."
                ToggleSwitch { checked: SystemState.isWifiOn; onToggled: SystemState.toggleWifi() }
            }

            SettingsItem {
                visible: SystemState.isWifiOn
                title: "Available networks"
                description: Wifi.scanning ? "Scanning..." : Wifi.networks.length + " networks found"
                Pill { icon: ""; text: "Scan"; onClicked: Wifi.scan(true) }
            }

            Text {
                visible: Wifi.error !== ""
                Layout.fillWidth: true
                text: Wifi.error
                color: Theme.danger
                wrapMode: Text.Wrap
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
            }

            ColumnLayout {
                visible: SystemState.isWifiOn
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: Wifi.networks

                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property var net: modelData
                        readonly property bool asking: page.passwordFor === net.ssid

                        Layout.fillWidth: true
                        implicitHeight: col.implicitHeight + 16
                        radius: Style.r(12)
                        color: net.active ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.15)
                             : rowArea.containsMouse ? Theme.surface : "transparent"

                        MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true }

                        ColumnLayout {
                            id: col
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text {
                                    text: SystemState.getWifiIcon(row.net.signal)
                                    color: row.net.active ? Theme.primary : Theme.onSurfaceColor
                                    font.family: Fonts.iconFamily; font.pointSize: 14 * Fonts.scale
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.net.ssid
                                        elide: Text.ElideRight
                                        color: Theme.onSurfaceColor
                                        font.family: Fonts.family; font.pointSize: 10.5 * Fonts.scale; font.weight: (row.net.active) ? Fonts.boldWeight : Fonts.weight
                                    }
                                    Text {
                                        text: (row.net.active ? "Connected" : row.net.saved ? "Saved" : row.net.secure ? "Secured" : "Open")
                                            + " · " + row.net.signal + "%"
                                        color: Theme.onSurfaceVariantColor
                                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                                    }
                                }
                                Text {
                                    visible: row.net.secure
                                    text: ""
                                    color: Theme.onSurfaceVariantColor
                                    font.family: Fonts.iconFamily; font.pointSize: 10 * Fonts.scale
                                }
                                Pill {
                                    visible: row.net.saved && !row.net.active
                                    text: "Forget"
                                    onClicked: Wifi.forget(row.net)
                                }
                                Pill {
                                    text: Wifi.busySsid === row.net.ssid ? "Connecting..." : row.net.active ? "Disconnect" : "Connect"
                                    onClicked: {
                                        if (Wifi.busySsid !== "") return;
                                        if (row.net.active) Wifi.disconnect(row.net);
                                        else if (row.net.secure && !row.net.saved) { page.passwordFor = row.net.ssid; pw.text = ""; pw.focusInput(); }
                                        else Wifi.connect(row.net, "");
                                    }
                                }
                            }

                            RowLayout {
                                visible: row.asking
                                Layout.fillWidth: true
                                spacing: 8
                                TextField {
                                    id: pw
                                    Layout.fillWidth: true
                                    placeholder: "Password for " + row.net.ssid
                                    echoMode: TextInput.Password
                                    onAccepted: if (text !== "") { Wifi.connect(row.net, text); page.passwordFor = ""; }
                                }
                                Pill { text: "Cancel"; onClicked: page.passwordFor = "" }
                                Pill {
                                    text: "Join"
                                    onClicked: if (pw.text !== "") { Wifi.connect(row.net, pw.text); page.passwordFor = ""; }
                                }
                            }
                        }
                    }
                }
            }
        }

        SettingsCard {
            title: "Connection details"

            Text {
                Layout.fillWidth: true
                text: Network.wifiText + (Network.ethText !== "" ? "\n\n" + Network.ethText : "")
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                lineHeight: 1.2
            }

            SettingsItem {
                title: "Advanced"
                description: "Static IPs and other connection settings."
                Pill { icon: ""; text: "Open editor"; onClicked: { Quickshell.execDetached(["nm-connection-editor"]); Popups.close(); } }
            }
        }
    }
}
