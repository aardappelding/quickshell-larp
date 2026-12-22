pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The user's name and profile picture (~/.face), and keeping the greeter's
// copy of the wallpaper / picture in /var/lib/qs-greeter up to date.
Singleton {
    id: root

    readonly property string username: Quickshell.env("USER") || "user"
    readonly property string facePath: Quickshell.env("HOME") + "/.face"
    readonly property string avatarUrl: "file://" + facePath + "?v=" + Settings.avatarVersion
    property string error: ""

    // Opens a file chooser and uses the picked image as profile picture.
    function choose() {
        FilePicker.pick("Choose a profile picture", ["Images | *.png *.jpg *.jpeg *.webp *.PNG *.JPG *.JPEG"], p => setAvatar(p));
    }
    function setAvatar(path) {
        error = "";
        cropper.command = ["sh", Quickshell.shellPath("scripts/avatar.sh"), path];
        cropper.running = true;
    }

    function syncGreeter() { syncDebounce.restart() }

    Process {
        id: cropper
        stderr: StdioCollector { id: cropErr }
        onExited: (code) => {
            if (code !== 0) { root.error = "Could not use that image: " + cropErr.text.trim(); return; }
            Settings.avatarVersion++;
            root.syncGreeter();
        }
    }

    Timer {
        id: syncDebounce
        interval: 500
        onTriggered: {
            sync.command = ["sh", Quickshell.shellPath("scripts/greeter-sync.sh"),
                            Settings.wallpaper, Settings.use24h ? "true" : "false", String(Theme.primary),
                            Settings.lockClockStyle, Settings.lockClockPosition, Settings.lockLoginPosition,
                            Fonts.lockFamily];
            if (!sync.running) sync.running = true;
        }
    }
    Process { id: sync }

    Connections {
        target: Settings
        function onWallpaperChanged() { root.syncGreeter() }
        function onUse24hChanged() { root.syncGreeter() }
        function onThemeNameChanged() { root.syncGreeter() }
        function onWallpaperPaletteChanged() { root.syncGreeter() }
        function onLockClockStyleChanged() { root.syncGreeter() }
        function onLockClockPositionChanged() { root.syncGreeter() }
        function onLockLoginPositionChanged() { root.syncGreeter() }
    }
    Connections {
        target: Fonts
        function onLockFamilyChanged() { root.syncGreeter() }
    }
    // Also re-sync now and then, e.g. right after greeter/install.sh created the folder.
    Timer { interval: 300000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.syncGreeter() }
}
