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
    margins.top: bar.height
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: shown || win.opacity > 0
    color: "transparent"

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
        radius: 22
        color: Theme.surface
        border.width: 2
        border.color: Theme.surfaceContainer
        clip: true

        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.95
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent } // clicks inside don't close

        focus: root.shown
        Keys.onEscapePressed: Popups.close()

        // ---- Sidebar ----
        Rectangle {
            id: sidebar
            width: 300
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: 2 }
            topLeftRadius: win.radius - 2; bottomLeftRadius: win.radius - 2
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.55)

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
                        font.family: "Red Hat Display"; font.pointSize: 20; font.weight: Font.DemiBold
                    }
                    Rectangle {
                        width: 38; height: 38; radius: 19
                        color: closeArea.containsMouse ? Theme.danger : Theme.surfaceContainer
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeArea.containsMouse ? Theme.surface : Theme.onSurfaceColor
                            font.pointSize: 11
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
                    NavItem { page: "wallpaper"; icon: "󰋩"; label: "Wallpaper & Theme" }
                    NavItem { page: "notifications"; icon: "󰍪"; label: "Notifications" }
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
            Component { id: profilePage; ProfilePage {} }
            Component { id: aboutPage; AboutPage {} }
        }
    }
}
