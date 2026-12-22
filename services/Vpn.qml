pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VPN profiles in NetworkManager: WireGuard (import or make), IKEv2 (needs
// NetworkManager-strongswan) and L2TP/IPsec (needs NetworkManager-l2tp).
Singleton {
    id: root

    // [{ uuid, name, wireguard, kind, auto, active, busy, received, address, endpoint, allTraffic }]
    property var profiles: []
    property string busyUuid: ""     // profile being connected or changed
    property string error: ""
    property string note: ""
    property string lastAdded: ""    // uuid of the profile just imported or made
    property var publicKeys: ({})    // uuid -> public key
    readonly property bool adding: adder.running
    property var plugins: ({})       // { strongswan, l2tp }: is the plugin installed
    signal added()

    readonly property string script: Quickshell.shellPath("scripts/vpn.py")

    function refresh() { if (!lister.running) lister.running = true }

    function connect(p) { run(p.uuid, ["nmcli", "--wait", "25", "connection", "up", p.uuid]) }
    function disconnect(p) { run(p.uuid, ["nmcli", "connection", "down", p.uuid]) }
    function setAuto(p, on) { run(p.uuid, ["nmcli", "connection", "modify", p.uuid, "connection.autoconnect", on ? "yes" : "no"]) }
    function remove(p) { run(p.uuid, ["nmcli", "connection", "delete", p.uuid]) }
    function run(uuid, cmd) {
        if (action.running) return;
        error = ""; note = "";
        busyUuid = uuid;
        action.command = cmd;
        action.running = true;
    }

    // Opens a file chooser and imports the picked .conf file.
    function choose() {
        FilePicker.pick("Choose a WireGuard profile", ["WireGuard profiles | *.conf", "All files | *"], p => importFile(p));
    }
    function importFile(path) { add(["python3", script, "import", path], "") }

    // f: { name, privateKey, address, dns, publicKey, presharedKey, endpoint, allowedIps, keepalive }
    // Returns what is wrong with the form, or "" when the profile is being made.
    function create(f) {
        const key = /^[A-Za-z0-9+\/]{42}[AEIMQUYcgkosw048]=$/;
        if (!f.name) return "Give the profile a name.";
        if (!f.address) return "Fill in the address the server gave this computer, for example 10.0.0.2/32.";
        if (f.privateKey && !key.test(f.privateKey)) return "The private key is not a WireGuard key (44 characters ending in =).";
        if (!key.test(f.publicKey)) return "The server's public key is not a WireGuard key (44 characters ending in =).";
        if (f.presharedKey && !key.test(f.presharedKey)) return "The preshared key is not a WireGuard key (44 characters ending in =).";
        if (!/^\S+:\d+$/.test(f.endpoint)) return "Fill in the server with its port, for example vpn.example.com:51820.";
        if (f.keepalive && !/^\d+$/.test(f.keepalive)) return "Keepalive is a number of seconds.";
        const lines = ["[Interface]", "PrivateKey = " + f.privateKey, "Address = " + f.address];
        if (f.dns) lines.push("DNS = " + f.dns);
        lines.push("[Peer]", "PublicKey = " + f.publicKey);
        if (f.presharedKey) lines.push("PresharedKey = " + f.presharedKey);
        lines.push("Endpoint = " + f.endpoint, "AllowedIPs = " + (f.allowedIps || "0.0.0.0/0, ::/0"));
        if (f.keepalive) lines.push("PersistentKeepalive = " + f.keepalive);
        add(["python3", script, "create", f.name], lines.join("\n") + "\n");
        return "";
    }
    // f: { name, server, method (eap, psk, cert), user, password, ca, serverId, localId, userCert, userKey }
    function createIkev2(f) {
        if (!f.name) return "Give the profile a name.";
        if (!f.server || /\s/.test(f.server)) return "Fill in the server, for example vpn.example.com.";
        if (f.method === "eap" && (!f.user || !f.password)) return "Fill in your username and password.";
        // strongSwan refuses shorter ones.
        if (f.method === "psk" && f.password.length < 20) return "strongSwan only accepts a shared key of 20 characters or more.";
        if (f.method === "cert" && (!f.userCert || !f.userKey)) return "Choose your certificate and its private key.";
        const data = { address: f.server, method: f.method, virtual: "yes", encap: "no", ipcomp: "no" };
        if (f.method === "eap") data.user = f.user;
        if (f.method === "cert") { data["cert-source"] = "file"; data.usercert = f.userCert; data.userkey = f.userKey; }
        if (f.ca) data.certificate = f.ca;
        if (f.serverId) data["remote-identity"] = f.serverId;
        if (f.localId) data["local-identity"] = f.localId;
        return addVpn("strongswan", f.name, data, f.password ? { password: f.password } : {});
    }
    // f: { name, server, user, password, psk, domain }
    function createL2tp(f) {
        if (!f.name) return "Give the profile a name.";
        if (!f.server || /\s/.test(f.server)) return "Fill in the server, for example vpn.example.com.";
        if (!f.user || !f.password) return "Fill in your username and password.";
        if (!f.psk) return "Fill in the shared key (also called pre-shared key or IPsec secret).";
        const data = { gateway: f.server, user: f.user, "user-auth-type": "password",
                       "ipsec-enabled": "yes", "machine-auth-type": "psk" };
        if (f.domain) data.domain = f.domain;
        return addVpn("l2tp", f.name, data, { password: f.password, "ipsec-psk": f.psk });
    }
    function addVpn(type, name, data, secrets) {
        add(["python3", script, "create-vpn"], JSON.stringify({ type: type, name: name, data: data, secrets: secrets }));
        return "";
    }
    function add(cmd, input) {
        if (adder.running) return;
        error = ""; note = "";
        adder.input = input;
        adder.command = cmd;
        adder.stdinEnabled = true;
        adder.running = true;
    }

    function loadPublicKey(uuid) {
        if (publicKeys[uuid] || keyProc.running) return;
        keyProc.uuid = uuid;
        keyProc.command = ["python3", script, "pubkey", uuid];
        keyProc.running = true;
    }

    Process {
        id: lister
        command: ["python3", root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Only replace the list when something changed, so the rows aren't rebuilt for nothing.
                try {
                    const l = JSON.parse(this.text);
                    if (JSON.stringify(l.profiles) !== JSON.stringify(root.profiles)) root.profiles = l.profiles;
                    root.plugins = l.plugins;
                } catch (e) {}
            }
        }
    }
    Process {
        id: action
        stderr: StdioCollector { id: actionErr }
        onExited: code => {
            if (code !== 0) {
                const msg = actionErr.text.trim().split("\n")[0].replace(/^Error: /, "");
                root.error = /VPN service .* was not installed/.test(msg)
                    ? "NetworkManager hasn't noticed the VPN plugin yet. Restart the computer, or run: sudo sv restart NetworkManager"
                    : msg || "nmcli failed";
            }
            root.busyUuid = "";
            root.refresh();
            Network.refresh(); // the pill in the bar
        }
    }
    Process {
        id: adder
        property string input: ""
        // The config goes in through stdin: arguments can be read by other users.
        onStarted: { if (input !== "") write(input); input = ""; stdinEnabled = false; }
        stdout: StdioCollector { id: adderOut }
        stderr: StdioCollector { id: adderErr }
        onExited: code => Qt.callLater(() => {
            if (code !== 0) { root.error = adderErr.text.trim() || "Could not add the profile."; return; }
            const r = JSON.parse(adderOut.text);
            root.note = r.note;
            root.lastAdded = r.uuid;
            root.added();
            root.refresh();
        })
    }
    Process {
        id: keyProc
        property string uuid: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const k = this.text.trim();
                if (k !== "") root.publicKeys = Object.assign({}, root.publicKeys, { [keyProc.uuid]: k });
            }
        }
    }
}
