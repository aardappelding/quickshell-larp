pragma Singleton
import QtQuick
import Quickshell
import Quickshell.I3

// Only one popup is open at a time, on one screen.
// Every screen has its own bar and popups. A popup opens on the screen of the
// bar item that was clicked, or (for keybinds) on the screen you work on.
Singleton {
    id: root
    property string current: ""
    // Screen the open popup is on (its name, e.g. "eDP-1").
    property string screenName: ""

    // The bars, one per screen (they add themselves).
    property var bars: []
    // The screen sway has focused, or the first one.
    readonly property string focusedScreen: I3.focusedMonitor ? I3.focusedMonitor.name
        : (bars.length && bars[0].screen ? bars[0].screen.name : "")
    readonly property var focusedBar: barFor(focusedScreen) || bars[0] || null
    function barFor(name) { return bars.find(b => b.screen && b.screen.name === name) || null; }
    // The bar an item sits in.
    function barOf(item) {
        for (let p = item; p; p = p.parent) {
            const b = bars.find(b => b.contentItem === p);
            if (b) return b;
        }
        return null;
    }
    function screenOf(item) {
        const b = item ? barOf(item) : null;
        return b && b.screen ? b.screen.name : "";
    }
    // x of the pill the popup grows from (-1 = no pill, e.g. opened by keybind)
    property real originX: -1
    // Bar item the open popup belongs to (null = none), used by the dynamic island
    // animation to grow the popup out of it. Bar items register themselves below,
    // so popups opened by a keybind still know where they live.
    property var originItem: null
    // name -> [{ item, attach }]: the bar item each popup grows from, on every
    // screen, and the item it hangs from in the pills bar (e.g. the whole clock + bell pill).
    property var pills: ({})
    // Dynamic islands that are out (popups/Island.qml); the bar draws them.
    property var islands: []
    // Every island, open or not: the bar keeps one shape for each, so opening
    // or switching popups never rebuilds them (which flickered).
    property var allIslands: []
    // Where an island joins a bar item: { mode, item, segment, squareL, squareR,
    // ext0, ext1, x0, x1 }, so the item can square its corners, stretch to the
    // popup and leave its border open along the seam.
    function attachFor(mode, item, segment, bar) {
        const i = islands.find(i => i.mode === mode
            && (!bar || i.bar === bar)
            && (mode !== "pills" || i.attachItem === item)
            && (mode !== "segments" || i.segment === segment));
        return i ? i.attachInfo : null;
    }
    // "reboot" or "poweroff" while the power confirmation is open
    property string powerAction: ""
    // Page shown in the settings window
    property string settingsPage: "network"
    // Title of a setting to scroll to and flash after a search ("" for none)
    property string settingsFocus: ""
    // Text to put in the settings search box when it opens (from IPC)
    property string settingsSearch: ""

    function register(name, item, attachTo) {
        const p = Object.assign({}, pills);
        p[name] = (p[name] || []).concat([{ item: item, attach: attachTo || item }]);
        pills = p;
    }
    function unregister(item) {
        const p = {};
        for (const k in pills) p[k] = pills[k].filter(e => e.item !== item);
        pills = p;
    }
    // A popup's bar item on a screen.
    function pillFor(name, screen) {
        const e = (pills[name] || []).find(e => screenOf(e.item) === screen);
        return e ? e.item : null;
    }
    // What a popup grown from `item` hangs from.
    function attachOf(name, item) {
        const e = (pills[name] || []).find(e => e.item === item);
        return e ? e.attach : item;
    }
    // Popups whose own bar item can be hidden (the media pill when nothing
    // plays) grow out of this one instead.
    readonly property var fallbacks: ({ mediaplayer: "quicksettings" })
    function show(name, from) {
        const scr = (from && screenOf(from)) || focusedScreen;
        let item = from || pillFor(name, scr);
        if ((!item || !item.visible) && fallbacks[name]) item = pillFor(fallbacks[name], scr);
        screenName = scr;
        originItem = item && item.visible ? item : null;
        originX = originItem ? originItem.mapToItem(null, originItem.width / 2, 0).x : -1;
        current = name;
    }
    function toggle(name, from) {
        // Open on another screen: move it there instead of closing.
        const scr = (from && screenOf(from)) || focusedScreen;
        if (current === name && screenName === scr) { current = ""; return; }
        show(name, from);
    }
    // Where a bar item is, in screen coordinates (the bar sits at the top left).
    function rectOf(item) {
        const p = item.mapToItem(null, 0, 0);
        return Qt.rect(p.x, p.y, item.width, item.height);
    }
    function close() { current = "" }
    // Popups without a bar item open on the screen you work on.
    function open(name) {
        if (current !== name) screenName = focusedScreen;
        originItem = null;
        originX = -1;
        current = name;
    }
    function openSettings(page) {
        if (page === "vpn") { page = "network"; settingsFocus = "VPN connections"; } // a tab of Network
        if (page) settingsPage = page;
        open("settings");
    }
    function searchSettings(text) {
        settingsSearch = text;
        open("settings");
    }
    function toggleSettings(page) {
        if (current === "settings" && screenName === focusedScreen && (!page || page === settingsPage)) { current = ""; return; }
        if (current === "settings" && screenName !== focusedScreen) current = "";
        openSettings(page);
    }
    function askPower(action) { powerAction = action; open("power"); }
    // Launcher tab to show when it opens ("apps", "windows", "clipboard" or "emoji").
    property string launcherTab: "apps"
}
