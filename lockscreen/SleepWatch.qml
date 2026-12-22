import QtQuick
import Quickshell
import Quickshell.Io

// Tells when the computer is about to sleep and when it woke up, from
// logind's PrepareForSleep signal (gdbus monitor on the system bus).
//
// While `inhibit` is on it holds a "delay" sleep lock, so the owner gets a
// moment in aboutToSleep() to stop the fingerprint scan before the computer
// sleeps: a scan left running across a suspend jams the reader until its
// timeout. If the signal can't be read, a jump in the clock still reports
// the wake-up.
Scope {
    id: root
    property bool inhibit: false
    property string name: "Quickshell"
    property bool sleeping: false
    signal aboutToSleep()
    signal woke()

    function wake() {
        if (!sleeping && !jumped) return;
        jumped = false;
        sleeping = false;
        lastTick = Date.now(); // so the clock check doesn't report it again
        console.info(name + ": woke up");
        woke();
    }
    property bool jumped: false

    Process {
        id: monitor
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1",
                  "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("PrepareForSleep") < 0) return;
                if (/\(true/.test(line)) {
                    console.info(root.name + ": going to sleep");
                    root.sleeping = true;
                    root.aboutToSleep();
                    release.restart();
                } else if (/\(false/.test(line)) {
                    root.wake();
                }
            }
        }
        onExited: restartMonitor.restart()
    }
    Timer { id: restartMonitor; interval: 3000; onTriggered: monitor.running = true }

    // The delay lock: held while inhibit is on, let go shortly after
    // aboutToSleep() so the computer can go to sleep.
    property bool released: false
    Timer { id: release; interval: 400; onTriggered: root.released = true }
    onSleepingChanged: if (!sleeping) released = false
    Process {
        running: root.inhibit && !root.released
        command: ["elogind-inhibit", "--what=sleep", "--mode=delay", "--who=" + root.name,
                  "--why=Stop the fingerprint scan before sleeping",
                  "sh", "-c", "while kill -0 \"$PPID\" 2>/dev/null; do sleep 5; done"]
    }

    // Fallback: timers stand still during a suspend, so a big jump in the
    // clock means the computer slept.
    property real lastTick: Date.now()
    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            const now = Date.now();
            if (now - root.lastTick > 8000) { root.jumped = true; root.wake(); }
            root.lastTick = now;
        }
    }
}
