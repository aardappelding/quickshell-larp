pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keyboard shortcuts, edited in Settings > Shortcuts.
//
// The defaults come from the sway config: for each action below, the bindsym
// with the same command is its current key. Changed keys are saved in
// settings.json, applied right away through swaymsg (unbind the old key, bind
// the new one) and written to ~/.config/sway/quickshell-shortcuts.conf, which
// the sway config includes at the end so they also survive a sway reload.
// That file also defines the "quickshell-record" mode: while a new key is being
// recorded sway is switched to it, so it passes every key on to the shell
// instead of running the shortcut that is already on it.
Singleton {
    id: root

    readonly property string swayConfig: Quickshell.env("HOME") + "/.config/sway/config"
    readonly property string includeFile: Quickshell.env("HOME") + "/.config/sway/quickshell-shortcuts.conf"
    readonly property string recordMode: "quickshell-record"

    // group, id, label, sway command, fallback key when the config has none
    readonly property var actions: [
        { group: "Shell", id: "settings", label: "Settings", command: "exec qs ipc call settings toggle", fallback: "Mod4+s" },
        { group: "Shell", id: "quicksettings", label: "Quick settings", command: "exec qs ipc call quicksettings toggle", fallback: "Mod4+c" },
        { group: "Shell", id: "notifications", label: "Notification center", command: "exec qs ipc call notifications toggle", fallback: "Mod4+n" },
        { group: "Shell", id: "mediaplayer", label: "Media player", command: "exec qs ipc call mediaplayer toggle", fallback: "Mod4+p" },
        { group: "Shell", id: "themeswitcher", label: "Theme switcher", command: "exec qs ipc call themeswitcher toggle", fallback: "Mod4+t" },
        { group: "Shell", id: "lock", label: "Lock screen", command: "exec qs ipc call lock lock", fallback: "Mod4+l" },
        { group: "Apps", id: "terminal", label: "Terminal", command: "exec $term", fallback: "Mod4+Return" },
        { group: "Apps", id: "launcher", label: "App launcher", command: "exec $menu", fallback: "Mod4+d" },
        { group: "Windows", id: "kill", label: "Close window", command: "kill", fallback: "Mod4+q" },
        { group: "Windows", id: "fullscreen", label: "Fullscreen", command: "fullscreen", fallback: "Mod4+f" },
        { group: "Windows", id: "floating", label: "Toggle floating", command: "floating toggle", fallback: "Mod4+Shift+space" },
        { group: "Screenshots", id: "shot-area", label: "Screenshot of an area", command: "exec grimshot save area - | satty --filename -", fallback: "Mod4+Shift+Print" },
        { group: "Screenshots", id: "shot-window", label: "Screenshot of the window", command: "exec grimshot save active - | satty --filename -", fallback: "Mod4+Ctrl+Print" },
        { group: "Screenshots", id: "shot-screen", label: "Screenshot of the screen", command: "exec grimshot save screen - | satty --filename -", fallback: "Mod4+Print" },
        { group: "Sway", id: "reload", label: "Reload sway", command: "reload", fallback: "Mod4+Shift+c" }
    ]

    // Parsed from the sway config: { normalised key: command } and $variables.
    property var configBinds: ({})
    property var vars: ({})
    property bool loaded: false
    property bool recording: false

    // ---- keys ----
    readonly property var modOrder: ["Mod4", "Ctrl", "Mod1", "Shift"]
    function canonMod(m) {
        const l = m.toLowerCase();
        if (l === "mod4" || l === "super" || l === "logo") return "Mod4";
        if (l === "mod1" || l === "alt") return "Mod1";
        if (l === "ctrl" || l === "control") return "Ctrl";
        if (l === "shift") return "Shift";
        return m;
    }
    // "$mod+shift+N" -> "Mod4+Shift+n"
    function normalise(combo) {
        const parts = expand(combo).split("+").filter(p => p !== "");
        if (parts.length === 0) return "";
        let key = parts.pop();
        if (key.length === 1) key = key.toLowerCase();
        const mods = parts.map(canonMod).sort((a, b) => modOrder.indexOf(a) - modOrder.indexOf(b));
        return mods.concat([key]).join("+");
    }
    function expand(text) {
        return text.replace(/\$[A-Za-z_][A-Za-z0-9_]*/g, v => root.vars[v] !== undefined ? root.vars[v] : v);
    }
    // "Mod4+Shift+n" -> ["Super", "Shift", "N"]
    function keyNames(combo) {
        const names = { Mod4: "Super", Mod1: "Alt", Ctrl: "Ctrl", Shift: "Shift", Return: "Enter", space: "Space",
                        Print: "Print", BackSpace: "Backspace", Prior: "Page Up", Next: "Page Down",
                        minus: "-", equal: "=", comma: ",", period: ".", slash: "/", semicolon: ";",
                        apostrophe: "'", bracketleft: "[", bracketright: "]", backslash: "\\", grave: "`" };
        return combo.split("+").filter(p => p !== "").map(p => names[p] || (p.length === 1 ? p.toUpperCase() : p));
    }

    // ---- actions ----
    function action(id) { return actions.find(a => a.id === id); }
    function defaultKey(id) {
        const a = action(id);
        for (const k in configBinds) if (configBinds[k] === a.command) return k;
        return normalise(a.fallback);
    }
    function key(id) { return Settings.shortcuts[id] || defaultKey(id); }
    function isChanged(id) { return !!Settings.shortcuts[id] && Settings.shortcuts[id] !== defaultKey(id); }

    // What else already uses this key: an action label or a sway command, or "".
    function conflict(id, combo) {
        for (const a of actions) if (a.id !== id && key(a.id) === combo) return a.label;
        const cmd = configBinds[combo];
        if (cmd === undefined) return "";
        if (actions.some(a => a.command === cmd)) return ""; // moved away from this key
        return cmd;
    }

    function set(id, combo) {
        const old = key(id);
        if (combo === old) return;
        const map = Object.assign({}, Settings.shortcuts);
        if (combo === defaultKey(id)) delete map[id]; else map[id] = combo;
        Settings.shortcuts = map;
        swaymsg(["unbindsym", old]);
        swaymsg(["bindsym", combo, expand(action(id).command)]);
        writeInclude();
    }
    function reset(id) { set(id, defaultKey(id)); }
    function resetAll() { for (const a of actions) if (isChanged(a.id)) reset(a.id); }

    // While recording, sway hands every key to us instead of running bindings.
    function startRecording() { recording = true; swaymsg(["mode", recordMode]); }
    function stopRecording() { if (!recording) return; recording = false; swaymsg(["mode", "default"]); }

    function swaymsg(args) { Quickshell.execDetached(["swaymsg", "--"].concat(args)); }

    function writeInclude() {
        let out = "# Written by Quickshell (Settings > Shortcuts). Changes here are overwritten.\n"
                + "# The sway config includes this file at its end.\n\n"
                + "# Used while Settings records a new shortcut: no bindings, so every key reaches the shell.\n"
                + "mode \"" + recordMode + "\" {\n    bindsym --release Mod4+Escape mode default\n}\n\n";
        for (const a of actions) {
            if (!isChanged(a.id)) continue;
            out += "# " + a.label + "\n";
            out += "unbindsym " + defaultKey(a.id) + "\n";
            out += "bindsym " + key(a.id) + " " + a.command + "\n";
        }
        includeView.setText(out);
    }

    // At start: put the changed keys in place (sway may have just loaded its
    // own config without them, e.g. right after login).
    function applyAll() {
        for (const a of actions) {
            if (!isChanged(a.id)) continue;
            swaymsg(["unbindsym", defaultKey(a.id)]);
            swaymsg(["bindsym", key(a.id), expand(a.command)]);
        }
        writeInclude();
    }

    function parse(text) {
        const v = {}, binds = {};
        let modeDepth = 0, depth = 0;
        for (let line of text.split("\n")) {
            line = line.trim();
            if (line === "" || line.startsWith("#")) continue;
            const set = line.match(/^set\s+(\$\S+)\s+(.+)$/);
            if (set) { v[set[1]] = set[2].trim(); continue; }
            if (/^mode\s.*\{$/.test(line)) { modeDepth = depth + 1; depth++; continue; }
            if (line.endsWith("{")) { depth++; continue; }
            if (line === "}") { if (depth === modeDepth) modeDepth = 0; depth--; continue; }
            if (modeDepth) continue;
            const m = line.match(/^bindsym\s+((?:--\S+\s+)*)(\S+)\s+(.+)$/);
            if (m) binds[m[2]] = m[3].trim();
        }
        root.vars = v;
        const out = {};
        for (const k in binds) out[normalise(k)] = binds[k];
        root.configBinds = out;
        root.loaded = true;
    }

    FileView {
        id: configView
        path: root.swayConfig
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const first = !root.loaded;
            root.parse(text());
            if (first) root.applyAll();
        }
    }
    FileView {
        id: includeView
        path: root.includeFile
        printErrors: false
    }
}
