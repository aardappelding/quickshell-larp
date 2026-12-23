import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.lockscreen
import qs.services
import qs.widgets

Page {
    id: page
    title: "Lock screen"
    subtitle: "Clock and login layout. The login screen (greetd) follows these too."

    // Small live previews: the clock screen and the login area.
    SettingsCard {
        title: "Preview"

        RowLayout {
            id: previews
            Layout.fillWidth: true
            spacing: 14
            // The card spans the page minus the page and card margins.
            readonly property real shotWidth: Math.floor((page.width - 60 - 32 - spacing) / 2)
            readonly property real shotScale: shotWidth / Math.max(1, (Quickshell.screens[0] ? Quickshell.screens[0].width : 1920))

            Repeater {
                model: [false, true]
                ColumnLayout {
                    required property bool modelData
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: previews.shotWidth
                        Layout.preferredHeight: surface.height * previews.shotScale
                        radius: Style.r(10)
                        color: "black"
                        clip: true
                        LoginSurface {
                            id: surface
                            enabled: false
                            focus: false
                            width: (Quickshell.screens[0] ? Quickshell.screens[0].width : 1920)
                            height: (Quickshell.screens[0] ? Quickshell.screens[0].height : 1080)
                            scale: previews.shotScale
                            transformOrigin: Item.TopLeft
                            loginShown: parent.parent.modelData
                            wallpaper: Settings.wallpaper ? Wallpapers.fileUrl(Settings.wallpaper) : ""
                            avatar: Profile.avatarUrl
                            username: Profile.username
                            use24h: Settings.use24h
                            accent: Theme.primary
                            fontFamily: Fonts.lockFamily
                            clockStyle: Settings.lockClockStyle
                            clockPosition: Settings.lockClockPosition
                            loginPosition: Settings.lockLoginPosition
                            MenuButton { icon: "\uf011" }
                            MenuButton { icon: "󰜉" }
                            MenuButton { icon: "󰒲" }
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: parent.modelData ? "Login" : "Clock"
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                    }
                }
            }
        }
    }

    SettingsCard {
        title: "Automatic lock"

        SettingsItem {
            title: "Lock before sleep"
            description: "Also when you close the lid."
            ToggleSwitch { checked: Settings.lockOnSleep; onToggled: Settings.lockOnSleep = !Settings.lockOnSleep }
        }
        SettingsItem {
            title: "Lock when idle"
            description: "After this long without mouse or keyboard, but not during a video."
            Dropdown {
                model: [{ key: "0", label: "Never" }, { key: "5", label: "5 minutes" }, { key: "10", label: "10 minutes" },
                        { key: "15", label: "15 minutes" }, { key: "30", label: "30 minutes" }]
                currentKey: String(Settings.lockIdleMinutes)
                onSelected: key => Settings.lockIdleMinutes = parseInt(key)
            }
        }
    }

    SettingsCard {
        title: "Clock"

        SettingsItem {
            title: "Clock style"
            description: "Shown before a key is pressed."
            SegmentedControl {
                Layout.preferredWidth: 360
                model: [
                    { key: "large", label: "Large" },
                    { key: "stacked", label: "Stacked" },
                    { key: "analog", label: "Analog" },
                    { key: "minimal", label: "Minimal" }
                ]
                currentKey: Settings.lockClockStyle
                onSelected: key => Settings.lockClockStyle = key
            }
        }
        SettingsItem {
            title: "Clock position"
            SegmentedControl {
                Layout.preferredWidth: 360
                model: [
                    { key: "left", label: "Left" },
                    { key: "center", label: "Center" },
                    { key: "top", label: "Top" },
                    { key: "bottom", label: "Bottom" }
                ]
                currentKey: Settings.lockClockPosition
                onSelected: key => Settings.lockClockPosition = key
            }
        }
        SettingsItem {
            title: "Time format"
            description: "Also used by the bar and the login screen."
            SegmentedControl {
                Layout.preferredWidth: 240
                model: [{ key: "12", label: "12-hour" }, { key: "24", label: "24-hour" }]
                currentKey: Settings.use24h ? "24" : "12"
                onSelected: key => Settings.use24h = key === "24"
            }
        }
    }

    SettingsCard {
        title: "Login"

        SettingsItem {
            title: "Login position"
            description: "Where the picture and password field appear."
            SegmentedControl {
                Layout.preferredWidth: 270
                model: [
                    { key: "left", label: "Left" },
                    { key: "center", label: "Center" },
                    { key: "right", label: "Right" }
                ]
                currentKey: Settings.lockLoginPosition
                onSelected: key => Settings.lockLoginPosition = key
            }
        }
        SettingsItem {
            title: "Font"
            description: "Also set in Appearance."
            Dropdown {
                model: Fonts.installed.map(f => ({ key: f, label: f }))
                previewFonts: true
                maxTextWidth: 200
                currentKey: Fonts.lockFamily
                onSelected: key => Fonts.set("lockFamily", key)
            }
        }
        SettingsItem {
            title: "Try it"
            description: "Lock the screen now."
            Pill { icon: "\uf023"; text: "Lock"; onClicked: Quickshell.execDetached(["qs", "ipc", "call", "lock", "lock"]) }
        }
    }
}
