import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.config
import qs.services

// Polkit agent: the password prompt programs show when they need extra rights
// (adding a fingerprint, GParted, mounting disks, ...). Centered over a blurred
// screen (layer_effects "quickshell-polkit" blur enable in the sway config).
// Keys: Enter authenticates, Escape cancels.
Scope {
    id: root
    required property var bar
    // The screen to show on; kept while the prompt is open so it never jumps.
    property var targetScreen: null
    function pickScreen() { if (bar && bar.screen) targetScreen = bar.screen; }
    onBarChanged: if (!shown) pickScreen()
    Component.onCompleted: pickScreen()

    PolkitAgent { id: agent }

    IpcHandler {
        target: "polkit"
        function cancel(): void { root.cancel(); }
        function isActive(): bool { return root.shown; }
    }

    readonly property var flow: agent.flow
    readonly property bool shown: agent.isActive && flow !== null
    property bool busy: false
    property string error: ""

    onShownChanged: { if (shown) pickScreen(); busy = false; error = ""; field.text = ""; }

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onIsResponseRequiredChanged() {
            if (root.flow.isResponseRequired) { root.busy = false; field.text = ""; field.forceActiveFocus(); }
        }
        function onAuthenticationFailed() { root.busy = false; root.error = "Wrong password, try again."; }
    }

    function submit() {
        if (!flow || !flow.isResponseRequired || busy) return;
        busy = true; error = "";
        flow.submit(field.text);
    }
    function cancel() { if (flow) flow.cancelAuthenticationRequest(); }

    PanelWindow {
        screen: root.targetScreen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-polkit"
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        visible: root.shown || dim.opacity > 0
        color: "transparent"

        Rectangle {
            id: dim
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.35)
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Style.d(180); easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 420
            height: content.implicitHeight + 56
            radius: Style.r(24)
            color: Theme.surface
            border.color: Theme.outline
            border.width: 2
            opacity: dim.opacity
            scale: root.shown ? 1 : 0.9
            Behavior on scale { NumberAnimation { duration: Style.d(260); easing.type: root.shown ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.4 } }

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
                        text: ""
                        font.family: Fonts.iconFamily; font.pointSize: 24 * Fonts.scale
                        color: Theme.primary
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Authentication required"
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 15 * Fonts.scale; font.weight: Fonts.boldWeight
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.flow ? root.flow.message : ""
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    // Whose password is asked for: not always your own.
                    readonly property var who: root.flow ? root.flow.selectedIdentity : null
                    text: "as " + (who ? who.displayName || who.string : Profile.username)
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceVariantColor; opacity: 0.7
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                }

                // What is asked for exactly; the message above comes from the program.
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.flow ? root.flow.actionId : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideMiddle
                    color: Theme.onSurfaceVariantColor; opacity: 0.7
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                }

                // Password field
                Rectangle {
                    width: parent.width; height: 44; radius: Style.r(22)
                    color: Theme.surfaceContainer
                    border.width: 2
                    border.color: root.error !== "" ? Theme.danger : field.activeFocus ? Theme.primary : "transparent"
                    opacity: root.flow && root.flow.isResponseRequired ? 1 : 0.5

                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 20; anchors.rightMargin: 20
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        enabled: !root.busy
                        focus: true
                        color: Theme.onSurfaceColor
                        selectionColor: Theme.primary
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 11 * Fonts.scale
                        clip: true
                        onAccepted: root.submit()
                        Keys.onEscapePressed: root.cancel()

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: !field.text
                            textFormat: Text.PlainText
                            text: {
                                const p = root.flow ? root.flow.inputPrompt.trim().replace(/:$/, "") : "";
                                return p !== "" ? p : "Password";
                            }
                            color: Theme.onSurfaceVariantColor; opacity: 0.6
                            font: field.font
                        }
                    }
                }

                // Error or extra info from PAM (e.g. "Place your finger on the reader")
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    visible: text !== ""
                    textFormat: Text.PlainText
                    text: root.error !== "" ? root.error
                        : root.busy ? "Checking…"
                        : root.flow ? root.flow.supplementaryMessage : ""
                    color: root.error !== "" || (root.flow && root.flow.supplementaryIsError) ? Theme.danger : Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 14

                    Repeater {
                        model: [
                            { label: "Cancel", primary: false },
                            { label: "Authenticate", primary: true }
                        ]
                        Rectangle {
                            id: btn
                            required property var modelData
                            width: 150; height: 44; radius: Style.r(22)
                            color: modelData.primary ? Theme.primary : (hover.containsMouse ? Theme.surfaceContainer : "transparent")
                            border.width: 2
                            border.color: modelData.primary ? Theme.primary : Theme.surfaceContainer
                            opacity: modelData.primary && root.busy ? 0.6 : 1
                            Text {
                                anchors.centerIn: parent
                                text: btn.modelData.label
                                textFormat: Text.PlainText
                                color: btn.modelData.primary ? Theme.onPrimaryColor : Theme.onSurfaceColor
                                font.family: Fonts.family; font.pointSize: 11 * Fonts.scale; font.weight: (btn.modelData.primary) ? Fonts.boldWeight : Fonts.weight
                            }
                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: btn.modelData.primary ? root.submit() : root.cancel()
                            }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Enter authenticate · Esc cancel"
                    color: Theme.onSurfaceVariantColor; opacity: 0.6
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                }
            }
        }
    }
}
