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
Scope {
    id: root

    property bool locked: false
    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property string fingerprintHint: ""
    property string pendingPassword: ""
    property bool fingerprintUsable: true

    signal resetInputs()

    function lock() {
        if (locked) return;
        message = ""; busy = false; fingerprintUsable = true;
        Popups.close();
        locked = true;
        startFingerprint();
    }
    function unlock() {
        fingerprint.abort();
        password.abort();
        fingerprintHint = "";
        locked = false;
        resetInputs();
    }
    readonly property string enterHint: "Press Enter to use your fingerprint"
    // Empty Enter: start listening for a finger again (after a timeout or error).
    function retryFingerprint() {
        if (!locked) return;
        fingerprintUsable = true;
        message = "";
        if (fingerprint.active) { fingerprintHint = "Touch the fingerprint reader"; return; }
        fingerprintHint = "Touch the fingerprint reader";
        fingerprint.start();
    }
    function startFingerprint() {
        if (!locked || !fingerprintUsable || fingerprint.active) return;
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
        onMessageChanged: if (message !== "") root.fingerprintHint = message
        onCompleted: (result) => {
            if (result === PamResult.Success) { root.unlock(); return; }
            if (result === PamResult.Error) {
                // Timed out, or no reader / no enrolled finger: stop listening.
                // An empty Enter starts it again.
                root.fingerprintUsable = false;
                root.fingerprintHint = Fingerprint.fingers.length > 0 ? root.enterHint : "";
                return;
            }
            root.fingerprintHint = "Not recognised, try again";
            retry.restart();
        }
        onError: { root.fingerprintUsable = false; root.fingerprintHint = Fingerprint.fingers.length > 0 ? root.enterHint : ""; }
    }
    Timer { id: retry; interval: 800; onTriggered: root.startFingerprint() }

    WlSessionLock {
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
