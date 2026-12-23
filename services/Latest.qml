import QtQuick
import Quickshell.Io

// Runs a command for a slider: one at a time, and while one runs only the newest is kept.
// So dragging doesn't start a program for every step, and the last value always wins.
Process {
    id: root
    property var next: null

    function send(cmd) {
        if (running) { next = cmd; return; }
        command = cmd;
        running = true;
    }
    onRunningChanged: if (!running && next) {
        const cmd = next;
        next = null;
        Qt.callLater(send, cmd);
    }
}
