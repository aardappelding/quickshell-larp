pragma Singleton
import QtQuick
import Quickshell

// Only one popup is open at a time.
Singleton {
    property string current: ""
    // x of the pill the popup grows from (-1 = no pill, e.g. opened by keybind)
    property real originX: -1
    // Bar item the open popup belongs to (null = none), used by the dynamic island
    // animation to grow the popup out of it. Bar items register themselves below,
    // so popups opened by a keybind still know where they live.
    property var originItem: null
    property var pills: ({})
    // Item each popup hangs from in the pills bar (e.g. the whole clock + bell pill).
    property var attachItems: ({})
    // Segment bar: the three segments' visible x ranges, published by the bar.
    property var segments: [{ x0: 0, x1: 0 }, { x0: 0, x1: 0 }, { x0: 0, x1: 0 }]
    // Dynamic islands that are out (popups/Island.qml); the bar draws them.
    property var islands: []
    // Every island, open or not: the bar keeps one shape for each, so opening
    // or switching popups never rebuilds them (which flickered).
    property var allIslands: []
    // Where an island joins a bar item: { mode, item, segment, squareL, squareR,
    // ext0, ext1, x0, x1 }, so the item can square its corners, stretch to the
    // popup and leave its border open along the seam.
    function attachFor(mode, item, segment) {
        const i = islands.find(i => i.mode === mode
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
        p[name] = item;
        pills = p;
        const a = Object.assign({}, attachItems);
        a[name] = attachTo || item;
        attachItems = a;
    }
    // Popups whose own bar item can be hidden (the media pill when nothing
    // plays) grow out of this one instead.
    readonly property var fallbacks: ({ mediaplayer: "quicksettings" })
    function show(name, from) {
        let item = from || pills[name] || null;
        if ((!item || !item.visible) && fallbacks[name]) item = pills[fallbacks[name]] || null;
        originItem = item && item.visible ? item : null;
        originX = originItem ? originItem.mapToItem(null, originItem.width / 2, 0).x : -1;
        current = name;
    }
    function toggle(name, from) {
        if (current === name) { current = ""; return; }
        show(name, from);
    }
    // Where a bar item is, in screen coordinates (the bar sits at the top left).
    function rectOf(item) {
        const p = item.mapToItem(null, 0, 0);
        return Qt.rect(p.x, p.y, item.width, item.height);
    }
    function close() { current = "" }
    function openSettings(page) {
        if (page) settingsPage = page;
        current = "settings";
    }
    function searchSettings(text) {
        settingsSearch = text;
        current = "settings";
    }
    function toggleSettings(page) {
        if (current === "settings" && (!page || page === settingsPage)) { current = ""; return; }
        openSettings(page);
    }
    function askPower(action) { powerAction = action; current = "power"; }
}
