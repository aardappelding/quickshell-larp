import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import qs.lockscreen

// Login screen for greetd, run inside cage by greeter/install.sh:
//   cage -s -- quickshell -p /etc/greetd/qs-greeter
// Wallpaper, picture and user come from /var/lib/qs-greeter, which your
// own Quickshell keeps up to date (scripts/greeter-sync.sh).
//
// Fingerprint: greetd's PAM stack tries the reader first. If you type a
// password while it is waiting, the greeter creates a flag file that ends the
// scan (see qs-skip-fprint.sh); PAM then asks for the password in the same login.
//
// greetd answers one request at a time, and not at all while PAM is scanning.
// Quickshell's Greetd doesn't match answers to requests: after a cancel directly
// followed by a new login, it takes the "success" of the cancel for a finished
// login ("session is not ready"). So never cancel while an answer is pending, and
// wait a moment between a cancel and the next login.
ShellRoot {
    id: root

    readonly property string dataDir: "/var/lib/qs-greeter/"
    readonly property string skipFlag: "/tmp/qs-greeter-password"

    property string user: cfg.user
    property var sessions: []          // [{ name, exec, desktopNames }]
    property int sessionIndex: 0

    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property string fingerprintHint: ""
    property bool waitingForPassword: false
    property string queuedPassword: ""
    property bool pending: false       // greetd still has to answer (PAM is busy or scanning)
    property bool restartWanted: false // restart as soon as it has
    property bool authSeen: false      // PAM said something in this login attempt
    // The reader was used in this login attempt (so an empty Enter can restart it).
    property bool fingerprintSeen: false

    FileView {
        path: root.dataDir + "greeter.json"
        // The file is read in the background, so the login starts once it is in.
        onLoaded: root.startSession()
        onLoadFailed: (error) => {
            root.message = "Cannot read " + root.dataDir + "greeter.json";
            root.messageIsError = true;
        }
        JsonAdapter {
            id: cfg
            property string user: ""
            property string wallpaper: ""
            property string avatar: ""
            property bool use24h: true
            property string accent: "#8ad0ef"
            // Lock screen settings, so the login screen looks the same.
            property string clockStyle: "large"
            property string clockPosition: "left"
            property string loginPosition: "left"
            property string fontFamily: "Red Hat Display"
            property var fonts: []
        }
    }

    // The lock screen font's files, copied over by your session (they may be
    // installed only in your home folder, which the greeter cannot read).
    Instantiator {
        model: cfg.fonts
        delegate: FontLoader {
            required property string modelData
            source: "file://" + root.dataDir + modelData
        }
    }

    function startSession() {
        if (sleep.sleeping) return; // started again after waking up
        if (!Greetd.available) { message = "greetd is not running"; messageIsError = true; return; }
        if (user === "") { message = "No user configured in " + dataDir + "greeter.json"; messageIsError = true; return; }
        waitingForPassword = false;
        restartWanted = false;
        fingerprintHint = "";
        authSeen = false;
        pending = true;
        Greetd.createSession(user);
    }
    function restartSession() {
        waitingForPassword = false;
        if (pending) { restartWanted = true; endScan.running = true; return; } // continues in onAuthMessage
        Greetd.cancelSession();
        startLater.restart();
    }
    // Gives greetd time to answer the cancel first.
    Timer { id: startLater; interval: 500; onTriggered: root.startSession() }

    // Empty Enter: the reader timed out and PAM moved on to the password,
    // so start the login again, which begins with the fingerprint.
    function retryFingerprint() {
        if (busy) return;
        message = "";
        if (!waitingForPassword) return; // still listening for a finger
        fingerprintHint = "Touch the fingerprint reader";
        restartSession();
    }
    function submit(pw) {
        message = "";
        if (waitingForPassword) {
            waitingForPassword = false;
            busy = true;
            pending = true;
            Greetd.respond(pw);
            return;
        }
        // Still waiting on the fingerprint reader: end the scan. The password is
        // sent when PAM asks for it.
        queuedPassword = pw;
        busy = true;
        endScan.running = true;
    }

    // Ends a running scan, or makes PAM skip the next one (see qs-skip-fprint.sh).
    Process {
        id: endScan
        command: ["touch", root.skipFlag]
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            root.authSeen = true;
            if (responseRequired) {
                root.pending = false;
                root.fingerprintHint = "";
                if (root.queuedPassword !== "") {
                    const pw = root.queuedPassword;
                    root.queuedPassword = "";
                    root.restartWanted = false;
                    root.pending = true;
                    Greetd.respond(pw);
                } else if (root.restartWanted) {
                    if (!sleep.sleeping) root.restartSession();
                } else {
                    root.waitingForPassword = true;
                    root.busy = false;
                    if (root.fingerprintSeen) root.fingerprintHint = "Press Enter to use your fingerprint";
                }
            } else if (error) {
                root.message = message;
                root.messageIsError = true;
            } else if (/finger|swipe|touch|reader/i.test(message)) {
                root.fingerprintSeen = true;
                root.fingerprintHint = message;
            } else if (message !== "") {
                root.message = message;
                root.messageIsError = false;
            }
        }
        function onAuthFailure(message) {
            root.busy = false;
            root.queuedPassword = "";
            root.message = message && !/authentication failure|AUTH_ERR/i.test(message) ? message : "Wrong password";
            root.messageIsError = true;
            root.surfaceClear();
            root.pending = false;
            startLater.restart(); // Quickshell cancels this login itself
        }
        function onReadyToLaunch() {
            root.pending = false;
            // PAM always says something first, so this was the answer to an older request.
            if (!root.authSeen) {
                if (root.queuedPassword !== "") endScan.running = true;
                root.restartSession();
                return;
            }
            const s = root.sessions[root.sessionIndex];
            const exec = s ? s.exec : "sway";
            const env = ["XDG_SESSION_TYPE=wayland"];
            if (s && s.desktopNames) env.push("XDG_CURRENT_DESKTOP=" + s.desktopNames);
            root.busy = true;
            Greetd.launch(exec.split(" ").filter(a => a !== ""), env, true);
        }
        function onError(error) {
            root.busy = false;
            root.queuedPassword = "";
            root.message = error;
            root.messageIsError = true;
            root.pending = false;
            root.restartSession();
        }
    }

    signal surfaceClear()

    // Suspend: a fingerprint scan left running while the computer sleeps
    // jams the reader. End it just before sleeping and start the login again
    // after waking up, which begins a fresh scan.
    SleepWatch {
        id: sleep
        name: "Quickshell login screen"
        inhibit: !root.busy
        onAboutToSleep: {
            resumeRestart.stop();
            startLater.stop();
            root.fingerprintHint = "";
            if (root.pending && !root.busy) endScan.running = true;
        }
        onWoke: if (!root.busy) resumeRestart.restart()
    }
    Timer {
        id: resumeRestart
        interval: 2000
        onTriggered: { root.fingerprintHint = ""; root.message = ""; root.restartSession(); }
    }

    // Installed Wayland sessions.
    Process {
        running: true
        command: ["sh", "-c", "for f in /usr/share/wayland-sessions/*.desktop; do [ -f \"$f\" ] || continue; "
            + "n=$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-); e=$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2-); "
            + "d=$(grep -m1 '^DesktopNames=' \"$f\" | cut -d= -f2- | tr ';' ':'); printf '%s\\t%s\\t%s\\n' \"$n\" \"$e\" \"$d\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.sessions = this.text.split("\n").filter(l => l !== "").map(l => {
                    const p = l.split("\t");
                    return { name: p[0], exec: p[1], desktopNames: (p[2] || "").replace(/:$/, "") };
                });
                const sway = root.sessions.findIndex(s => /sway/i.test(s.exec));
                if (sway >= 0) root.sessionIndex = sway;
            }
        }
    }


    FloatingWindow {
        id: win
        visible: true
        color: "black"
        title: "Login"

        LoginSurface {
            id: surface
            anchors.fill: parent
            wallpaper: cfg.wallpaper ? "file://" + root.dataDir + cfg.wallpaper : ""
            avatar: cfg.avatar ? "file://" + root.dataDir + cfg.avatar : ""
            username: root.user
            use24h: cfg.use24h
            accent: cfg.accent
            fontFamily: cfg.fontFamily
            clockStyle: cfg.clockStyle
            clockPosition: cfg.clockPosition
            loginPosition: cfg.loginPosition
            busy: root.busy
            message: root.message
            messageIsError: root.messageIsError
            fingerprintHint: root.fingerprintHint
            onSubmitted: (pw) => root.submit(pw)
            onFingerprintRequested: root.retryFingerprint()
            Component.onCompleted: forceActiveFocus()

            Connections {
                target: root
                function onSurfaceClear() { surface.clearPassword(); surface.focusPassword(); }
            }

            MenuButton {
                icon: ""
                tooltip: "Power off"
                onClicked: Quickshell.execDetached(["loginctl", "poweroff"])
            }
            MenuButton {
                icon: "󰜉" // restart
                tooltip: "Reboot"
                onClicked: Quickshell.execDetached(["loginctl", "reboot"])
            }
            MenuButton {
                icon: "󰒲" // sleep
                tooltip: "Suspend"
                onClicked: Quickshell.execDetached(["loginctl", "suspend"])
            }
            MenuButton {
                visible: root.sessions.length > 0
                icon: ""
                tooltip: root.sessions.length > 0 ? "Session: " + root.sessions[root.sessionIndex].name + " (click to change)" : ""
                onClicked: root.sessionIndex = (root.sessionIndex + 1) % root.sessions.length
            }
        }
    }
}
