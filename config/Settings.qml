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
        }
    }
}
