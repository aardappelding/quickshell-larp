pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property string timeStr: "..."
    property string cpuStr: "0"
    property string tempStr: "0"
    property string memStr: "0"
    property int batVal: 0
    property string batState: ""
    property int volVal: 0
    property bool isMuted: false
    property bool isWifiOn: false
    property bool isBtOn: false
    property int briVal: 50

    function parseOut(out) {
        if (out === null || out === undefined) return "";
        return out.toString().trim();
    }
    function run(procs) { for (const p of procs) if (!p.running) p.running = true; }

    function toggleWifi() { wifiToggle.running = true }
    function toggleBluetooth() { btToggle.running = true }
    function setVolume(v) { Quickshell.execDetached(["pactl", "set-sink-volume", "@DEFAULT_SINK@", Math.round(v) + "%"]) }
    function setBrightness(v) { Quickshell.execDetached(["brightnessctl", "set", Math.max(1, Math.round(v)) + "%"]) }

    // --- Dynamic Icon Logic ---
    function getVolIcon(vol, isMuted) {
        if (isMuted) return "";
        if (vol === 0) return "󰝟";
        if (vol < 33) return "󰕿";
        if (vol < 66) return "󰖀";
        return "󰕾";
    }
    function getWifiIcon(signal) {
        if (signal === 0) return "󰤯";
        if (signal < 25) return "󰤟";
        if (signal < 50) return "󰤢";
        if (signal < 75) return "󰤥";
        return "󰤨";
    }
    function getBatIcon(bat, state) {
        let c = (state === "Charging");
        if (bat >= 95) return c ? "󰂅" : "󰁹";
        if (bat >= 90) return c ? "󰂋" : "󰂂";
        if (bat >= 80) return c ? "󰂊" : "󰂁";
        if (bat >= 70) return c ? "󰢞" : "󰂀";
        if (bat >= 60) return c ? "󰂉" : "󰁿";
        if (bat >= 50) return c ? "󰢝" : "󰁾";
        if (bat >= 40) return c ? "󰂈" : "󰁽";
        if (bat >= 30) return c ? "󰂇" : "󰁼";
        if (bat >= 20) return c ? "󰂆" : "󰁻";
        if (bat >= 10) return c ? "󰢜" : "󰁺";
        return c ? "󰢜" : "󰂎";
    }

    // --- Actions ---
    Process { id: wifiToggle; command: ["sh", "-c", "LC_ALL=C nmcli radio wifi | grep -q 'enabled' && nmcli radio wifi off || nmcli radio wifi on"]; onExited: root.run([wifiRadioProc]) }
    Process { id: btToggle; command: ["sh", "-c", "bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off || bluetoothctl power on"]; onExited: root.run([btProc]) }

    // --- Data polling ---
    Process {
        id: timeProc
        command: ["date", "+" + (Settings.showDate ? "%b %d  " : "") + (Settings.use24h ? "%H:%M" : "%I:%M %p")]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.timeStr = t; } }
        onCommandChanged: Qt.callLater(() => root.run([timeProc]))
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([timeProc]) }

    Process {
        id: cpuProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; vmstat 1 2 | tail -1 | awk '{print 100 - $15}'"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.cpuStr = t; } }
    }
    Process {
        id: tempProc; command: ["sh", "-c", "awk '{printf \"%.0f\\n\", $1/1000}' $(grep -l \"x86_pkg_temp\" /sys/class/thermal/thermal_zone*/type | sed 's/type/temp/') /dev/null"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.tempStr = t; } }
    }
    Process {
        id: memProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; free | awk '/^Mem/ {printf(\"%.0f\", $3/$2 * 100)}'"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.memStr = t; } }
    }
    Process {
        id: batProc; command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity | head -n1"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) { let v = parseInt(t); if (!isNaN(v)) root.batVal = v; } } }
    }
    Process {
        id: batStateProc; command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/status | head -n1"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.batState = t; } }
    }
    Process {
        id: volProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; pactl get-sink-volume @DEFAULT_SINK@ | grep -Eo '[0-9]+%' | head -n1 | tr -d '%'"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) { let v = parseInt(t); if (!isNaN(v)) root.volVal = v; } } }
    }
    Process {
        id: muteProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; pactl get-sink-mute @DEFAULT_SINK@ | grep -q 'yes' && echo yes || echo no"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.isMuted = (t === "yes"); } }
    }
    Process {
        id: wifiRadioProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; nmcli radio wifi | tr -d '\n'"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.isWifiOn = (t === "enabled"); } }
    }
    Process {
        id: btProc; command: ["sh", "-c", "LC_ALL=C; export LC_ALL; bluetoothctl show | grep -q 'Powered: yes' && echo yes || echo no"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) root.isBtOn = (t === "yes"); } }
    }
    Process {
        id: briProc; command: ["sh", "-c", "brightnessctl -m | awk -F, '{print $4}' | tr -d '%'"]
        stdout: StdioCollector { onStreamFinished: { let t = root.parseOut(this.text); if (t) { let v = parseInt(t); if (!isNaN(v)) root.briVal = v; } } }
    }

    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([cpuProc, tempProc, memProc]) }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([batProc, batStateProc]) }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([wifiRadioProc, btProc]) }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([briProc]) }

    // Volume updates on audio events instead of polling several times a second.
    Process {
        id: audioEvents
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        running: true
        stdout: SplitParser { onRead: line => { if (line.includes("sink") || line.includes("server")) audioDebounce.restart() } }
    }
    Timer { id: audioDebounce; interval: 80; onTriggered: root.run([volProc, muteProc]) }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.run([volProc, muteProc, audioEvents]) }
}
