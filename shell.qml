import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.popups
import qs.services

ShellRoot {
    Bar { id: topBar }

    CalendarPopup { bar: topBar }
    QuickSettingsPopup { bar: topBar }
    MediaPlayerPopup { bar: topBar }
    ThemeSwitcherPopup { bar: topBar }
    SettingsPopup { bar: topBar }
    PowerConfirm { bar: topBar }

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
        function toggle(): void { Popups.toggle("themeswitcher") }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void { Popups.toggle("settings") }
    }
    IpcHandler {
        target: "power"
        function reboot(): void { Popups.askPower("reboot") }
        function poweroff(): void { Popups.askPower("poweroff") }
    }
}
