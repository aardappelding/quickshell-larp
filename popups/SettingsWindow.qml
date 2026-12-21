import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.settings

// Settings window centered on screen, with a sidebar of sections.
// Open with Popups.openSettings(page) or: qs ipc call settings open <page>
PanelWindow {
    id: root
    required property var bar

    readonly property bool shown: Popups.current === "settings"

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: bar.barHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: shown || win.px > 0
    color: "transparent"

    // Same motion as the bar popups, but growing out of the middle of the screen:
    // it spreads sideways first, then stretches up and down.
    onShownChanged: {
        if (shown) { closeAnim.stop(); openAnim.restart(); }
        else { openAnim.stop(); closeAnim.restart(); }
    }
    ParallelAnimation {
        id: openAnim
        NumberAnimation { target: win; property: "px"; to: 1; duration: Style.d(300); easing.type: Easing.OutCubic }
        NumberAnimation { target: win; property: "py"; to: 1; duration: Style.d(420); easing.type: Easing.OutBack; easing.overshoot: 0.5 }
    }
    ParallelAnimation {
        id: closeAnim
        NumberAnimation { target: win; property: "px"; to: 0; duration: Style.d(180); easing.type: Easing.InCubic }
        NumberAnimation { target: win; property: "py"; to: 0; duration: Style.d(210); easing.type: Easing.InCubic }
    }

    // Click outside closes.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Popups.close()
    }

    Rectangle {
        id: win
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -root.margins.top / 2
        width: Math.min(1100, parent.width - 80)
        height: Math.min(780, parent.height - 60)
        radius: Style.r(22)
        color: Style.panel(Theme.surface)
        border.width: 2
        border.color: Theme.outline
        clip: true

        property real px: 0
        property real py: 0
        transform: Scale {
            origin.x: win.width / 2
            origin.y: win.height / 2
            xScale: 0.12 + 0.88 * win.px
            yScale: 0.08 + 0.92 * win.py
        }
        opacity: Math.min(1, win.px * 4)

        // Covers the content until the window has mostly opened, like the popups.
        Rectangle {
            z: 100
            anchors.fill: parent
            radius: win.radius
            color: Theme.surface
            opacity: 1 - Math.max(0, Math.min(1, (win.py - 0.45) * 2.2))
            visible: opacity > 0
        }

        MouseArea { anchors.fill: parent } // clicks inside don't close

        focus: root.shown
        Keys.onEscapePressed: Popups.close()

        // ---- Sidebar ----
        Rectangle {
            id: sidebar
            width: 300
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 2 }
            topLeftRadius: Math.max(0, win.radius - 2); bottomLeftRadius: Math.max(0, win.radius - 2)
            color: Style.panel(Theme.surfaceDim)

            ColumnLayout {
                anchors { fill: parent; margins: 24; topMargin: 28 }
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    Text {
                        Layout.fillWidth: true
                        leftPadding: 6
                        text: "Settings"
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.pointSize: 20 * Fonts.scale; font.weight: Fonts.boldWeight
                    }
                    Rectangle {
                        width: 38; height: 38; radius: 19
                        color: closeArea.containsMouse ? Theme.danger : Theme.surfaceHigh
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeArea.containsMouse ? Theme.surface : Theme.onSurfaceColor
                            font.pointSize: 11 * Fonts.scale
                        }
                        MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; onClicked: Popups.close() }
                    }
                }

                NavHeader { text: "System" }
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    NavItem { page: "network"; icon: ""; label: "Network" }
                    NavItem { page: "bluetooth"; icon: ""; label: "Bluetooth" }
                    NavItem { page: "audio"; icon: ""; label: "Audio" }
                }

                NavHeader { text: "Customization" }
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    NavItem { page: "bar"; icon: "󰣆"; label: "Bar" }
                    NavItem { page: "appearance"; icon: "󰏘"; label: "Appearance" }
                    NavItem { page: "wallpaper"; icon: "󰋩"; label: "Wallpaper & Theme" }
                    NavItem { page: "notifications"; icon: "󰍪"; label: "Notifications" }
                    NavItem { page: "lock"; icon: "󰌾"; label: "Lock screen" }
                    NavItem { page: "shortcuts"; icon: "󰌌"; label: "Shortcuts" }
                }

                NavHeader { text: "Account" }
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    NavItem { page: "profile"; icon: ""; label: "Profile" }
                }

                NavHeader { text: "About" }
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    NavItem { page: "about"; icon: "\uf05a"; label: "About" }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // ---- Pages ----
        Item {
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right; left: sidebar.right; margins: 2 }

            Loader {
                id: pageLoader
                anchors.fill: parent
                active: root.shown || win.opacity > 0
                sourceComponent: {
                    switch (Popups.settingsPage) {
                    case "bluetooth": return bluetoothPage;
                    case "audio": return audioPage;
                    case "bar": return barPage;
                    case "wallpaper": return wallpaperPage;
                    case "notifications": return notificationsPage;
                    case "appearance": return appearancePage;
                    case "lock": return lockPage;
                    case "shortcuts": return shortcutsPage;
                    case "profile": return profilePage;
                    case "about": return aboutPage;
                    default: return networkPage;
                    }
                }
            }
            Component { id: networkPage; NetworkPage {} }
            Component { id: bluetoothPage; BluetoothPage {} }
            Component { id: audioPage; AudioPage {} }
            Component { id: barPage; BarPage {} }
            Component { id: wallpaperPage; WallpaperPage {} }
            Component { id: notificationsPage; NotificationsPage {} }
            Component { id: appearancePage; AppearancePage {} }
            Component { id: lockPage; LockPage {} }
            Component { id: shortcutsPage; ShortcutsPage {} }
            Component { id: profilePage; ProfilePage {} }
            Component { id: aboutPage; AboutPage {} }
        }
    }
}
