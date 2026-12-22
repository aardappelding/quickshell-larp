import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Page {
    title: "Bar"
    subtitle: "Choose what the top bar shows."

    SettingsCard {
        title: "Style"

        SettingsItem {
            title: "Bar style"
            description: "Pills float apart, segments and solid touch the screen edges."
            SegmentedControl {
                Layout.preferredWidth: 300
                model: [
                    { key: "pills", label: "Pills" },
                    { key: "segments", label: "Segments" },
                    { key: "solid", label: "Solid" }
                ]
                currentKey: Settings.barStyle
                onSelected: key => Settings.barStyle = key
            }
        }
    }

    SettingsCard {
        title: "Modules"

        Repeater {
            model: [
                { title: "CPU usage", description: "Show processor load.", key: "showCpu" },
                { title: "Temperature", description: "Show CPU temperature.", key: "showTemp" },
                { title: "Memory", description: "Show RAM usage.", key: "showMemory" },
                { title: "Media", description: "Show what is playing.", key: "showMedia" },
                { title: "Battery", description: "Show battery level.", key: "showBattery" }
            ]
            SettingsItem {
                required property var modelData
                title: modelData.title
                description: modelData.description
                ToggleSwitch {
                    checked: Settings[modelData.key]
                    onToggled: Settings[modelData.key] = !Settings[modelData.key]
                }
            }
        }
    }

    SettingsCard {
        title: "Clock"

        SettingsItem {
            title: "Show date"
            description: "Show the date next to the time."
            ToggleSwitch { checked: Settings.showDate; onToggled: Settings.showDate = !Settings.showDate }
        }
        SettingsItem {
            title: "Time format"
            description: "Also used on the lock and login screen."
            SegmentedControl {
                Layout.preferredWidth: 240
                model: [{ key: "12", label: "12-hour" }, { key: "24", label: "24-hour" }]
                currentKey: Settings.use24h ? "24" : "12"
                onSelected: key => Settings.use24h = key === "24"
            }
        }
    }

    SettingsCard {
        title: "Workspaces"

        SettingsItem {
            title: "Number of workspaces"
            description: "How many workspace buttons the bar shows."
            Pill { text: "-"; onClicked: Settings.workspaceCount = Math.max(1, Settings.workspaceCount - 1) }
            Text {
                Layout.preferredWidth: 24
                horizontalAlignment: Text.AlignHCenter
                text: Settings.workspaceCount
                color: Theme.onSurfaceColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 11 * Fonts.scale
            }
            Pill { text: "+"; onClicked: Settings.workspaceCount = Math.min(10, Settings.workspaceCount + 1) }
        }
    }
}
