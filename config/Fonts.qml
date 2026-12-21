pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Fonts, read from config/fonts.json. Edit that file and the shell updates
// right away:
//   family      text in the bar, popups and settings
//   iconFamily  icon font (a Nerd Font)
//   lockFamily  lock screen (the login screen keeps its own copy)
//   scale       text size, 1.0 = default, e.g. 1.1 for 10% larger
Singleton {
    readonly property string family: data.family || "Fira Code"
    readonly property string iconFamily: data.iconFamily || "Symbols Nerd Font"
    readonly property string lockFamily: data.lockFamily || "Red Hat Display"
    readonly property real scale: data.scale > 0.5 && data.scale < 3 ? data.scale : 1

    FileView {
        path: Quickshell.shellPath("config/fonts.json")
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: data
            property string family: "Fira Code"
            property string iconFamily: "Symbols Nerd Font"
            property string lockFamily: "Red Hat Display"
            property real scale: 1.0
        }
    }
}
