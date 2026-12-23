import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.settings
import "../settings/SearchIndex.js" as SearchIndex

// Settings window centered on screen, with a sidebar of sections.
// Open with Popups.openSettings(page) or: qs ipc call settings open <page>
PanelWindow {
    id: root
    required property var bar

    readonly property bool opened: Popups.current === "settings" && bar.screen !== null && Popups.screenName === bar.screen.name
    // This window is above all others, so step aside while a file is being picked.
    readonly property bool shown: opened && !FilePicker.picking

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    margins.top: bar.barHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: shown || win.opacity > 0
    color: "transparent"

    onShownChanged: {
        if (shown) {
            searchField.text = Popups.settingsSearch;
            Popups.settingsSearch = "";
            searchField.focusInput();
        }
    }
    Connections {
        target: Popups
        function onSettingsSearchChanged() {
            if (Popups.settingsSearch !== "" && root.shown) { searchField.text = Popups.settingsSearch; Popups.settingsSearch = ""; }
        }
    }

    // ---- Search ----
    property string query: ""
    property int resultIndex: 0
    readonly property var results: SearchIndex.search(query, Shortcuts.actions)
    onQueryChanged: resultIndex = 0
    function openResult(i) {
        const r = results[i];
        if (!r) return;
        Popups.settingsPage = r.page;
        Popups.settingsFocus = r.isPage ? "" : r.title;
        searchField.text = "";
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

        // Same motion as the app launcher without the island: fade in while growing a little.
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: Style.d(160); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Style.d(220); easing.type: Easing.OutCubic } }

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

                // Search box
                TextField {
                    id: searchField
                    Layout.fillWidth: true
                    Layout.bottomMargin: 6
                    implicitHeight: 40
                    placeholder: "Search settings"
                    color: Theme.surfaceContainer
                    leftInset: 38
                    onTextChanged: root.query = text
                    onAccepted: root.openResult(root.resultIndex)
                    onKeyPressed: ev => {
                        if (ev.key === Qt.Key_Down) { root.resultIndex = Math.min(root.results.length - 1, root.resultIndex + 1); ev.accepted = true; }
                        else if (ev.key === Qt.Key_Up) { root.resultIndex = Math.max(0, root.resultIndex - 1); ev.accepted = true; }
                        else if (ev.key === Qt.Key_Escape) { if (text !== "") text = ""; else Popups.close(); ev.accepted = true; }
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        text: "\uf002"
                        color: Theme.primary
                        font.family: Fonts.iconFamily; font.pointSize: 10.5 * Fonts.scale
                    }
                }

                // Results while searching
                ListView {
                    id: resultList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.query.trim() !== ""
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.results
                    currentIndex: root.resultIndex
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Rectangle {
                        id: res
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.resultIndex
                        width: resultList.width
                        height: 50
                        radius: Style.r(14)
                        color: current ? Theme.primary : resArea.containsMouse ? Theme.surfaceHigh : "transparent"
                        Column {
                            anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            spacing: 1
                            Text {
                                width: parent.width
                                text: res.modelData.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: res.current ? Theme.onPrimaryColor : Theme.onSurfaceColor
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10.5 * Fonts.scale
                            }
                            Text {
                                width: parent.width
                                text: res.modelData.isPage ? "Page" : res.modelData.pageName
                                elide: Text.ElideRight
                                color: res.current ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                                opacity: 0.8
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                            }
                        }
                        MouseArea {
                            id: resArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openResult(res.index)
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 16
                        visible: root.results.length === 0
                        text: "No settings found"
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                    }
                }

                // The pages; scrolls when the window is too short for all of them.
                Flickable {
                visible: !resultList.visible
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: nav.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                id: nav
                width: parent.width
                spacing: 4

                NavHeader { text: "System" }
                Column {
                    Layout.fillWidth: true
                    spacing: 4
                    NavItem { page: "network"; icon: ""; label: "Network" }
                    NavItem { page: "bluetooth"; icon: ""; label: "Bluetooth" }
                    NavItem { page: "audio"; icon: ""; label: "Audio" }
                    NavItem { page: "screen"; icon: "󰍹"; label: "Screen" }
                    NavItem { page: "mouse"; icon: "󰍽"; label: "Mouse & touchpad" }
                    NavItem { page: "keyboard"; icon: "󰥻"; label: "Keyboard" }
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
                }
                }
            }
        }

        // ---- Pages ----
        Item {
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right; left: sidebar.right; margins: 2 }

            Loader {
                id: pageLoader
                anchors.fill: parent
                active: root.opened || win.opacity > 0
                sourceComponent: {
                    switch (Popups.settingsPage) {
                    case "bluetooth": return bluetoothPage;
                    case "audio": return audioPage;
                    case "screen": return screenPage;
                    case "mouse": return mousePage;
                    case "keyboard": return keyboardPage;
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
            Component { id: screenPage; ScreenPage {} }
            Component { id: mousePage; MousePage {} }
            Component { id: keyboardPage; KeyboardPage {} }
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
