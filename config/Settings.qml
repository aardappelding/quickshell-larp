pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Saved to Quickshell's state directory, so changes survive restarts.
Singleton {
    property alias themeName: data.themeName
    property alias wallpaper: data.wallpaper
    property alias wallpaperDir: data.wallpaperDir
    property alias wallpaperMode: data.wallpaperMode
    property alias wallpaperPalette: data.wallpaperPalette
    property alias showCpu: data.showCpu
    property alias showTemp: data.showTemp
    property alias showMemory: data.showMemory
    property alias showMedia: data.showMedia
    property alias showBattery: data.showBattery
    property alias showDate: data.showDate
    property alias use24h: data.use24h
    property alias workspaceCount: data.workspaceCount
    property alias barStyle: data.barStyle
    property alias notifEnabled: data.notifEnabled
    property alias notifDnd: data.notifDnd
    property alias notifPosition: data.notifPosition
    property alias avatarVersion: data.avatarVersion
    property alias notifMuted: data.notifMuted
    property alias notifApps: data.notifApps
    property alias rounding: data.rounding
    property alias panelOpacity: data.panelOpacity
    property alias outerMargin: data.outerMargin
    property alias spacing: data.spacing
    property alias animations: data.animations
    property alias animSpeed: data.animSpeed
    property alias shortcuts: data.shortcuts
    property alias lockClockStyle: data.lockClockStyle
    property alias lockClockPosition: data.lockClockPosition
    property alias lockLoginPosition: data.lockLoginPosition
    property alias lockOnSleep: data.lockOnSleep
    property alias lockIdleMinutes: data.lockIdleMinutes
    property alias launcherPins: data.launcherPins
    property alias dynamicIsland: data.dynamicIsland
    property alias launcherUsage: data.launcherUsage
    property alias emojiRecent: data.emojiRecent
    property alias inputs: data.inputs

    FileView {
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: data
            property string themeName: "Ocean"
            property string wallpaper: ""
            property string wallpaperDir: Quickshell.env("HOME") + "/bg"
            property string wallpaperMode: "fill"
            property var wallpaperPalette: null
            property bool showCpu: true
            property bool showTemp: true
            property bool showMemory: true
            property bool showMedia: true
            property bool showBattery: true
            property bool showDate: true
            property bool use24h: true
            property int workspaceCount: 5
            // "pills", "segments" or "solid"
            property string barStyle: "pills"
            property bool notifEnabled: true
            property bool notifDnd: false
            property string notifPosition: "top-right"
            // Bumped when the profile picture changes, so images reload it.
            property int avatarVersion: 0
            // Apps whose notifications are dropped, and every app seen so far.
            property var notifMuted: []
            property var notifApps: []
            // Appearance: corner rounding (1 = default), opacity of panels,
            // gap between the bar and the screen edges, spacing scale, motion.
            property real rounding: 1.0
            property real panelOpacity: 1.0
            property int outerMargin: 10
            property real spacing: 1.0
            property bool animations: true
            property real animSpeed: 1.0
            // Keyboard shortcuts changed in Settings: { action id: "Mod4+Shift+n" }
            property var shortcuts: ({})
            // Lock screen: clock "large", "stacked", "analog" or "minimal";
            // clock position "left", "center", "top" or "bottom";
            // login box position "left", "center" or "right".
            property string lockClockStyle: "large"
            property string lockClockPosition: "left"
            property string lockLoginPosition: "left"
            // Lock before sleeping, and after this many minutes without input (0 = never).
            property bool lockOnSleep: true
            property int lockIdleMinutes: 10
            // App launcher: pinned app ids (in order) and how often each app was opened.
            property var launcherPins: []
            // Popups grow out of the bar item that opened them.
            property bool dynamicIsland: true
            property var launcherUsage: ({})
            // Emoji tab: the last ones copied, newest first.
            property var emojiRecent: []
            // Mouse, touchpad, keyboard and cursor changed in Settings:
            // { touchpad: { natural_scroll: "enabled", ... }, pointer, keyboard, cursor: { theme, size } }
            property var inputs: ({})
        }
    }
}
