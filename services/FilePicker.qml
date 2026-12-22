pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// File chooser (zenity). Settings is drawn above all normal windows, so it hides
// itself while `picking` is on (keeping what was filled in) and comes back after.
Singleton {
    id: root
    readonly property bool picking: chooser.running
    property var callback: null

    // filters: ["Images | *.png *.jpg", ...]; done(path) is only called when a file was picked.
    function pick(title, filters, done) {
        if (chooser.running) return;
        callback = done;
        chooser.command = ["zenity", "--file-selection", "--title=" + title, "--filename=" + Quickshell.env("HOME") + "/"]
            .concat(filters.map(f => "--file-filter=" + f));
        chooser.running = true;
    }

    Process {
        id: chooser
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.replace(/\n$/, "");
                const done = root.callback;
                root.callback = null;
                if (p !== "" && done) done(p);
            }
        }
    }
}
