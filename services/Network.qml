pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The connections shown in the bar. Wi-Fi comes from NetworkManager directly; the details,
// cable and VPNs from netinfo.sh, which runs when something changed or is looked at.
Singleton {
    id: root
    property var info: ({})
    property var vpns: []            // connected VPNs: [{ ip, type, name }]

    readonly property bool wifiConnected: Wifi.active !== null
    readonly property bool ethConnected: !!info.eth_dev
    readonly property int wifiSignal: Wifi.percent(Wifi.active)

    function band(mhz) {
        const f = parseInt(mhz);
        if (!f) return "unknown";
        return f < 3000 ? "2.4 GHz" : f < 5925 ? "5 GHz" : "6 GHz";
    }
    function speed(mbps) {
        const s = parseInt(mbps);
        if (!(s > 0)) return "unknown";
        return s >= 1000 ? (s / 1000) + " Gbps" : s + " Mbps";
    }

    readonly property string wifiText: {
        if (!Wifi.enabled) return "Wi-Fi is off";
        if (!wifiConnected) return "Wi-Fi not connected";
        return "SSID: " + Wifi.active.name
            + "\nBand: " + band(info.wifi_freq) + (info.wifi_freq ? " (" + info.wifi_freq + " MHz)" : "")
            + "\nSignal: " + wifiSignal + "%"
            + "\nLink rate: " + (info.wifi_rate || "unknown")
            + "\nIP: " + (info.wifi_ip || "none")
            + "\nGateway: " + (info.wifi_gw || "none")
            + "\nInterface: " + (info.wifi_dev || "unknown");
    }
    readonly property string ethText: {
        if (!ethConnected) return "";
        return "Wired connection"
            + "\nSpeed: " + speed(info.eth_speed) + (info.eth_duplex ? " (" + info.eth_duplex + " duplex)" : "")
            + "\nIP: " + (info.eth_ip || "none")
            + "\nGateway: " + (info.eth_gw || "none")
            + "\nInterface: " + info.eth_dev;
    }

    readonly property string vpnText: vpns.map(v => "VPN: " + v.name
        + (v.type === "wireguard" ? "\nType: WireGuard" : "")
        + "\nIP: " + (v.ip || "none")).join("\n\n")

    property bool again: false
    function refresh() { if (proc.running) again = true; else proc.running = true; }

    Process {
        id: proc
        running: true
        command: ["sh", Quickshell.shellPath("scripts/netinfo.sh")]
        onRunningChanged: if (!running && root.again) { root.again = false; settle.restart(); }
        stdout: StdioCollector {
            onStreamFinished: {
                const result = {}, vpns = [];
                for (const line of this.text.split("\n")) {
                    const i = line.indexOf("=");
                    if (line.startsWith("vpn=")) {
                        const f = line.slice(4).split("|");
                        vpns.push({ ip: f[0], type: f[1], name: f.slice(2).join("|") });
                    } else if (i > 0) result[line.slice(0, i)] = line.slice(i + 1);
                }
                root.info = result;
                root.vpns = vpns;
            }
        }
    }

    // Says something for every connection that comes, goes or changes.
    Process {
        id: monitor
        running: true
        command: ["env", "LC_ALL=C", "nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
        onRunningChanged: if (!running) restartMonitor.restart()
    }
    Timer { id: restartMonitor; interval: 10000; onTriggered: { monitor.running = true; root.refresh(); } }
    Timer { id: settle; interval: 400; onTriggered: root.refresh() }
}
