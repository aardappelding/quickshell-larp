import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.widgets

Page {
    title: "Profile"
    subtitle: "Your picture on the lock and login screen."

    SettingsCard {
        title: "Profile picture"

        RowLayout {
            Layout.fillWidth: true
            spacing: 24

            ClippingRectangle {
                implicitWidth: 120; implicitHeight: 120
                radius: 60
                color: Theme.surface
                border.width: 3
                border.color: Theme.primary
                Image {
                    id: face
                    anchors.fill: parent
                    source: Profile.avatarUrl
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 240; sourceSize.height: 240
                    cache: false
                }
                Text {
                    anchors.centerIn: parent
                    visible: face.status !== Image.Ready
                    text: Profile.username.charAt(0).toUpperCase()
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 32; font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: Profile.username
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 15; font.bold: true
                }
                Text {
                    Layout.fillWidth: true
                    text: "Saved as ~/.face (cropped to a square)."
                    color: Theme.onSurfaceVariantColor
                    wrapMode: Text.Wrap
                    font.family: "Fira Code"; font.pointSize: 9
                }
                Pill {
                    Layout.topMargin: 4
                    icon: ""
                    text: "Choose picture..."
                    onClicked: Profile.choose()
                }
                Text {
                    visible: Profile.error !== ""
                    Layout.fillWidth: true
                    text: Profile.error
                    color: Theme.danger
                    wrapMode: Text.Wrap
                    font.family: "Fira Code"; font.pointSize: 9
                }
            }
        }
    }

    SettingsCard {
        title: "Quick pick"

        Text {
            Layout.fillWidth: true
            text: "Or use one of your wallpapers."
            color: Theme.onSurfaceVariantColor
            font.family: "Fira Code"; font.pointSize: 9
        }

        Flow {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: Wallpapers.files
                ClippingRectangle {
                    id: pick
                    required property string modelData
                    width: 72; height: 72; radius: 36
                    color: Theme.surface
                    border.width: pickArea.containsMouse ? 3 : 0
                    border.color: Theme.primary
                    Image {
                        anchors.fill: parent
                        source: Wallpapers.fileUrl(pick.modelData)
                        sourceSize.width: 144
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    MouseArea {
                        id: pickArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Profile.setAvatar(pick.modelData)
                    }
                }
            }
        }
    }

    SettingsCard {
        title: "Lock & login screen"

        SettingsItem {
            title: "Login screen (greetd)"
            description: Profile.greeterInstalled
                ? "Installed. Your picture, wallpaper and clock format are copied to it automatically."
                : "Not installed yet. Run: sudo sh ~/.config/quickshell/greeter/install.sh"
            Text {
                text: Profile.greeterInstalled ? "" : ""
                color: Profile.greeterInstalled ? Theme.primary : Theme.onSurfaceVariantColor
                font.family: "Symbols Nerd Font"; font.pointSize: 13
            }
        }
        SettingsItem {
            title: "Lock screen"
            description: "Unlock with your fingerprint or password. Shortcut: Super+L."
            Pill { icon: ""; text: "Lock now"; onClicked: { Popups.close(); lockDelay.start(); } }
        }
        Timer { id: lockDelay; interval: 300; onTriggered: Quickshell.execDetached(["qs", "ipc", "call", "lock", "lock"]) }
    }
}
