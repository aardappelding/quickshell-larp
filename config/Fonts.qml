pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Fonts, read from config/fonts.json and changed in Settings > Appearance.
// Editing the file by hand works too; the shell updates right away.
//   family      text in the bar, popups and settings
//   iconFamily  icon font (a Nerd Font)
//   lockFamily  lock screen (copied to the login screen by scripts/greeter-sync.sh)
//   weight      normal text weight, 100-900 (400 = regular)
//   scale       text size, 1.0 = default, e.g. 1.1 for 10% larger
Singleton {
    id: root
    readonly property string family: data.family || "Fira Code"
    readonly property string iconFamily: data.iconFamily || "Symbols Nerd Font"
    readonly property string lockFamily: data.lockFamily || "Red Hat Display"
    readonly property int weight: Math.max(100, Math.min(900, data.weight || 400))
    // Used where text was bold: 300 heavier than normal.
    readonly property int boldWeight: Math.min(900, weight + 300)
    readonly property real scale: data.scale >= 0.5 && data.scale <= 3 ? data.scale : 1

    // Every installed font, sorted, for the font pickers.
    readonly property var installed: Qt.fontFamilies().filter(f => !f.startsWith(".")).sort((a, b) => a.localeCompare(b))

    function set(key, value) { data[key] = value; }

    FileView {
        path: Quickshell.shellPath("config/fonts.json")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: data
            property string family: "Fira Code"
            property string iconFamily: "Symbols Nerd Font"
            property string lockFamily: "Red Hat Display"
            property int weight: 400
            property real scale: 1.0
        }
    }
}
