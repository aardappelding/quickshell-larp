import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.widgets

// The VPN tab of the Network page.
ColumnLayout {
    id: root
    spacing: Style.s(16)

    property string openUuid: ""      // profile whose details are open
    property string confirmUuid: ""   // profile whose Delete asks for a second click
    property bool making: false       // the "new profile" form is open
    property string formError: ""
    property string kind: "wireguard" // of the new profile: wireguard, strongswan, l2tp
    readonly property bool pluginMissing: kind !== "wireguard" && Vpn.plugins[kind] === false

    Timer { interval: 4000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: Vpn.refresh() }
    Timer { id: confirmTimer; interval: 4000; onTriggered: root.confirmUuid = "" }
    onOpenUuidChanged: {
        confirmUuid = "";
        const p = Vpn.profiles.find(x => x.uuid === openUuid);
        if (openUuid !== "" && p && p.wireguard) Vpn.loadPublicKey(openUuid);
    }
    Connections {
        target: Vpn
        function onAdded() { root.making = false; form.clear(); root.openUuid = Vpn.lastAdded; }
        // A new profile is opened before it is in the list.
        function onProfilesChanged() {
            const p = Vpn.profiles.find(x => x.uuid === root.openUuid);
            if (p && p.wireguard) Vpn.loadPublicKey(p.uuid);
        }
    }

    function bytes(n) {
        const u = ["B", "KB", "MB", "GB"];
        let i = 0;
        while (n >= 1000 && i < u.length - 1) { n /= 1000; i++; }
        return (i === 0 || n >= 100 ? Math.round(n) : n.toFixed(1)) + " " + u[i];
    }
    function statusOf(p) {
        if (Vpn.busyUuid === p.uuid || p.busy) return "Working...";
        if (!p.active) return "Not connected";
        if (!p.wireguard) return "Connected";
        // WireGuard never reports a failed connection; no data back means the server doesn't answer.
        return p.received > 0 ? "Connected · " + bytes(p.received) + " received" : "On, but no answer from the server yet";
    }

    component Info: Text {
        Layout.fillWidth: true
        color: Theme.onSurfaceVariantColor
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
    }
    component Field: RowLayout {
        id: field
        property string label: ""
        property alias text: input.text
        property alias placeholder: input.placeholder
        property alias echoMode: input.echoMode
        Layout.fillWidth: true
        spacing: 12
        Text {
            Layout.preferredWidth: 150 * Fonts.scale
            text: field.label
            textFormat: Text.PlainText
            color: Theme.onSurfaceColor
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
        }
        TextField { id: input; Layout.fillWidth: true; onAccepted: form.submit() }
        // Fields for a file get a button to choose it.
        property var filters: null
        Pill {
            visible: field.filters !== null
            text: "Choose..."
            onClicked: FilePicker.pick("Choose: " + field.label, field.filters, p => input.text = p)
        }
    }

    SettingsCard {
        title: "VPN connections"

        Info { visible: Vpn.profiles.length === 0; text: "No VPN profiles yet. Import one or make a new one below." }
        Info { visible: Vpn.error !== ""; text: Vpn.error; color: Theme.danger }
        Info { visible: Vpn.note !== ""; text: Vpn.note }

        ColumnLayout {
            visible: Vpn.profiles.length > 0
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: Vpn.profiles

                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var vpn: modelData
                    readonly property bool open: root.openUuid === vpn.uuid

                    Layout.fillWidth: true
                    implicitHeight: col.implicitHeight + 16
                    radius: Style.r(12)
                    color: vpn.active ? Qt.alpha(Theme.primary, 0.15)
                         : rowArea.containsMouse || open ? Theme.surface : "transparent"

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openUuid = row.open ? "" : row.vpn.uuid
                    }

                    ColumnLayout {
                        id: col
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Text {
                                text: "\u{f0582}" // vpn
                                color: row.vpn.active ? Theme.primary : Theme.onSurfaceColor
                                font.family: Fonts.iconFamily; font.pointSize: 14 * Fonts.scale
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: row.vpn.name
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: Theme.onSurfaceColor
                                    font.family: Fonts.family; font.pointSize: 10.5 * Fonts.scale; font.weight: row.vpn.active ? Fonts.boldWeight : Fonts.weight
                                }
                                Info { text: row.vpn.kind + " · " + root.statusOf(row.vpn); font.pointSize: 8.5 * Fonts.scale }
                            }
                            Pill {
                                text: row.vpn.active || row.vpn.busy ? "Disconnect" : "Connect"
                                opacity: Vpn.busyUuid !== "" ? 0.5 : 1
                                onClicked: row.vpn.active || row.vpn.busy ? Vpn.disconnect(row.vpn) : Vpn.connect(row.vpn)
                            }
                        }

                        ColumnLayout {
                            visible: row.open
                            Layout.fillWidth: true
                            spacing: 10

                            Info {
                                visible: text !== ""
                                lineHeight: 1.2
                                text: [row.vpn.endpoint ? "Server: " + row.vpn.endpoint : "",
                                       row.vpn.address ? "Address: " + row.vpn.address : "",
                                       row.vpn.wireguard ? "Traffic: " + (row.vpn.allTraffic ? "everything goes through the VPN" : "only the VPN's own networks") : ""]
                                      .filter(l => l !== "").join("\n")
                            }
                            SettingsItem {
                                visible: row.vpn.wireguard
                                title: "This computer's public key"
                                description: Vpn.publicKeys[row.vpn.uuid] || "..."
                                Pill {
                                    id: copy
                                    text: copied.running ? "Copied" : "Copy"
                                    onClicked: {
                                        const k = Vpn.publicKeys[row.vpn.uuid];
                                        if (k) { Quickshell.execDetached(["wl-copy", k]); copied.restart(); }
                                    }
                                    Timer { id: copied; interval: 1500 }
                                }
                            }
                            SettingsItem {
                                visible: row.vpn.wireguard
                                title: "Connect automatically"
                                description: "Turn this VPN on when the computer starts."
                                ToggleSwitch { checked: row.vpn.auto; onToggled: Vpn.setAuto(row.vpn, !row.vpn.auto) }
                            }
                            SettingsItem {
                                title: "Delete this profile"
                                description: "Its keys are removed too. You can't undo this."
                                Pill {
                                    icon: "\uf1f8"; iconColor: Theme.danger
                                    text: root.confirmUuid === row.vpn.uuid ? "Really delete?" : "Delete"
                                    onClicked: {
                                        if (root.confirmUuid !== row.vpn.uuid) { root.confirmUuid = row.vpn.uuid; confirmTimer.restart(); return; }
                                        root.openUuid = "";
                                        Vpn.remove(row.vpn);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    SettingsCard {
        title: "Add a profile"

        SettingsItem {
            title: "Import a profile"
            description: "A WireGuard .conf file from your VPN provider or server."
            Pill { text: Vpn.adding ? "Adding..." : "Choose file..."; onClicked: Vpn.choose() }
        }
        SettingsItem {
            title: "Make a new profile"
            description: "WireGuard, IKEv2 or L2TP/IPsec. Fill in the server's details yourself."
            Pill { text: root.making ? "Cancel" : "New"; onClicked: { root.making = !root.making; root.formError = ""; form.clear(); } }
        }

        ColumnLayout {
            id: form
            visible: root.making
            Layout.fillWidth: true
            spacing: 8

            readonly property bool wg: root.kind === "wireguard"
            readonly property bool ike: root.kind === "strongswan"
            readonly property bool l2tp: root.kind === "l2tp"
            property string method: "eap"
            readonly property var certFiles: ["Certificates | *.pem *.crt *.cer *.der", "All files | *"]

            function clear() {
                for (const f of [name, address, dns, serverKey, endpoint, allowed, psk, keepalive, privateKey,
                                 server, user, password, sharedKey, domain, ca, serverId, localId, userCert, userKey]) f.text = "";
            }
            function submit() {
                if (root.pluginMissing) return;
                const t = f => f.text.trim();
                root.formError = wg ? Vpn.create({
                    name: t(name), address: t(address), dns: t(dns), publicKey: t(serverKey), endpoint: t(endpoint),
                    allowedIps: t(allowed), presharedKey: t(psk), keepalive: t(keepalive), privateKey: t(privateKey)
                }) : ike ? Vpn.createIkev2({
                    name: t(name), server: t(server), method: method, user: t(user),
                    password: method === "psk" ? sharedKey.text : password.text, ca: t(ca), serverId: t(serverId), localId: t(localId),
                    userCert: t(userCert), userKey: t(userKey)
                }) : Vpn.createL2tp({
                    name: t(name), server: t(server), user: t(user), password: password.text, psk: sharedKey.text, domain: t(domain)
                });
            }

            SegmentedControl {
                Layout.preferredWidth: 390
                Layout.bottomMargin: 4
                model: [{ key: "wireguard", label: "WireGuard" }, { key: "strongswan", label: "IKEv2" }, { key: "l2tp", label: "L2TP/IPsec" }]
                currentKey: root.kind
                onSelected: key => { root.kind = key; root.formError = ""; }
            }
            Info {
                visible: root.pluginMissing
                text: "This needs a package: sudo xbps-install NetworkManager-" + root.kind + "\nRestart the computer after installing it."
                color: Theme.danger
            }

            Field { id: name; label: "Name"; placeholder: form.wg ? "Home" : "Work" }

            // WireGuard
            Field { visible: form.wg; id: endpoint; label: "Server and port"; placeholder: "vpn.example.com:51820" }
            Field { visible: form.wg; id: serverKey; label: "Server's public key"; placeholder: "44 characters ending in =" }
            Field { visible: form.wg; id: address; label: "This computer's address"; placeholder: "10.0.0.2/32" }
            Field { visible: form.wg; id: dns; label: "DNS server"; placeholder: "Optional" }
            Field { visible: form.wg; id: allowed; label: "Traffic to send"; placeholder: "Everything (0.0.0.0/0, ::/0)" }
            Field { visible: form.wg; id: psk; label: "Preshared key"; placeholder: "Optional"; echoMode: TextInput.Password }
            Field { visible: form.wg; id: keepalive; label: "Keepalive (seconds)"; placeholder: "Optional, 25 is usual" }
            Field { visible: form.wg; id: privateKey; label: "Private key"; placeholder: "Leave empty to make a new one"; echoMode: TextInput.Password }

            // IPsec
            Field { visible: !form.wg; id: server; label: "Server"; placeholder: "vpn.example.com" }
            SettingsItem {
                visible: form.ike
                title: "Sign in with"
                Dropdown {
                    model: [{ key: "eap", label: "Username and password" }, { key: "psk", label: "Shared key" }, { key: "cert", label: "Certificate" }]
                    currentKey: form.method
                    onSelected: key => form.method = key
                }
            }
            Field { visible: form.l2tp || form.ike && form.method === "eap"; id: user; label: "Username" }
            Field { visible: form.l2tp || form.ike && form.method === "eap"; id: password; label: "Password"; echoMode: TextInput.Password }
            Field { visible: form.l2tp || form.ike && form.method === "psk"; id: sharedKey; label: "Shared key"; echoMode: TextInput.Password; placeholder: form.ike ? "20 characters or more" : "Also called IPsec secret" }
            Field { visible: form.l2tp; id: domain; label: "Windows domain"; placeholder: "Optional" }
            Field { visible: form.ike && form.method === "cert"; id: userCert; label: "Your certificate"; filters: form.certFiles }
            Field { visible: form.ike && form.method === "cert"; id: userKey; label: "Your private key"; placeholder: "Without a password on it"; filters: ["Keys | *.pem *.key *.der", "All files | *"] }
            Field { visible: form.ike && form.method !== "psk"; id: ca; label: "Server's CA certificate"; placeholder: "Only if the server uses its own"; filters: form.certFiles }
            Field { visible: form.ike; id: serverId; label: "Server's identity"; placeholder: "Optional, the server name by default" }
            Field { visible: form.ike; id: localId; label: "Your identity"; placeholder: "Optional" }

            Info { visible: root.formError !== ""; text: root.formError; color: Theme.danger }
            Info { visible: Vpn.error !== ""; text: Vpn.error; color: Theme.danger }
            RowLayout {
                Layout.fillWidth: true
                Info { visible: form.wg; text: "Afterwards, add this computer's public key to the server." }
                Item { visible: !form.wg; Layout.fillWidth: true }
                Pill { text: Vpn.adding ? "Adding..." : "Add profile"; opacity: root.pluginMissing ? 0.5 : 1; onClicked: form.submit() }
            }
        }
    }
}
