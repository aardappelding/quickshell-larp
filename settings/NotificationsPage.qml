import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    title: "Notifications"
    subtitle: "Adjust notification settings."

    SettingsCard {
        title: "Notifications"

        SettingsItem {
            title: "Enabled"
            description: "Enable or disable the built-in notification daemon."
            ToggleSwitch { checked: Settings.notifEnabled; onToggled: Settings.notifEnabled = !Settings.notifEnabled }
        }
        SettingsItem {
            title: "Do not disturb"
            description: "Hide popups. Critical notifications still show."
            ToggleSwitch { checked: Settings.notifDnd; onToggled: Settings.notifDnd = !Settings.notifDnd }
        }
        SettingsItem {
            title: "Position"
            description: "Select where notifications are shown."
            Dropdown {
                model: [
                    { key: "top-left", label: "Top left" },
                    { key: "top", label: "Top" },
                    { key: "top-right", label: "Top right" },
                    { key: "bottom-left", label: "Bottom left" },
                    { key: "bottom", label: "Bottom" },
                    { key: "bottom-right", label: "Bottom right" }
                ]
                currentKey: Settings.notifPosition
                onSelected: (key) => Settings.notifPosition = key
            }
        }
        SettingsItem {
            title: "Test notifications"
            description: "Send a test notification."
            Pill {
                icon: "󰍪"
                text: "Test notification"
                onClicked: Notifs.test()
            }
        }
    }
}
