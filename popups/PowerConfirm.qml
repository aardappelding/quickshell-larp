import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Full-screen reboot / power-off confirmation. The screen behind it is blurred
// by SwayFX (layer_effects on the "quickshell-power" namespace, see sway config).
// Keys: Left/Right/Tab pick a button, Enter/Space confirm it, Escape cancels.
PanelWindow {
    id: root
    required property var bar

    readonly property bool shown: Popups.current === "power" && bar.screen !== null && Popups.screenName === bar.screen.name
    readonly property string action: Popups.powerAction
    readonly property var info: ({
        "reboot":   { title: "Reboot?",    body: "Your computer will restart.",  icon: "\u{f0709}", label: "Reboot" },
        "poweroff": { title: "Power off?", body: "Your computer will shut down.", icon: "\uf011", label: "Power off" }
    })[action] || { title: "", body: "", icon: "", label: "" }

    // 0 = Cancel, 1 = confirm. Starts on Cancel so a stray Enter is harmless.
    property int selected: 0

    screen: bar.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-power"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: shown || dim.opacity > 0
    color: "transparent"

    onShownChanged: if (shown) { selected = 0; keys.forceActiveFocus(); }

    function confirm() {
        if (selected === 1) Quickshell.execDetached(["loginctl", root.action]);
        Popups.close();
    }

    Rectangle {
        id: dim
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Style.d(180); easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: Popups.close()
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: (ev) => {
            switch (ev.key) {
            case Qt.Key_Left:    root.selected = 0; break;
            case Qt.Key_Right:   root.selected = 1; break;
            case Qt.Key_Tab:
            case Qt.Key_Backtab: root.selected = 1 - root.selected; break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:   root.confirm(); break;
            case Qt.Key_Escape:  Popups.close(); break;
            default: return;
            }
            ev.accepted = true;
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 380
        height: content.implicitHeight + 56
        radius: Style.r(24)
        color: Theme.surface
        border.color: Theme.outline
        border.width: 2

        opacity: dim.opacity
        scale: root.shown ? 1 : 0.9
        Behavior on scale { NumberAnimation { duration: Style.d(260); easing.type: root.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.4 } }

        MouseArea { anchors.fill: parent } // clicks on the card don't cancel

        Column {
            id: content
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 64; height: 64; radius: 32
                color: Theme.surfaceContainer
                Text {
                    anchors.centerIn: parent
                    text: root.info.icon
                    font.family: Fonts.iconFamily; font.pointSize: 24 * Fonts.scale
                    color: Theme.danger
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.info.title
                textFormat: Text.PlainText
                color: Theme.onSurfaceColor
                font.family: Fonts.family; font.pointSize: 16 * Fonts.scale; font.weight: Fonts.boldWeight
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.info.body
                textFormat: Text.PlainText
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
            }

            Item { width: 1; height: 4 }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14

                Repeater {
                    model: [
                        { label: "Cancel", fill: Theme.primary, onFill: Theme.onPrimaryColor },
                        { label: root.info.label, fill: Theme.danger, onFill: "#1a1a1a" }
                    ]

                    Rectangle {
                        id: btn
                        required property var modelData
                        required property int index
                        readonly property bool active: root.selected === index

                        width: 140; height: 44; radius: Style.r(22)
                        color: active ? modelData.fill : Theme.surfaceContainer
                        border.width: 2
                        border.color: active ? modelData.fill : "transparent"
                        scale: active ? 1.04 : 1
                        Behavior on color { ColorAnimation { duration: Style.d(140) } }
                        Behavior on scale { NumberAnimation { duration: Style.d(140); easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: btn.modelData.label
                            textFormat: Text.PlainText
                            color: btn.active ? btn.modelData.onFill : Theme.onSurfaceColor
                            font.family: Fonts.family; font.pointSize: 11 * Fonts.scale; font.weight: (btn.active) ? Fonts.boldWeight : Fonts.weight
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selected = btn.index
                            onClicked: { root.selected = btn.index; root.confirm(); }
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "←/→ select · Enter confirm · Esc cancel"
                color: Theme.onSurfaceVariantColor
                opacity: 0.6
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
            }
        }
    }
}
