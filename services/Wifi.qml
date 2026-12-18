pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi networks through nmcli.
Singleton {
    id: root

    // [{ ssid, signal, secure, active, saved }], strongest first, active on top
    property var networks: []
    property bool scanning: false
    property string busySsid: ""     // network being connected to
    property string error: ""

    function scan(rescan) {
        if (lister.running) return;
        scanning = rescan === true;
        lister.command = ["sh", "-c",
            "LC_ALL=C nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan " + (rescan ? "yes" : "no")
            + "; echo '---'; LC_ALL=C nmcli -t -f NAME,TYPE connection show"];
        lister.running = true;
    }

    // Connect; `password` only needed for new secured networks.
    function connect(net, password) {
        error = "";
        busySsid = net.ssid;
        if (net.saved && !password)
            action.command = ["nmcli", "connection", "up", "id", net.ssid];
        else if (password)
            action.command = ["nmcli", "device", "wifi", "connect", net.ssid, "password", password];
        else
            action.command = ["nmcli", "device", "wifi", "connect", net.ssid];
        action.running = true;
    }
    function disconnect(net) { run(["nmcli", "connection", "down", "id", net.ssid]) }
    function forget(net) { run(["nmcli", "connection", "delete", "id", net.ssid]) }
    function run(cmd) { error = ""; action.command = cmd; action.running = true; }

    // nmcli -t escapes ':' and '\' with a backslash.
    function splitTerse(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const c = line[i];
            if (c === "\\" && i + 1 < line.length) { cur += line[++i]; continue; }
            if (c === ":") { out.push(cur); cur = ""; continue; }
            cur += c;
        }
        out.push(cur);
        return out;
    }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.split("---\n");
                const saved = new Set();
                for (const l of (parts[1] || "").split("\n")) {
                    const f = root.splitTerse(l);
                    if (f.length >= 2 && f[1] === "802-11-wireless") saved.add(f[0]);
                }
                const byName = {};
                for (const l of parts[0].split("\n")) {
                    if (!l) continue;
                    const f = root.splitTerse(l);
                    if (f.length < 4 || f[3] === "") continue;
                    const net = { ssid: f[3], signal: parseInt(f[1]) || 0, secure: f[2] !== "" && f[2] !== "--",
                                  active: f[0] === "*", saved: saved.has(f[3]) };
                    const prev = byName[net.ssid];
                    if (!prev || net.active || (!prev.active && net.signal > prev.signal)) byName[net.ssid] = net;
                }
                root.networks = Object.values(byName).sort((a, b) =>
                    (b.active - a.active) || (b.saved - a.saved) || (b.signal - a.signal));
            }
        }
        onExited: root.scanning = false
    }

    Process {
        id: action
        stderr: StdioCollector { id: actionErr }
        onExited: (code) => {
            if (code !== 0) {
                const msg = actionErr.text.trim().replace(/^Error: /, "");
                root.error = msg || "nmcli failed";
            }
            root.busySsid = "";
            root.scan(false);
            Network.refresh();
        }
    }
}
