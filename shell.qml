//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.config
import qs.lockscreen
import qs.popups
import qs.services

ShellRoot {
    // Start the profile service so the greeter copy stays in sync.
    // Shortcuts, inputs: put what was changed in Settings back in place in sway.
    // Displays: hand workspaces to the monitors from left to right.
    Component.onCompleted: { Profile.syncGreeter(); Shortcuts.loaded; Inputs.devices; Displays.loaded; }

    Bar { id: topBar }

    CalendarPopup { bar: topBar }
    QuickSettingsPopup { bar: topBar }
    MediaPlayerPopup { bar: topBar }
    SettingsWindow { bar: topBar }
    NotificationPopups { bar: topBar }
    NotificationCenter { bar: topBar }
    Lock {}
    PowerConfirm { bar: topBar }
    PolkitDialog { bar: topBar }
    Launcher { id: launcher; bar: topBar }

    // App launcher: qs ipc call launcher toggle | open <apps|windows|clipboard>
    IpcHandler {
        target: "launcher"
        function toggle(): void { Popups.current === "launcher" ? Popups.close() : launcher.open("apps") }
        function open(tab: string): void { launcher.open(tab) }
    }

    // --- Keybind entry points: qs ipc call <target> <function> ---
    IpcHandler {
        target: "calendar"
        function toggle(): void { Popups.toggle("calendar") }
    }
    IpcHandler {
        target: "quicksettings"
        function toggle(): void { Popups.toggle("quicksettings") }
        function toggleBluetooth(): void { SystemState.toggleBluetooth() }
        function toggleWifi(): void { SystemState.toggleWifi() }
    }
    IpcHandler {
        target: "mediaplayer"
        function toggle(): void { Popups.toggle("mediaplayer") }
        function playPause(): void { Media.playPause() }
        function next(): void { Media.next() }
        function previous(): void { Media.previous() }
    }
    IpcHandler {
        target: "themeswitcher"
        function toggle(): void { Popups.toggleSettings("wallpaper") }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { Popups.toggleSettings() }
        function open(page: string): void { Popups.openSettings(page) }
        function search(text: string): void { Popups.searchSettings(text) }
    }
    IpcHandler {
        target: "notifications"
        function toggle(): void { Popups.toggle("notifications") }
        function toggleDnd(): void { Settings.notifDnd = !Settings.notifDnd }
        function clear(): void { Notifs.clearAll() }
    }
    IpcHandler {
        target: "power"
        function reboot(): void { Popups.askPower("reboot") }
        function poweroff(): void { Popups.askPower("poweroff") }
    }
}
