pragma Singleton
import QtQuick
import Quickshell

// Only one popup is open at a time.
Singleton {
    property string current: ""
    // x of the pill the popup grows from (-1 = no pill, e.g. opened by keybind)
    property real originX: -1
    // "reboot" or "poweroff" while the power confirmation is open
    property string powerAction: ""
    // Page shown in the settings window
    property string settingsPage: "network"

    function toggle(name, from) {
        if (current === name) { current = ""; return; }
        originX = from ? from.mapToItem(null, from.width / 2, 0).x : -1;
        current = name;
    }
    function close() { current = "" }
    function openSettings(page) {
        if (page) settingsPage = page;
        current = "settings";
    }
    function toggleSettings(page) {
        if (current === "settings" && (!page || page === settingsPage)) { current = ""; return; }
        openSettings(page);
    }
    function askPower(action) { powerAction = action; current = "power"; }
}
