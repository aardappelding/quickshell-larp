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

    property string fontFamily: "Red Hat Display"
    property string clockStyle: "large"      // large, stacked, analog, minimal
    property string clockPosition: "left"    // left, center, top, bottom
    property string loginPosition: "left"    // left, center, right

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
    // clockStyle: "large", "stacked", "analog" or "minimal"
    // clockPosition: "left", "center", "top" or "bottom"
    Item {
        id: clock
        width: face.width; height: face.height
        readonly property int pad: 120
        x: root.clockPosition === "left" ? pad : (root.width - width) / 2
        y: root.clockPosition === "top" ? pad * 0.8
         : root.clockPosition === "bottom" ? root.height - height - pad * 0.8
         : (root.height - height) / 2
        opacity: root.loginShown ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        // Slides away a little as the login area appears.
        transform: Translate {
            x: root.clockPosition === "left" && root.loginShown ? -60 : 0
            y: root.loginShown ? (root.clockPosition === "bottom" ? 40 : root.clockPosition === "top" ? -40 : 0) : 0
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }

        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        readonly property string dateText: Qt.locale("en_US").toString(clock.now, "dddd, MMMM dd, yyyy")
        readonly property int align: root.clockPosition === "left" ? Text.AlignLeft : Text.AlignHCenter
        // 24-hour: 14:05. 12-hour: 2:05 with AM / PM next to it.
        // (Qt's "h" still counts to 23 without AP in the same format, so work it out.)
        readonly property string hours: root.use24h ? Qt.formatTime(clock.now, "hh") : String(clock.now.getHours() % 12 || 12)
        readonly property string time: clock.hours + ":" + Qt.formatTime(clock.now, "mm")
        readonly property string ampm: root.use24h ? "" : (clock.now.getHours() < 12 ? "AM" : "PM")

        Loader {
            id: face
            sourceComponent: root.clockStyle === "stacked" ? stackedClock
                           : root.clockStyle === "analog" ? analogClock
                           : root.clockStyle === "minimal" ? minimalClock
                           : largeClock
        }

        Component {
            id: largeClock
            Column {
                spacing: -15
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    Text {
                        id: bigTime
                        text: clock.time
                        color: "white"
                        font.family: root.fontFamily; font.pixelSize: 120; font.weight: Font.Black
                    }
                    Text {
                        visible: clock.ampm !== ""
                        anchors.baseline: bigTime.baseline
                        text: clock.ampm
                        color: root.accent
                        font.family: root.fontFamily; font.pixelSize: 40; font.weight: Font.Black
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.dateText
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 25; font.weight: Font.DemiBold
                }
            }
        }

        Component {
            id: stackedClock
            Column {
                spacing: -40
                Text {
                    width: Math.max(implicitWidth, 300)
                    horizontalAlignment: clock.align
                    text: clock.hours
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 170; font.weight: Font.Black
                }
                Text {
                    width: Math.max(implicitWidth, 300)
                    horizontalAlignment: clock.align
                    text: Qt.formatTime(clock.now, "mm")
                    color: root.accent
                    font.family: root.fontFamily; font.pixelSize: 170; font.weight: Font.Black
                }
                Text {
                    width: Math.max(implicitWidth, 300)
                    horizontalAlignment: clock.align
                    topPadding: 30
                    text: (clock.ampm ? clock.ampm + " · " : "") + Qt.locale("en_US").toString(clock.now, "dddd d MMMM")
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 22; font.weight: Font.DemiBold
                }
            }
        }

        Component {
            id: minimalClock
            Row {
                spacing: 18
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        id: minTime
                        text: clock.time
                        color: "white"
                        font.family: root.fontFamily; font.pixelSize: 64; font.weight: Font.Light
                    }
                    Text {
                        visible: clock.ampm !== ""
                        anchors.baseline: minTime.baseline
                        text: clock.ampm
                        color: "white"; opacity: 0.8
                        font.family: root.fontFamily; font.pixelSize: 22; font.weight: Font.DemiBold
                    }
                }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 2; height: 54; color: root.accent }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: Qt.locale("en_US").toString(clock.now, "dddd")
                        color: "white"
                        font.family: root.fontFamily; font.pixelSize: 22; font.weight: Font.DemiBold
                    }
                    Text {
                        text: Qt.locale("en_US").toString(clock.now, "MMMM d, yyyy")
                        color: "white"; opacity: 0.8
                        font.family: root.fontFamily; font.pixelSize: 18
                    }
                }
            }
        }

        Component {
            id: analogClock
            Column {
                spacing: 22
                Item {
                    id: dial
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 260; height: 260
                    readonly property real hours: clock.now.getHours() % 12 + clock.now.getMinutes() / 60
                    readonly property real minutes: clock.now.getMinutes() + clock.now.getSeconds() / 60
                    readonly property real seconds: clock.now.getSeconds()

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Qt.rgba(0, 0, 0, 0.35)
                        border.width: 3; border.color: "white"
                    }
                    // Hour marks
                    Repeater {
                        model: 12
                        Item {
                            required property int index
                            anchors.fill: parent
                            rotation: index * 30
                            Rectangle {
                                x: (parent.width - width) / 2; y: 14
                                width: index % 3 === 0 ? 6 : 3; height: index % 3 === 0 ? 22 : 12
                                radius: width / 2
                                color: "white"
                            }
                        }
                    }
                    component Hand: Item {
                        property real angle: 0
                        property real length: 80
                        property real thickness: 6
                        property color handColor: "white"
                        anchors.fill: parent
                        rotation: angle
                        Rectangle {
                            x: (parent.width - width) / 2; y: parent.height / 2 - parent.length
                            width: parent.thickness; height: parent.length + 12
                            radius: width / 2
                            color: parent.handColor
                        }
                    }
                    Hand { angle: dial.hours * 30; length: 64; thickness: 8 }
                    Hand { angle: dial.minutes * 6; length: 96; thickness: 6 }
                    Hand { angle: dial.seconds * 6; length: 104; thickness: 2; handColor: root.accent }
                    Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: root.accent }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.time + (clock.ampm ? " " + clock.ampm : "") + "  ·  " + clock.dateText
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 25; font.weight: Font.DemiBold
                }
            }
        }
    }

    // ---- Login screen ----
    // loginPosition: "left", "center" or "right". The extra buttons (power,
    // session...) sit in a column next to the login area, or in a row under
    // the password field when it is centred.
    Grid {
        id: menu
        readonly property bool below: root.loginPosition === "center"
        columns: below ? Math.max(1, children.length) : 1
        x: below ? (root.width - width) / 2
         : root.loginPosition === "right" ? login.baseX + login.width + 60 : login.baseX - 60 - width
        y: below ? login.y + login.height + 28 : (root.height - height) / 2
        // Read by MenuButton: tooltip side and font.
        readonly property bool tipLeft: root.loginPosition === "right"
        readonly property bool tipBelow: below
        readonly property string fontFamily: root.fontFamily
        spacing: 10
        opacity: login.opacity
        visible: opacity > 0
    }

    Column {
        id: login
        anchors.verticalCenter: parent.verticalCenter
        readonly property real slide: root.loginShown ? 0 : (root.loginPosition === "right" ? 40 : root.loginPosition === "center" ? 0 : -40)
        readonly property real baseX: root.loginPosition === "right" ? root.width - 140 - width
          : root.loginPosition === "center" ? (root.width - width) / 2
          : 140
        x: baseX + slide
        scale: root.loginPosition === "center" && !root.loginShown ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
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
                    textFormat: Text.PlainText
                    color: "white"
                    font.family: root.fontFamily; font.pixelSize: 48; font.weight: Font.Bold
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.username
            textFormat: Text.PlainText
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
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, 320)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: root.messageIsError ? "#ff8a8a" : "white"
            font.family: root.fontFamily; font.pixelSize: 12
        }
    }
}
