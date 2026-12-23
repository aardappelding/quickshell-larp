pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.config

// What the bar shows. Everything that changes all the time is read from /proc and /sys
// by the shell itself: starting programs for it every few seconds costs far more.
Singleton {
    id: root

    // By the second, so it is right at once after a suspend.
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property string timeStr: Qt.locale().toString(clock.date,
        (Settings.showDate ? "MMM dd  " : "") + (Settings.use24h ? "HH:mm" : "hh:mm AP"))
    property string cpuStr: "0"
    property string tempStr: "0"
    property string memStr: "0"
    property int batVal: 0
    property string batState: ""
    property int volVal: 0
    property bool isMuted: false
    property int briVal: 50

    function toggleBluetooth() { const a = Bluetooth.defaultAdapter; if (a) a.enabled = !a.enabled; }
    Latest { id: volumeSetter }
    Latest { id: brightnessSetter }
    function setVolume(v) { volumeSetter.send(["pactl", "set-sink-volume", "@DEFAULT_SINK@", Math.round(v) + "%"]) }
    function setBrightness(v) { brightnessSetter.send(["brightnessctl", "set", Math.max(1, Math.round(v)) + "%"]) }

    // --- Dynamic Icon Logic ---
    function getVolIcon(vol, isMuted) {
        if (isMuted) return "";
        if (vol === 0) return "󰕿";
        if (vol < 33) return "󰖀";
        if (vol < 66) return "󰕾";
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

    // --- Processor, temperature, memory, battery, brightness ---
    // A file that is read again and again.
    component Meter: FileView {
        printErrors: false
        signal read(string value)
        onLoaded: read(text().trim())
    }
    // Where this computer keeps them; asked once.
    property var paths: ({})
    Process {
        running: true
        command: ["sh", "-c", "cd /sys/class; z=$(grep -l x86_pkg_temp thermal/thermal_zone*/type 2>/dev/null | head -n1); "
            + "[ -n \"$z\" ] && echo \"temp=${z%type}temp\"; for d in power_supply/BAT*; do [ -e \"$d/capacity\" ] && echo \"bat=$d\" && break; done; "
            + "for d in backlight/*; do [ -e \"$d/brightness\" ] && echo \"light=$d\" && break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = {};
                for (const l of this.text.split("\n")) { const i = l.indexOf("="); if (i > 0) p[l.slice(0, i)] = "/sys/class/" + l.slice(i + 1); }
                root.paths = p;
            }
        }
    }

    property var lastCpu: null
    Meter {
        id: cpu
        path: "/proc/stat"
        onRead: value => {
            // cpu user nice system idle iowait ...: busy is what wasn't idle since last time.
            const t = value.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const now = { idle: t[3], total: t.reduce((a, b) => a + b, 0) }, old = root.lastCpu;
            if (old && now.total > old.total)
                root.cpuStr = String(Math.round(100 * (1 - (now.idle - old.idle) / (now.total - old.total))));
            root.lastCpu = now;
        }
    }
    Meter {
        id: mem
        path: "/proc/meminfo"
        onRead: value => {
            const kb = key => Number((value.match(new RegExp("^" + key + ":\\s+(\\d+)", "m")) || [0, 0])[1]);
            const total = kb("MemTotal");
            if (total > 0) root.memStr = String(Math.round(100 * (total - kb("MemAvailable")) / total));
        }
    }
    Meter { id: temp; path: root.paths.temp || ""; onRead: value => root.tempStr = String(Math.round(Number(value) / 1000)) }
    Meter { id: bat; path: root.paths.bat ? root.paths.bat + "/capacity" : ""; onRead: value => root.batVal = parseInt(value) || 0 }
    Meter { id: batStatus; path: root.paths.bat ? root.paths.bat + "/status" : ""; onRead: value => root.batState = value }
    property int maxLight: 0
    Meter { path: root.paths.light ? root.paths.light + "/max_brightness" : ""; onRead: value => { root.maxLight = parseInt(value) || 0; light.reload(); } }
    Meter {
        id: light
        path: root.paths.light ? root.paths.light + "/brightness" : ""
        onRead: value => { if (root.maxLight > 0) root.briVal = Math.round(100 * parseInt(value) / root.maxLight); }
    }

    Timer {
        interval: 3000; running: true; repeat: true
        onTriggered: {
            if (Settings.showCpu) cpu.reload();
            if (Settings.showMemory) mem.reload();
            if (Settings.showTemp && temp.path != "") temp.reload();
        }
    }
    Timer { interval: 10000; running: !!root.paths.bat; repeat: true; onTriggered: { bat.reload(); batStatus.reload(); } }
    // Only shown in quick settings and Settings > Screen.
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: !!root.paths.light && (Popups.current === "quicksettings" || Popups.current === "settings")
        onTriggered: light.reload()
    }

    // --- Volume: read again when the sound server says something changed ---
    Process {
        id: volProc
        command: ["env", "LC_ALL=C", "sh", "-c", "pactl get-sink-volume @DEFAULT_SINK@; pactl get-sink-mute @DEFAULT_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const vol = this.text.match(/(\d+)%/);
                if (vol) root.volVal = parseInt(vol[1]);
                if (/^Mute:/m.test(this.text)) root.isMuted = /^Mute: yes/m.test(this.text);
            }
        }
    }
    Process {
        id: audioEvents
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        running: true
        stdout: SplitParser { onRead: line => { if (line.includes("sink") || line.includes("server")) audioDebounce.restart() } }
        onStarted: audioDebounce.restart()
        onRunningChanged: if (!running) restartEvents.restart()
    }
    Timer { id: restartEvents; interval: 3000; onTriggered: audioEvents.running = true }
    Timer { id: audioDebounce; interval: 80; onTriggered: if (volProc.running) restart(); else volProc.running = true }
}
