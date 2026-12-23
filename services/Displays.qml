pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monitors, edited in Settings > Screen.
//
// The live state comes from `swaymsg -t get_outputs`. Changes are applied with
// swaymsg right away and saved to ~/.config/sway/outputs and
// ~/.config/sway/workspaces (the files nwg-displays also writes, which the sway
// config includes). Monitors that are not plugged in keep their saved block.
//
// Workspaces follow the monitors from left to right: the leftmost monitor gets
// workspace 1, the next one 2, and so on. This is redone whenever the layout
// changes or a monitor is plugged in or out.
Singleton {
    id: root

    readonly property string outputsFile: Quickshell.env("HOME") + "/.config/sway/outputs"
    readonly property string workspacesFile: Quickshell.env("HOME") + "/.config/sway/workspaces"

    // Connected monitors:
    // { id, name, label, enabled, x, y, w, h (logical), scale, transform, adaptiveSync,
    //   mode: { width, height, refresh }, modes: [{ width, height, refresh }] }
    property var outputs: []
    readonly property var enabledOutputs: outputs.filter(o => o.enabled)
    // Saved blocks from the outputs file: id -> { key: value }
    property var saved: ({})
    property var savedOrder: []
    property bool loaded: false

    // Mode, scale, rotation and on/off changes wait for "Keep" and are undone after this.
    readonly property int confirmSeconds: 15
    property var revertTo: null
    property int countdown: 0

    // ---- Helpers ----
    // The monitor itself says what it is called, and that goes into sway commands. A name
    // with a quote, $ or line break in it could add commands of its own, so then the
    // connector ("DP-1") is used, which sway accepts too.
    function outputId(o) {
        const id = [o.make, o.model, o.serial].join(" ");
        return /^[\w .,:()+\/-]+$/.test(id) ? id : o.name;
    }
    function modeString(m) { return m.width + "x" + m.height + "@" + (m.refresh / 1000).toFixed(3) + "Hz"; }
    function rotated(t) { return t === "90" || t === "270" || t === "flipped-90" || t === "flipped-270"; }
    function logicalSize(st) {
        const w = Math.round(st.mode.width / st.scale), h = Math.round(st.mode.height / st.scale);
        return rotated(st.transform) ? { w: h, h: w } : { w: w, h: h };
    }
    function byId(id) { return outputs.find(o => o.id === id) || null; }
    // Left to right, then top to bottom: the order workspaces are handed out in.
    function order(list) {
        return list.filter(o => o.enabled).slice().sort((a, b) => a.x - b.x || a.y - b.y).map(o => o.id);
    }
    function workspaceOf(id) {
        const i = order(outputs).indexOf(id);
        return i >= 0 ? i + 1 : 0;
    }

    // ---- Snapping: every monitor touches another one, none overlap ----
    function overlaps(a, b) {
        return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
    }
    // Put r next to one of the placed rects, as close to where it is now as possible.
    function attach(r, placed) {
        if (placed.length === 0) return { x: r.x, y: r.y };
        let best = null, bestD = Infinity;
        const tryAt = (x, y) => {
            const c = { x: x, y: y, w: r.w, h: r.h };
            if (placed.some(p => overlaps(c, p))) return;
            const d = Math.hypot(x - r.x, y - r.y);
            if (d < bestD) { bestD = d; best = { x: x, y: y }; }
        };
        const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
        for (const p of placed) {
            // Snap to the top, middle or bottom of the neighbour when close.
            const snapY = y => {
                for (const t of [p.y, p.y + p.h - r.h, p.y + (p.h - r.h) / 2])
                    if (Math.abs(y - t) < r.h * 0.12) return Math.round(t);
                return Math.round(y);
            };
            const snapX = x => {
                for (const t of [p.x, p.x + p.w - r.w, p.x + (p.w - r.w) / 2])
                    if (Math.abs(x - t) < r.w * 0.12) return Math.round(t);
                return Math.round(x);
            };
            const y = snapY(clamp(r.y, p.y - r.h + 1, p.y + p.h - 1));
            const x = snapX(clamp(r.x, p.x - r.w + 1, p.x + p.w - 1));
            tryAt(p.x + p.w, y);      // right of p
            tryAt(p.x - r.w, y);      // left of p
            tryAt(x, p.y + p.h);      // below p
            tryAt(x, p.y - r.h);      // above p
        }
        return best || { x: r.x, y: r.y };
    }
    // Lay out rects ({ id, x, y, w, h }). `fixedId` stays where it is; the rest
    // join one at a time, nearest first. The result starts at 0,0.
    function pack(rects, fixedId) {
        const list = rects.map(r => Object.assign({}, r));
        const first = list.find(r => r.id === fixedId) || list.slice().sort((a, b) => a.x - b.x || a.y - b.y)[0];
        if (!first) return list;
        const placed = [first];
        const rest = list.filter(r => r !== first)
            .sort((a, b) => Math.hypot(a.x - first.x, a.y - first.y) - Math.hypot(b.x - first.x, b.y - first.y));
        for (const r of rest) {
            const p = attach(r, placed);
            r.x = p.x; r.y = p.y;
            placed.push(r);
        }
        const minX = Math.min(...list.map(r => r.x)), minY = Math.min(...list.map(r => r.y));
        for (const r of list) { r.x -= minX; r.y -= minY; }
        return list;
    }

    // ---- Changing things ----
    function stateOf(o) {
        return { id: o.id, enabled: o.enabled, x: o.x, y: o.y, mode: o.mode, scale: o.scale,
                 transform: o.transform, adaptiveSync: o.adaptiveSync };
    }
    function currentStates() { return outputs.map(stateOf); }

    // Apply a full set of states (one per connected monitor).
    function applyStates(states) {
        const cmds = [];
        for (const s of states) {
            const q = "output \"" + s.id + "\" ";
            if (!s.enabled) { cmds.push(q + "disable"); continue; }
            cmds.push(q + "enable mode " + modeString(s.mode) + " scale " + s.scale
                + " transform " + s.transform + " adaptive_sync " + (s.adaptiveSync ? "on" : "off")
                + " pos " + s.x + " " + s.y);
        }
        if (cmds.length) Quickshell.execDetached(["swaymsg", cmds.join("; ")]);
        pendingStates = states;
        afterApply.restart();
    }
    property var pendingStates: null
    Timer {
        id: afterApply
        interval: 350
        onTriggered: { root.reassign = true; root.refresh(); }
    }

    // Move monitors to new positions: { id: { x, y } } in logical pixels (already packed).
    function arrange(positions) {
        const states = currentStates().map(s => positions[s.id] ? Object.assign(s, positions[s.id]) : s);
        applyStates(states);
    }

    // Change one monitor (mode, scale, transform, adaptiveSync, enabled). Others
    // are moved so they still touch without overlapping.
    function configure(id, changes) {
        const before = currentStates();
        const states = before.map(s => s.id === id ? Object.assign({}, s, changes) : s);
        if (states.filter(s => s.enabled).length === 0) return; // never turn off the last one
        const rects = states.filter(s => s.enabled).map(s => Object.assign({ id: s.id, x: s.x, y: s.y }, logicalSize(s)));
        const packed = pack(rects, order(outputs)[0]);
        for (const r of packed) {
            const s = states.find(t => t.id === r.id);
            s.x = r.x; s.y = r.y;
        }
        applyStates(states);
        const needsConfirm = ["mode", "scale", "transform", "enabled"].some(k => k in changes);
        if (needsConfirm) {
            if (!revertTo) revertTo = before;
            countdown = confirmSeconds;
            confirmTimer.restart();
        }
    }
    function keep() { revertTo = null; confirmTimer.stop(); }
    function revert() {
        if (!revertTo) return;
        const st = revertTo;
        revertTo = null;
        confirmTimer.stop();
        applyStates(st);
    }
    Timer {
        id: confirmTimer
        interval: 1000
        repeat: true
        onTriggered: { root.countdown--; if (root.countdown <= 0) root.revert(); }
    }

    // ---- Saving ----
    function writeFiles() {
        const blocks = Object.assign({}, saved);
        const ids = savedOrder.slice();
        for (const o of outputs) {
            if (!ids.includes(o.id)) ids.push(o.id);
            const b = Object.assign({}, blocks[o.id] || {});
            delete b.disable;
            b.mode = " " + modeString(o.mode);
            b.pos = o.enabled ? o.x + " " + o.y : (b.pos || "0 0");
            b.transform = o.transform;
            b.scale = String(o.scale);
            b.scale_filter = b.scale_filter || "nearest";
            b.adaptive_sync = o.adaptiveSync ? "on" : "off";
            b.dpms = "on";
            if (!o.enabled) b.disable = "";
            blocks[o.id] = b;
        }
        let out = "# Written by Quickshell (Settings > Screen).\n\n";
        for (const id of ids) {
            const b = blocks[id];
            if (!b) continue;
            out += "output \"" + id + "\" {\n";
            for (const k in b) out += "    " + k + (b[k] === "" ? "" : " " + b[k]) + "\n";
            out += "}\n";
        }
        outputsView.setText(out);
        saved = blocks;
        savedOrder = ids;

        let ws = "# Written by Quickshell (Settings > Screen): workspaces follow the monitors left to right.\n\n";
        order(outputs).forEach((id, i) => ws += "workspace " + (i + 1) + " output '" + id + "'\n");
        workspacesView.setText(ws);
    }

    // Hand workspaces 1..n to the monitors from left to right, and move the
    // ones that already exist to their monitor.
    property bool reassign: false
    property string lastOrder: ""
    function assignWorkspaces() {
        const ids = order(outputs);
        const cmds = ids.map((id, i) => "workspace " + (i + 1) + " output \"" + id + "\"");
        if (cmds.length) Quickshell.execDetached(["swaymsg", cmds.join("; ")]);
        lastOrder = ids.join("|");
        wsProc.running = true;
    }
    function moveWorkspaces(list) {
        const ids = order(outputs);
        const focused = list.find(w => w.focused);
        const visible = list.filter(w => w.visible).map(w => w.num);
        const cmds = [];
        ids.forEach((id, i) => {
            const o = byId(id);
            const w = list.find(x => x.num === i + 1);
            if (w && o && w.output !== o.name)
                cmds.push("workspace number " + (i + 1), "move workspace to output \"" + id + "\"");
        });
        if (cmds.length === 0) return;
        // Show what each monitor showed before, then focus what was focused.
        for (const n of visible) cmds.push("workspace number " + n);
        if (focused) cmds.push("workspace number " + focused.num);
        Quickshell.execDetached(["swaymsg", cmds.join("; ")]);
    }

    // ---- Reading ----
    function refresh() { outputsProc.running = true; }

    function parseOutputs(text) {
        let list;
        try { list = JSON.parse(text); } catch (e) { return; }
        root.outputs = list.filter(o => !o.non_desktop).map(o => {
            const st = {
                id: outputId(o),
                name: o.name,
                label: (o.make + " " + o.model).replace(/\s+/g, " ").trim(),
                enabled: o.active,
                x: o.rect.x, y: o.rect.y, w: o.rect.width, h: o.rect.height,
                scale: o.scale > 0 ? o.scale : 1,
                transform: o.transform || "normal",
                adaptiveSync: o.adaptive_sync_status === "enabled",
                mode: o.current_mode && o.current_mode.width ? o.current_mode
                    : (o.modes[0] || { width: 1920, height: 1080, refresh: 60000 }),
                modes: o.modes,
                builtin: o.name.startsWith("eDP") || o.name.startsWith("LVDS")
            };
            if (!st.enabled) {
                // Not shown, so sway has no rect: use the saved position and size from the mode.
                const b = saved[st.id];
                const pos = b && b.pos ? b.pos.split(" ").map(Number) : [0, 0];
                const sz = logicalSize(st);
                st.x = pos[0]; st.y = pos[1]; st.w = sz.w; st.h = sz.h;
            }
            return st;
        });
        root.loaded = true;
        const ord = order(root.outputs).join("|");
        if (root.reassign || ord !== root.lastOrder) {
            const wasApply = root.reassign;
            root.reassign = false;
            root.assignWorkspaces();
            if (wasApply) root.writeFiles();
        }
    }

    function parseSaved(text) {
        const blocks = {}, ids = [];
        let cur = null;
        for (let line of text.split("\n")) {
            line = line.trim();
            const m = line.match(/^output\s+"([^"]+)"\s*\{$/) || line.match(/^output\s+'([^']+)'\s*\{$/);
            if (m) { cur = m[1]; blocks[cur] = {}; ids.push(cur); continue; }
            if (line === "}") { cur = null; continue; }
            if (!cur || line === "" || line.startsWith("#")) continue;
            const kv = line.match(/^(\S+)\s*(.*)$/);
            if (kv) blocks[cur][kv[1]] = kv[1] === "mode" ? " " + kv[2].trim() : kv[2].trim();
        }
        root.saved = blocks;
        root.savedOrder = ids;
    }

    Process {
        id: outputsProc
        command: ["swaymsg", "-r", "-t", "get_outputs"]
        stdout: StdioCollector { onStreamFinished: root.parseOutputs(this.text) }
    }
    Process {
        id: wsProc
        command: ["swaymsg", "-r", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.moveWorkspaces(JSON.parse(this.text)); } catch (e) {} }
        }
    }
    FileView {
        id: outputsView
        path: root.outputsFile
        printErrors: false
        onLoaded: { root.parseSaved(text()); if (!root.loaded) root.refresh(); }
        onLoadFailed: if (!root.loaded) root.refresh()
    }
    FileView {
        id: workspacesView
        path: root.workspacesFile
        printErrors: false
    }

    // Monitors plugged in or out: read again once sway has settled.
    Connections {
        target: Quickshell
        function onScreensChanged() { hotplug.restart() }
    }
    Timer { id: hotplug; interval: 1200; onTriggered: root.refresh() }
}
