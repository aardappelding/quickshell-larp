pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root
    property var files: []

    function fileUrl(path) { return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F") }
    function refresh() { if (!lister.running) lister.running = true }

    property string error: ""
    property bool pending: false

    function apply() {
        if (!Settings.wallpaper) return;
        const modes = { fill: "crop", fit: "fit", stretch: "stretch", center: "no" };
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/wallpaper.sh"), Settings.wallpaper, modes[Settings.wallpaperMode] || "crop"]);
    }
    function select(path) { Settings.wallpaper = path; apply() }

    // Runs matugen when the "Wallpaper" colour scheme is selected.
    function generate() {
        if (Settings.themeName !== "Wallpaper") return;
        if (!Settings.wallpaper) { error = "Pick a wallpaper to generate colours."; return; }
        if (matugen.running) { pending = true; return; }
        error = "";
        matugen.command = ["sh", Quickshell.shellPath("scripts/matugen.sh"), Settings.wallpaper];
        matugen.running = true;
    }

    Connections {
        target: Settings
        function onThemeNameChanged() { root.generate() }
        function onWallpaperChanged() { root.generate() }
    }

    // The palette is saved, so only run matugen at startup if there is none yet.
    Component.onCompleted: { refresh(); apply(); if (!Settings.wallpaperPalette) generate() }

    Process {
        id: matugen
        stdout: StdioCollector { id: matugenOut }
        stderr: StdioCollector { id: matugenErr }
        onExited: code => Qt.callLater(() => {
            if (root.pending) { root.pending = false; root.generate(); return; }
            try {
                if (code !== 0) throw new Error("no palette");
                Settings.wallpaperPalette = JSON.parse(matugenOut.text);
            } catch (e) {
                root.error = "matugen failed, see ~/.cache/quickshell-matugen/matugen.log";
                console.warn("matugen:", e, matugenErr.text);
            }
        })
    }

    Process {
        id: lister
        command: ["find", "-L", Settings.wallpaperDir, "-maxdepth", "1", "-type", "f",
                  "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector { onStreamFinished: root.files = this.text.split("\n").filter(l => l.length > 0).sort() }
    }
}
