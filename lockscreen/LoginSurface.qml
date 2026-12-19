import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// The look shared by the lock screen and the greeter, modelled on the
// SilentSDDM "silvia" theme: a blurred grey clock screen first, then any key
// or click shows the login area on the left over the wallpaper.
// It holds no login logic: the owner reacts to `submitted` and sets
// busy / message / fingerprintHint.
Item {
    id: root

    property string wallpaper: ""      // file URL
    property string avatar: ""         // file URL
    property string username: ""
    property bool use24h: true
    property string busyText: "Logging in"
    property bool busy: false
    property string message: ""
    property bool messageIsError: false
    property string fingerprintHint: "" // shown while the fingerprint reader is listening
    property color accent: "#8ad0ef"
    // Extra buttons (power, session...) placed in a column at the far left.
    default property alias menuContent: menu.data

    property bool loginShown: false
    signal submitted(string password)
    // Enter (or the arrow) on an empty password: scan the fingerprint again.
    signal fingerprintRequested()

    readonly property string fontFamily: "Red Hat Display"

    function showLogin() {
        loginShown = true;
        passwordInput.forceActiveFocus();
        idleTimer.restart();
    }
    function clearPassword() { passwordInput.text = "" }
    function focusPassword() { if (loginShown) passwordInput.forceActiveFocus() }

    focus: true
    Keys.onPressed: (ev) => {
        if (!root.loginShown) {
            root.showLogin();
            // Keep the first typed character instead of swallowing it.
            if (ev.text.length === 1 && ev.text.charCodeAt(0) >= 32) passwordInput.text += ev.text;
            ev.accepted = true;
        }
    }

    // Back to the clock after a while without input.
    Timer {
        id: idleTimer
        interval: 30000
        onTriggered: if (!root.busy && passwordInput.text === "") root.loginShown = false
    }

    // ---- Background ----
    Rectangle { anchors.fill: parent; color: "black" }

    Image {
        id: bg
        anchors.fill: parent
        source: root.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: bg
        visible: bg.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: root.loginShown ? 0 : 0.5
        saturation: root.loginShown ? 0 : -1
        Behavior on blur { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
        Behavior on saturation { NumberAnimation { duration: 350 } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.loginShown ? root.focusPassword() : root.showLogin()
        hoverEnabled: true
        onPositionChanged: if (root.loginShown) idleTimer.restart()
    }

    // ---- Clock screen ----
    Column {
        id: clock
        anchors.verticalCenter: parent.verticalCenter
        x: 120 - (root.loginShown ? 60 : 0)
        opacity: root.loginShown ? 0 : 1
        visible: opacity > 0
        spacing: -15
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.now, root.use24h ? "hh:mm" : "h:mm")
            color: "white"
            font.family: root.fontFamily; font.pixelSize: 120; font.weight: Font.Black
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("en_US").toString(clock.now, "dddd, MMMM dd, yyyy")
            color: "white"
            font.family: root.fontFamily; font.pixelSize: 25; font.weight: Font.DemiBold
        }
    }

    // ---- Login screen ----
    Column {
        id: menu
        anchors.verticalCenter: parent.verticalCenter
        x: 40
        spacing: 10
        opacity: login.opacity
        visible: opacity > 0
    }

    Column {
        id: login
        anchors.verticalCenter: parent.verticalCenter
        x: 140 + (root.loginShown ? 0 : -40)
        spacing: 10
        opacity: root.loginShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        // Avatar
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 128; height: 128; radius: 64
            color: "black"
            border.width: 4
            border.color: passwordInput.activeFocus ? "white" : "black"
            Behavior on border.color { ColorAnimation { duration: 150 } }

            ClippingRectangle {
                anchors.fill: parent; anchors.margins: 4
                radius: width / 2
                color: Qt.rgba(0, 0, 0, 0.75)
                Image {
                    id: avatarImg
                    anchors.fill: parent
                    source: root.avatar
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 256; sourceSize.height: 256
                    cache: false
                    asynchronous: true
                }
                Text {
                    anchors.centerIn: parent
                    visible: avatarImg.status !== Image.Ready
                    text: root.username.charAt(0).toUpperCase()
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 48; font.weight: Font.Bold
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.username
            color: "white"
            font.family: root.fontFamily; font.pixelSize: 18; font.weight: Font.Bold
            topPadding: 4
        }

        // Password field with the login button attached on its right.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !root.busy
            topPadding: 6

            Rectangle {
                width: 220; height: 40
                topLeftRadius: 10; bottomLeftRadius: 10
                color: Qt.rgba(0, 0, 0, 0.75)

                Text {
                    id: lockIcon
                    anchors.left: parent.left; anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: ""
                    color: "white"
                    font.family: "Symbols Nerd Font"; font.pixelSize: 15
                }
                TextInput {
                    id: passwordInput
                    anchors.left: lockIcon.right; anchors.leftMargin: 10
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: "white"
                    selectionColor: root.accent
                    font.family: root.fontFamily; font.pixelSize: 15
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    clip: true
                    enabled: !root.busy
                    onTextChanged: idleTimer.restart()
                    onAccepted: text !== "" ? root.submitted(text) : root.fingerprintRequested()
                    Keys.onEscapePressed: { text = ""; root.loginShown = false; root.forceActiveFocus(); }

                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        visible: !passwordInput.text
                        text: "Password"
                        color: "white"; opacity: 0.55
                        font: passwordInput.font
                    }
                }
            }

            Rectangle {
                width: 40; height: 40
                topRightRadius: 10; bottomRightRadius: 10
                color: Qt.rgba(0, 0, 0, loginBtn.containsMouse ? 1 : 0.75)
                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: "white"
                    font.family: "Symbols Nerd Font"; font.pixelSize: 16
                }
                MouseArea {
                    id: loginBtn
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: passwordInput.text !== "" ? root.submitted(passwordInput.text) : root.fingerprintRequested()
                }
            }
        }

        // Spinner while logging in
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.busy
            spacing: 8
            topPadding: 6
            Text {
                text: ""
                color: "white"
                font.family: "Symbols Nerd Font"; font.pixelSize: 24
                RotationAnimator on rotation { from: 0; to: 360; duration: 1000; loops: Animation.Infinite; running: root.busy }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.busyText
                color: "white"
                font.family: root.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold
            }
        }

        // Fingerprint hint
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.fingerprintHint !== "" && !root.busy
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰈷" // fingerprint
                color: "white"
                font.family: "Symbols Nerd Font"; font.pixelSize: 15
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.fingerprintHint
                color: "white"; opacity: 0.85
                font.family: root.fontFamily; font.pixelSize: 12
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.message !== ""
            text: root.message
            width: Math.min(implicitWidth, 320)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: root.messageIsError ? "#ff8a8a" : "white"
            font.family: root.fontFamily; font.pixelSize: 12
        }
    }
}
