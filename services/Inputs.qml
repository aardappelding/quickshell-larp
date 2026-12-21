pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Mouse, touchpad, keyboard and cursor, edited in Settings > Mouse & touchpad
// and Settings > Keyboard.
//
// Only what is changed here is stored (Settings.inputs) and applied: it goes to
// sway right away through swaymsg and is written to
// ~/.config/sway/quickshell-input.conf, which the sway config includes at its
// end, so it wins over earlier input lines. Anything not changed here shows
// sway's current value.
Singleton {
    id: root

    readonly property string includeFile: Quickshell.env("HOME") + "/.config/sway/quickshell-input.conf"

    // From `swaymsg -t get_inputs`
    property var devices: []
    readonly property bool hasTouchpad: devices.some(d => d.type === "touchpad")
    readonly property bool hasPointer: devices.some(d => d.type === "pointer")
    readonly property var pointerNames: devices.filter(d => d.type === "pointer").map(d => d.name)
    readonly property var keyboard: devices.find(d => d.type === "keyboard" && d.identifier.indexOf("keyboard") >= 0)
        || devices.find(d => d.type === "keyboard") || null

    // xkb lists from /usr/share/X11/xkb/rules/base.lst
    property var layouts: []        // [{ key, label }]
    property var variants: ({})     // layout -> [{ key, label }]
    property var cursorThemes: []   // names

    // Stored value, or what sway uses now.
    function value(type, key) {
        const s = Settings.inputs[type];
        if (s && key in s) return s[key];
        return live(type, key);
    }
    function live(type, key) {
        if (type === "keyboard") {
            const k = root.keyboard;
            if (key === "repeat_delay") return k ? k.repeat_delay : 600;
            if (key === "repeat_rate") return k ? k.repeat_rate : 25;
            if (key === "xkb_layout") {
                // Sway only tells the names, e.g. "English (US)": look the codes up.
                if (!k || !k.xkb_layout_names) return "us";
                return k.xkb_layout_names.map(n => {
                    const l = layouts.find(x => x.label === n);
                    return l ? l.key : "us";
                }).join(",");
            }
            if (key === "xkb_numlock") return "disabled";
            return "";
        }
        if (type === "cursor") return cursorLive[key];
        const d = devices.find(x => x.type === type);
        if (!d || !d.libinput) return undefined;
        return d.libinput[key];
    }

    function set(type, key, val) {
        const all = Object.assign({}, Settings.inputs);
        all[type] = Object.assign({}, all[type] || {});
        all[type][key] = val;
        Settings.inputs = all;
        apply(type, key, val);
        writeInclude();
        refreshTimer.restart();
    }
    // Forget changes for these types; sway reloads its own config to undo them.
    function reset(types) {
        const all = Object.assign({}, Settings.inputs);
        for (const t of types) delete all[t];
        Settings.inputs = all;
        writeInclude();
        Quickshell.execDetached(["swaymsg", "reload"]);
        refreshTimer.restart();
    }
    function isChanged(type) { return !!Settings.inputs[type] && Object.keys(Settings.inputs[type]).length > 0; }

    function command(type, key, val) {
        if (type === "cursor")
            return "seat seat0 xcursor_theme " + value("cursor", "theme") + " " + value("cursor", "size");
        // The variant list must have as many entries as the layout list.
        if (key === "xkb_variant" && val === "") val = "\"\"";
        if (key === "xkb_options" && val === "") val = "\"\"";
        return "input type:" + type + " " + key + " " + val;
    }
    function apply(type, key, val) {
        if (type === "keyboard" && (key === "xkb_layout" || key === "xkb_variant")) {
            // Layout and variant go together, or sway rejects a mismatched pair.
            Quickshell.execDetached(["swaymsg", command("keyboard", "xkb_layout", value("keyboard", "xkb_layout"))
                + "; " + command("keyboard", "xkb_variant", value("keyboard", "xkb_variant"))]);
            return;
        }
        Quickshell.execDetached(["swaymsg", command(type, key, val)]);
    }
    // At start: sway may have loaded its config without our file (e.g. not included yet).
    function applyAll() {
        const cmds = [];
        for (const type in Settings.inputs) {
            if (type === "cursor") { cmds.push(command("cursor")); continue; }
            for (const key in Settings.inputs[type]) cmds.push(command(type, key, Settings.inputs[type][key]));
        }
        if (cmds.length) Quickshell.execDetached(["swaymsg", cmds.join("; ")]);
        writeInclude();
    }

    function writeInclude() {
        let out = "# Written by Quickshell (Settings > Mouse & touchpad, Keyboard). Changes here are overwritten.\n"
                + "# The sway config includes this file at its end.\n";
        for (const type of ["touchpad", "pointer", "keyboard"]) {
            const s = Settings.inputs[type];
            if (!s || Object.keys(s).length === 0) continue;
            out += "\ninput type:" + type + " {\n";
            for (const key in s) {
                let v = s[key];
                if (v === "" && (key === "xkb_variant" || key === "xkb_options")) v = "\"\"";
                out += "    " + key + " " + v + "\n";
            }
            out += "}\n";
        }
        if (Settings.inputs.cursor)
            out += "\nseat seat0 xcursor_theme " + value("cursor", "theme") + " " + value("cursor", "size") + "\n";
        includeView.setText(out);
    }

    // ---- Keyboard layouts ----
    function layoutLabel(code) {
        const l = layouts.find(x => x.key === code);
        return l ? l.label : code;
    }
    function layoutList() {
        const l = String(value("keyboard", "xkb_layout") || "us").split(",");
        const v = String(value("keyboard", "xkb_variant") || "").split(",");
        return l.map((code, i) => ({ layout: code, variant: v[i] || "" }));
    }
    function setLayouts(list) {
        if (list.length === 0) return;
        const all = Object.assign({}, Settings.inputs);
        all.keyboard = Object.assign({}, all.keyboard || {});
        all.keyboard.xkb_layout = list.map(x => x.layout).join(",");
        all.keyboard.xkb_variant = list.map(x => x.variant).join(",");
        if (all.keyboard.xkb_variant.replace(/,/g, "") === "") all.keyboard.xkb_variant = "";
        Settings.inputs = all;
        apply("keyboard", "xkb_layout");
        writeInclude();
        refreshTimer.restart();
    }
    // xkb options are one comma list; each group (caps, compose, grp) holds one.
    function option(group) {
        const opts = String(value("keyboard", "xkb_options") || "").split(",").filter(x => x);
        return opts.find(o => o.startsWith(group + ":")) || "";
    }
    function setOption(group, opt) {
        const opts = String(value("keyboard", "xkb_options") || "").split(",")
            .filter(x => x && !x.startsWith(group + ":"));
        if (opt) opts.push(opt);
        set("keyboard", "xkb_options", opts.join(","));
    }

    function parseRules(text) {
        const ls = [], vs = {};
        let section = "";
        for (const line of text.split("\n")) {
            if (line.startsWith("!")) { section = line.slice(1).trim(); continue; }
            const m = line.match(/^\s+(\S+)\s+(.+)$/);
            if (!m) continue;
            if (section === "layout") ls.push({ key: m[1], label: m[2].trim() });
            else if (section === "variant") {
                const v = m[2].match(/^(\S+):\s*(.+)$/);
                if (v) (vs[v[1]] = vs[v[1]] || []).push({ key: m[1], label: v[2].trim() });
            }
        }
        root.layouts = ls.sort((a, b) => a.label.localeCompare(b.label));
        root.variants = vs;
    }

    // ---- Reading ----
    property var cursorLive: ({ theme: "default", size: 24 })
    function refresh() { inputsProc.running = true; cursorProc.running = true; }
    Timer { id: refreshTimer; interval: 300; onTriggered: root.refresh() }

    Process {
        id: inputsProc
        command: ["swaymsg", "-r", "-t", "get_inputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const seen = {};
                    root.devices = JSON.parse(this.text).filter(d => {
                        if (seen[d.identifier]) return false;
                        seen[d.identifier] = true;
                        return true;
                    });
                } catch (e) {}
            }
        }
    }
    // Cursor themes and the theme/size sway was started with (from the sway config).
    Process {
        id: cursorProc
        command: ["sh", "-c",
            "for d in /usr/share/icons \"$HOME/.local/share/icons\" \"$HOME/.icons\"; do "
            + "for t in \"$d\"/*/cursors; do [ -d \"$t\" ] && basename \"$(dirname \"$t\")\"; done; done | sort -u; "
            + "echo '--'; grep -hE '^\\s*seat\\s+\\S+\\s+xcursor_theme' \"$HOME/.config/sway/config\" | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.split("--\n");
                root.cursorThemes = parts[0].split("\n").filter(x => x);
                const m = (parts[1] || "").match(/xcursor_theme\s+(\S+)(?:\s+(\d+))?/);
                if (m) root.cursorLive = { theme: m[1], size: m[2] ? parseInt(m[2]) : 24 };
            }
        }
    }
    FileView {
        path: "/usr/share/X11/xkb/rules/base.lst"
        printErrors: false
        onLoaded: root.parseRules(text())
    }
    FileView {
        id: includeView
        path: root.includeFile
        printErrors: false
    }

    Component.onCompleted: { refresh(); applyAll(); }
}
