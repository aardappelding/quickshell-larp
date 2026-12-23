import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.config
import qs.services

// Session lock (replaces swaylock). Fingerprint and password are checked at
// the same time with two PAM contexts, using the configs in ../pam/, so
// either one unlocks. Lock with: qs ipc call lock lock
// It also locks before the computer sleeps and when nothing happens for a while
// (Settings > Lock screen).
Scope {
    id: root

    property bool locked: false
    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property string fingerprintHint: ""
    property string pendingPassword: ""
    property bool fingerprintUsable: true
    // After this many fingers that don't match, only the password unlocks.
    readonly property int maxScans: 5
    property int failedScans: 0
    readonly property bool scansUsedUp: failedScans >= maxScans
    readonly property string usedUpHint: "Too many tries, use your password"

    // Quickshell reloads when one of its files changes, and a reload would start out
    // unlocked: no reloading while locked. After a crash the screen stays locked but
    // empty; this file tells the restarted shell to show the lock screen again.
    onLockedChanged: Quickshell.watchFiles = !locked
    FileView {
        id: lockedMark
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-locked"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }
    Component.onCompleted: if (lockedMark.text().trim() === "1") lock()

    IdleMonitor {
        enabled: Settings.lockIdleMinutes > 0 && !root.locked
        timeout: Math.max(1, Settings.lockIdleMinutes) * 60
        onIsIdleChanged: if (isIdle) root.lock()
    }

    signal resetInputs()

    function lock() {
        if (locked) return;
        message = ""; busy = false; fingerprintUsable = true; failedScans = 0;
        Popups.close();
        lockedMark.setText("1");
        locked = true;
        if (!sleep.sleeping) startFingerprint(); // otherwise it starts after waking up
    }
    function unlock() {
        retry.stop(); wakeRetry.stop(); waitFresh.running = false;
        wakeTries = 0;
        fingerprint.abort();
        password.abort();
        fingerprintHint = "";
        locked = false;
        lockedMark.setText("0");
        resetInputs();
    }
    readonly property string enterHint: "Press Enter to use your fingerprint"
    // Empty Enter: start listening for a finger again (after a timeout or error).
    function retryFingerprint() {
        if (!locked) return;
        message = "";
        if (scansUsedUp) { fingerprintHint = usedUpHint; return; }
        fingerprintUsable = true;
        if (fingerprint.active) { fingerprintHint = "Touch the fingerprint reader"; return; }
        fingerprintHint = "Touch the fingerprint reader";
        fingerprint.start();
    }
    function startFingerprint() {
        if (!locked || !fingerprintUsable || scansUsedUp || fingerprint.active) return;
        fingerprint.start();
    }
    function tryPassword(pw) {
        if (busy) return;
        pendingPassword = pw;
        busy = true;
        message = "";
        if (!password.start()) { busy = false; message = "Could not start authentication"; messageIsError = true; }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock() }
        function isLocked(): bool { return root.locked }
    }

    PamContext {
        id: password
        configDirectory: Quickshell.shellPath("pam")
        config: "password"
        onResponseRequiredChanged: if (responseRequired) { respond(root.pendingPassword); root.pendingPassword = ""; }
        onCompleted: (result) => {
            root.busy = false;
            if (result === PamResult.Success) { root.unlock(); return; }
            root.message = "Wrong password";
            root.messageIsError = true;
            root.resetInputs();
        }
        onError: (err) => { root.busy = false; root.message = "Authentication error"; root.messageIsError = true; }
    }

    PamContext {
        id: fingerprint
        configDirectory: Quickshell.shellPath("pam")
        config: "fingerprint"
        onMessageChanged: if (message !== "") { root.fingerprintHint = message; console.info("lock: reader:", message); }
        onCompleted: (result) => {
            console.info("lock: fingerprint scan ended:", result);
            if (result === PamResult.Success) { root.unlock(); return; }
            // Stopped on purpose (unlocking, or going to sleep).
            if (!root.locked || sleep.sleeping) return;
            if (result === PamResult.Error) {
                // Right after waking up the reader may not be back yet: keep trying for a while.
                if (root.wakeTries > 0) { root.retryAfterWake(); return; }
                // Timed out, or no reader / no enrolled finger: stop listening.
                // An empty Enter starts it again.
                root.fingerprintUsable = false;
                root.fingerprintHint = Fingerprint.fingers.length > 0 ? root.enterHint : "";
                return;
            }
            root.failedScans++;
            root.fingerprintHint = root.scansUsedUp ? root.usedUpHint : "Not recognised, try again";
            retry.restart();
        }
        // onCompleted(Error) always follows and handles it.
        onError: (err) => console.info("lock: fingerprint error:", err)
    }
    Timer { id: retry; interval: 800; onTriggered: root.startFingerprint() }

    // Suspend: a scan left running while the computer sleeps jams the reader
    // (the fingerprint stops working, and sudo can't use it either until the
    // scan times out). So stop it just before sleeping, and start a fresh one
    // after waking up, retrying while the reader comes back.
    //
    // fprintd itself can also come out of a suspend broken: every scan fails until
    // it has been idle for 30 s and quits. system/fprintd-sleep.sh (a root sleep
    // hook) prevents that. Without the hook, two quick tries are followed by leaving
    // fprintd alone until it is gone, as each try would keep the broken one alive.
    property int wakeTries: 0
    function retryAfterWake() {
        wakeTries--;
        if (wakeTries === 4) {
            console.info("lock: fprintd doesn't work after waking up, waiting for it to quit");
            fingerprintHint = "The fingerprint reader is starting up...";
            waitFresh.running = true;
        } else wakeRetry.restart();
    }
    Process {
        id: waitFresh
        command: ["sh", "-c", "i=0; while pgrep -x fprintd >/dev/null && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done; echo $i"]
        stdout: StdioCollector { id: waitedFor }
        onExited: {
            if (!root.locked || sleep.sleeping || root.wakeTries === 0) return;
            console.info("lock: waited", waitedFor.text.trim(), "s for fprintd to quit");
            wakeRetry.restart();
        }
    }
    SleepWatch {
        id: sleep
        name: "Quickshell lock screen"
        inhibit: root.locked || Settings.lockOnSleep
        hold: root.locked && !sessionLock.secure
        onAboutToSleep: {
            if (Settings.lockOnSleep) root.lock();
            retry.stop(); wakeRetry.stop(); waitFresh.running = false;
            if (fingerprint.active) fingerprint.abort();
            root.fingerprintHint = "";
        }
        onWoke: {
            if (!root.locked) return;
            retry.stop();
            if (fingerprint.active) fingerprint.abort();
            if (root.scansUsedUp) { root.fingerprintHint = root.usedUpHint; return; }
            root.fingerprintUsable = true;
            root.fingerprintHint = "";
            root.wakeTries = 6;
            wakeRetry.restart();
        }
    }
    Timer {
        id: wakeRetry
        interval: 2000
        onTriggered: {
            if (!root.locked) return;
            root.fingerprintUsable = true;
            root.fingerprintHint = "";
            if (!fingerprint.active) {
                console.info("lock: starting the fingerprint scan after waking up");
                fingerprint.start();
            }
        }
    }
    // Once the reader answers, stop counting wake-up retries.
    Connections {
        target: fingerprint
        function onMessageChanged() { if (fingerprint.message !== "") root.wakeTries = 0 }
    }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        WlSessionLockSurface {
            color: "black"

            LoginSurface {
                id: surface
                anchors.fill: parent
                wallpaper: Settings.wallpaper ? Wallpapers.fileUrl(Settings.wallpaper) : ""
                avatar: Profile.avatarUrl
                username: Profile.username
                use24h: Settings.use24h
                accent: Theme.primary
                fontFamily: Fonts.lockFamily
                clockStyle: Settings.lockClockStyle
                clockPosition: Settings.lockClockPosition
                loginPosition: Settings.lockLoginPosition
                busy: root.busy
                busyText: "Unlocking"
                message: root.message
                messageIsError: root.messageIsError
                fingerprintHint: root.fingerprintHint
                onSubmitted: (pw) => root.tryPassword(pw)
                onFingerprintRequested: root.retryFingerprint()

                MenuButton {
                    icon: "\uf011" // power off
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

                Connections {
                    target: root
                    function onResetInputs() { surface.clearPassword(); surface.focusPassword(); }
                }
                Component.onCompleted: forceActiveFocus()
            }
        }
    }
}
