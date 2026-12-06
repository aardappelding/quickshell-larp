import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

BarPopup {
    name: "settings"
    popupWidth: 420
    popupHeight: 540

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10

        Text { text: "Settings"; color: Theme.onSurfaceColor; font.family: "Fira Code"; font.bold: true; font.pointSize: 14 }

        Repeater {
            model: [
                { label: "Show CPU", key: "showCpu" },
                { label: "Show temperature", key: "showTemp" },
                { label: "Show memory", key: "showMemory" },
                { label: "Show media in bar", key: "showMedia" },
                { label: "Show battery", key: "showBattery" },
                { label: "Show date", key: "showDate" },
                { label: "24-hour clock", key: "use24h" }
            ]
            SettingRow {
                required property var modelData
                label: modelData.label
                ToggleSwitch {
                    checked: Settings[modelData.key]
                    onToggled: Settings[modelData.key] = !Settings[modelData.key]
                }
            }
        }

        SettingRow {
            label: "Workspaces"
            Pill { text: "-"; onClicked: Settings.workspaceCount = Math.max(1, Settings.workspaceCount - 1) }
            Text { text: Settings.workspaceCount; color: Theme.onSurfaceColor; font.family: "Fira Code" }
            Pill { text: "+"; onClicked: Settings.workspaceCount = Math.min(10, Settings.workspaceCount + 1) }
        }

        SettingRow {
            label: "Wallpaper mode"
            Pill {
                text: Settings.wallpaperMode
                onClicked: {
                    const modes = ["fill", "fit", "stretch", "center"];
                    Settings.wallpaperMode = modes[(modes.indexOf(Settings.wallpaperMode) + 1) % modes.length];
                    Wallpapers.apply();
                }
            }
        }

        SettingRow {
            label: "Theme: " + Settings.themeName
            Pill { text: "Change"; onClicked: Popups.toggle("themeswitcher") }
        }

        Item { Layout.fillHeight: true }
    }
}
