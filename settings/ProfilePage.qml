import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.widgets

Page {
    id: profilePage
    title: "Profile"
    subtitle: "Your picture, fingerprints and the lock and login screen."

    // Fingers that can still be added, and the one picked in the dropdown.
    readonly property var freeFingers: Fingerprint.allFingers.filter(f => Fingerprint.fingers.indexOf(f) < 0)
    property string newFinger: ""
    readonly property string chosenFinger: freeFingers.indexOf(newFinger) >= 0 ? newFinger : (freeFingers[0] || "")
    Component.onCompleted: Fingerprint.refresh()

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
                    font.family: Fonts.family; font.pointSize: 32 * Fonts.scale; font.weight: Fonts.boldWeight
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    text: Profile.username
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 15 * Fonts.scale; font.weight: Fonts.boldWeight
                }
                Text {
                    Layout.fillWidth: true
                    text: "Saved as ~/.face (cropped to a square)."
                    color: Theme.onSurfaceVariantColor
                    wrapMode: Text.Wrap
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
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
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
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
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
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
        title: "Fingerprints"

        SettingsItem {
            visible: !Fingerprint.available
            title: "No fingerprint reader found"
            description: "fprintd could not find a reader."
        }

        Repeater {
            model: Fingerprint.fingers
            SettingsItem {
                required property string modelData
                title: Fingerprint.label(modelData)
                description: "Unlocks the lock screen and logs in."
                Text {
                    text: "󰈷"
                    color: Theme.primary
                    font.family: Fonts.iconFamily; font.pointSize: 13 * Fonts.scale
                }
                Pill {
                    icon: "\uf1f8"; text: "Delete"
                    iconColor: Theme.danger
                    opacity: Fingerprint.busy || Fingerprint.enrolling !== "" ? 0.5 : 1
                    onClicked: Fingerprint.remove(modelData)
                }
            }
        }

        SettingsItem {
            visible: Fingerprint.available && Fingerprint.enrolling === "" && profilePage.freeFingers.length > 0
            title: Fingerprint.fingers.length === 0 ? "Add your first finger" : "Add another finger"
            description: "You'll be asked for your password, then touch the reader a few times."
            Dropdown {
                model: profilePage.freeFingers.map(f => ({ key: f, label: Fingerprint.label(f) }))
                currentKey: profilePage.chosenFinger
                onSelected: key => profilePage.newFinger = key
            }
            Pill {
                icon: "\uf067"; text: "Add"
                onClicked: Fingerprint.enroll(profilePage.chosenFinger)
            }
        }

        // Enrollment progress
        ColumnLayout {
            visible: Fingerprint.enrolling !== ""
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Rectangle {
                    width: 48; height: 48; radius: 24
                    color: Theme.surface
                    Text {
                        anchors.centerIn: parent
                        text: "󰈷"
                        color: Theme.primary
                        font.family: Fonts.iconFamily; font.pointSize: 20 * Fonts.scale
                        SequentialAnimation on opacity {
                            running: Fingerprint.enrolling !== ""
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.4; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Adding " + Fingerprint.label(Fingerprint.enrolling).toLowerCase()
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.pointSize: 11 * Fonts.scale; font.weight: Fonts.boldWeight
                    }
                    Text {
                        text: Fingerprint.status
                        color: Fingerprint.statusIsError ? Theme.danger : Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                    }
                }
                Pill { text: "Cancel"; onClicked: Fingerprint.cancel() }
            }

            // Progress: one step per touch
            Rectangle {
                Layout.fillWidth: true
                height: 6; radius: 3
                color: Theme.surface
                Rectangle {
                    height: parent.height; radius: 3
                    color: Theme.primary
                    width: parent.width * (Fingerprint.stages > 0 ? Math.min(1, Fingerprint.passed / Fingerprint.stages) : 0)
                    Behavior on width { NumberAnimation { duration: Style.d(250); easing.type: Easing.OutCubic } }
                }
            }
            Text {
                visible: Fingerprint.stages > 0
                text: Fingerprint.passed + " of " + Fingerprint.stages + " touches"
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
            }
        }

        // Result of the last action
        Text {
            visible: Fingerprint.enrolling === "" && Fingerprint.status !== ""
            text: Fingerprint.status
            color: Fingerprint.statusIsError ? Theme.danger : Theme.primary
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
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
                font.family: Fonts.iconFamily; font.pointSize: 13 * Fonts.scale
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
