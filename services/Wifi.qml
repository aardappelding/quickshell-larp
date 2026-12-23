pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi networks, straight from NetworkManager over D-Bus. Passwords never go on a
// command line, where every other program could read them.
Singleton {
    id: root

    // The pages use these: Quickshell.Networking has a type called Network too, which
    // hides our own Network service in every file that imports it.
    readonly property bool enabled: Networking.wifiEnabled
    function toggle() { Networking.wifiEnabled = !Networking.wifiEnabled; }

    readonly property var devices: Networking.devices.values.filter(d => d.type === DeviceType.Wifi)
    // WifiNetwork objects, one per name.
    readonly property var found: {
        const byName = {};
        for (const d of devices)
            for (const n of d.networks.values)
                if (n.name !== "" && (!byName[n.name] || n.connected)) byName[n.name] = n;
        return Object.values(byName);
    }
    readonly property var active: found.find(n => n.connected) || null

    // For lists: the connected one first, then saved ones, then the strongest. Rows keep
    // their place while the signal only wobbles, so a half-typed password stays.
    readonly property ScriptModel networks: ScriptModel {
        values: root.found.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known)
            || (root.bars(b) - root.bars(a)) || a.name.localeCompare(b.name))
    }

    // Lists that are on screen. Only then is there a search for networks.
    property int viewers: 0
    Instantiator {
        model: root.devices
        Binding {
            required property var modelData
            target: modelData
            property: "scannerEnabled"
            value: root.viewers > 0
        }
    }

    property var trying: null        // network being connected to
    readonly property string busySsid: trying ? trying.name : ""
    property string error: ""
    // The saved password is wrong or missing: ask for it.
    signal passwordNeeded(string ssid)

    function percent(net) { return net ? Math.round(net.signalStrength * 100) : 0; }
    function bars(net) { return Math.min(3, Math.floor(net.signalStrength * 4)); }
    function isOpen(net) { return net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe; }
    // Only a password is needed, not a user name or certificate.
    function takesPassword(net) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(net.security);
    }

    // `password` is only needed for new secured networks.
    function connect(net, password) {
        error = "";
        if (!password && !net.known && !isOpen(net) && !takesPassword(net)) {
            error = net.name + " needs more than a password. Add it with Settings > Network > Advanced.";
            return;
        }
        trying = net;
        giveUp.restart();
        if (password) net.connectWithPsk(password); else net.connect();
    }
    function disconnect(net) { error = ""; net.disconnect(); }
    function forget(net) { error = ""; net.forget(); }
    function done(message) { trying = null; giveUp.stop(); error = message; }

    Connections {
        target: root.trying
        ignoreUnknownSignals: true
        function onConnectedChanged() { if (root.trying.connected) root.done(""); }
        function onConnectionFailed(reason) {
            const name = root.trying.name;
            const password = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout;
            root.done(password ? "Wrong password for " + name + "." : "Could not connect to " + name + ".");
            if (password) root.passwordNeeded(name);
        }
    }
    Timer { id: giveUp; interval: 45000; onTriggered: root.done(root.busySsid + " did not answer.") }
}
