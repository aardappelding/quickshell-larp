pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Saved fingerprints through fprintd. Adding and deleting ask for your password
// through polkit (see popups/PolkitDialog.qml).
Singleton {
    id: root

    readonly property string user: Quickshell.env("USER")
    readonly property var allFingers: [
        "right-index-finger", "right-middle-finger", "right-ring-finger", "right-little-finger", "right-thumb",
        "left-index-finger", "left-middle-finger", "left-ring-finger", "left-little-finger", "left-thumb"
    ]

    property bool available: false      // a reader was found
    property string device: ""
    property var fingers: []            // enrolled finger names
    property int stages: 0              // touches needed for one enrollment

    // Enrollment state
    property string enrolling: ""       // finger being enrolled, "" when idle
    property int passed: 0
    property string status: ""          // last message for the UI
    property bool statusIsError: false
    property bool busy: false           // deleting

    function label(finger) {
        const s = finger.replace(/-finger$/, "").replace(/-/g, " ");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    function refresh() { lister.running = true; }

    function enroll(finger) {
        if (enrolling !== "" || busy) return;
        passed = 0; statusIsError = false;
        status = "Waiting for permission…";
        enrolling = finger;
        enroller.command = ["fprintd-enroll", "-f", finger, user];
        enroller.running = true;
    }

    function cancel() {
        if (enroller.running) enroller.signal(2);   // SIGINT, fprintd-enroll releases the reader
    }

    function remove(finger) {
        if (enrolling !== "" || busy) return;
        busy = true; statusIsError = false; status = "";
        deleter.command = ["fprintd-delete", user, "-f", finger];
        deleter.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: lister
        command: ["fprintd-list", root.user]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text;
                root.available = /Found [1-9]|Device at|Using device|Fingerprints for user/.test(t);
                const dev = t.match(/on (.+?) \(/);
                root.device = dev ? dev[1] : "";
                const list = [];
                const re = /#\d+: ([a-z-]+)/g;
                let m;
                while ((m = re.exec(t)) !== null) list.push(m[1]);
                root.fingers = list;
            }
        }
    }

    Process {
        id: stageReader
        running: true
        command: ["gdbus", "call", "--system", "--dest", "net.reactivated.Fprint",
                  "--object-path", "/net/reactivated/Fprint/Device/0",
                  "--method", "org.freedesktop.DBus.Properties.Get",
                  "net.reactivated.Fprint.Device", "num-enroll-stages"]
        stdout: StdioCollector {
            onStreamFinished: { const m = text.match(/(\d+)/); root.stages = m ? parseInt(m[1]) : 0; }
        }
    }

    Process {
        id: enroller
        property bool done: false
        onStarted: done = false
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/Enroll result: ([a-z-]+)/);
                if (line.startsWith("Enrolling")) { root.status = "Touch the reader"; root.statusIsError = false; return; }
                if (!m) {
                    if (/failed|error|not authorized/i.test(line)) { root.status = line.trim(); root.statusIsError = true; }
                    return;
                }
                const r = m[1];
                root.statusIsError = false;
                switch (r) {
                case "enroll-stage-passed":
                    root.passed++;
                    root.status = "Lift your finger and touch again"; break;
                case "enroll-completed":
                    enroller.done = true;
                    root.passed = root.stages;
                    root.status = root.label(root.enrolling) + " added"; break;
                case "enroll-retry-scan":
                case "enroll-swipe-too-short":
                    root.status = "Didn't catch that, touch again"; break;
                case "enroll-finger-not-centered":
                    root.status = "Center your finger on the reader"; break;
                case "enroll-remove-and-retry":
                    root.status = "Lift your finger and try again"; break;
                case "enroll-duplicate":
                    root.status = "This finger is already saved"; root.statusIsError = true; break;
                case "enroll-data-full":
                    root.status = "The reader is full, delete a finger first"; root.statusIsError = true; break;
                default:
                    root.status = "Adding the finger failed (" + r + ")"; root.statusIsError = true;
                }
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (/NotAuthorized|not authorized|PermissionDenied/i.test(line)) root.status = "Permission was not given";
                else if (/AlreadyInUse/.test(line)) root.status = "The reader is busy";
                else return;
                root.statusIsError = true;
            }
        }
        onExited: code => {
            if (!done && !root.statusIsError) {
                root.status = code === 0 ? "" : "Cancelled";
                root.statusIsError = false;
            }
            root.enrolling = "";
            root.refresh();
        }
    }

    Process {
        id: deleter
        stderr: StdioCollector {
            onStreamFinished: if (/NotAuthorized|not authorized|PermissionDenied/i.test(text)) {
                root.status = "Permission was not given"; root.statusIsError = true;
            }
        }
        onExited: { root.busy = false; root.refresh(); }
    }
}
