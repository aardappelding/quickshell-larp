pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// TLP power mode: "ac", "bat" or "auto" (follows the charger).
// Switching runs `sudo -n tlp ...`, allowed without a password by
// system/tlp-quickshell.sudoers (see the install line in that file).
Singleton {
    id: root

    property string mode: "auto"
    property bool onAC: true
    property string error: ""
    property bool busy: false

    function refresh() { if (!reader.running) reader.running = true }
    function setMode(m) {
        if (busy || m === mode) return;
        error = "";
        busy = true;
        setter.command = ["sudo", "-n", "/usr/sbin/tlp", m === "auto" ? "start" : m];
        setter.running = true;
    }

    // manual_mode holds the forced profile (0 performance, 1 balanced,
    // 2 power-saver) and is missing in auto mode. Which profile counts as
    // "AC" comes from TLP_PROFILE_AC in TLP's config.
    Process {
        id: reader
        command: ["sh", "-c", "echo \"man=$(cat /run/tlp/manual_mode 2>/dev/null | cut -c1)\"; "
            + "grep -h '^TLP_PROFILE_AC=' /run/tlp/run.conf 2>/dev/null | tr -d '\"'; "
            + "echo \"ac=$(cat /sys/class/power_supply/A*/online 2>/dev/null | head -n1)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const l of this.text.split("\n")) { const i = l.indexOf("="); if (i > 0) kv[l.slice(0, i)] = l.slice(i + 1).trim(); }
                root.onAC = kv.ac !== "0";
                if (kv.man === "" || kv.man === undefined) { root.mode = "auto"; return; }
                const codes = { PRF: "0", BAL: "1", SAV: "2" };
                const acCode = codes[kv.TLP_PROFILE_AC || "PRF"] || "0";
                root.mode = kv.man === acCode ? "ac" : "bat";
            }
        }
    }

    Process {
        id: setter
        stderr: StdioCollector { id: setErr }
        onExited: (code) => {
            root.busy = false;
            if (code !== 0) {
                root.error = /password/.test(setErr.text)
                    ? "Needs the TLP sudo rule, see system/tlp-quickshell.sudoers"
                    : (setErr.text.trim().split("\n").pop() || "tlp failed");
            }
            root.refresh();
        }
    }

    // Only shown in quick settings.
    Timer { interval: 5000; running: Popups.current === "quicksettings"; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
