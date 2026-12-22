pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root
    property var info: ({})
    property var vpns: []            // connected VPNs: [{ ip, type, name }]

    readonly property bool wifiConnected: !!info.wifi_dev
    readonly property bool ethConnected: !!info.eth_dev
    readonly property int wifiSignal: parseInt(info.wifi_signal) || 0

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
        if (!SystemState.isWifiOn) return "Wi-Fi is off";
        if (!wifiConnected) return "Wi-Fi not connected";
        return "SSID: " + (info.wifi_ssid || "(hidden)")
            + "\nBand: " + band(info.wifi_freq) + " (" + info.wifi_freq + " MHz)"
            + "\nSignal: " + wifiSignal + "%"
            + "\nLink rate: " + (info.wifi_rate || "unknown")
            + "\nIP: " + (info.wifi_ip || "none")
            + "\nGateway: " + (info.wifi_gw || "none")
            + "\nInterface: " + info.wifi_dev;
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

    function refresh() { if (!proc.running) proc.running = true }

    Process {
        id: proc
        command: ["sh", Quickshell.shellPath("scripts/netinfo.sh")]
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
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
