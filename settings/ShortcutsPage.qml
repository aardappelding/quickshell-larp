import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "Shortcuts"
    subtitle: "Click a shortcut, then press the new keys. Esc cancels."

    // Action being recorded, or "".
    property string recordingId: ""
    property string notice: ""

    function startRecording(id) {
        recordingId = id;
        notice = "";
        Shortcuts.startRecording();
        recorder.forceActiveFocus();
    }
    function stopRecording() {
        recordingId = "";
        Shortcuts.stopRecording();
    }
    Component.onDestruction: Shortcuts.stopRecording()
    Connections {
        target: Popups
        function onCurrentChanged() { if (page.recordingId !== "") page.stopRecording() }
    }

    // Qt key -> sway (xkb) key name. Shifted symbols map back to their key.
    function keyName(ev) {
        const k = ev.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(97 + k - Qt.Key_A);
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(48 + k - Qt.Key_0);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F24) return "F" + (k - Qt.Key_F1 + 1);
        const map = {};
        map[Qt.Key_Return] = "Return"; map[Qt.Key_Enter] = "Return"; map[Qt.Key_Space] = "space";
        map[Qt.Key_Tab] = "Tab"; map[Qt.Key_Backtab] = "Tab"; map[Qt.Key_Backspace] = "BackSpace";
        map[Qt.Key_Delete] = "Delete"; map[Qt.Key_Insert] = "Insert"; map[Qt.Key_Home] = "Home"; map[Qt.Key_End] = "End";
        map[Qt.Key_PageUp] = "Prior"; map[Qt.Key_PageDown] = "Next"; map[Qt.Key_Print] = "Print";
        map[Qt.Key_Left] = "Left"; map[Qt.Key_Right] = "Right"; map[Qt.Key_Up] = "Up"; map[Qt.Key_Down] = "Down";
        map[Qt.Key_Minus] = "minus"; map[Qt.Key_Underscore] = "minus"; map[Qt.Key_Equal] = "equal"; map[Qt.Key_Plus] = "equal";
        map[Qt.Key_Comma] = "comma"; map[Qt.Key_Less] = "comma"; map[Qt.Key_Period] = "period"; map[Qt.Key_Greater] = "period";
        map[Qt.Key_Slash] = "slash"; map[Qt.Key_Question] = "slash"; map[Qt.Key_Semicolon] = "semicolon"; map[Qt.Key_Colon] = "semicolon";
        map[Qt.Key_Apostrophe] = "apostrophe"; map[Qt.Key_QuoteDbl] = "apostrophe";
        map[Qt.Key_BracketLeft] = "bracketleft"; map[Qt.Key_BraceLeft] = "bracketleft";
        map[Qt.Key_BracketRight] = "bracketright"; map[Qt.Key_BraceRight] = "bracketright";
        map[Qt.Key_Backslash] = "backslash"; map[Qt.Key_Bar] = "backslash";
        map[Qt.Key_QuoteLeft] = "grave"; map[Qt.Key_AsciiTilde] = "grave";
        map[Qt.Key_Exclam] = "1"; map[Qt.Key_At] = "2"; map[Qt.Key_NumberSign] = "3"; map[Qt.Key_Dollar] = "4";
        map[Qt.Key_Percent] = "5"; map[Qt.Key_AsciiCircum] = "6"; map[Qt.Key_Ampersand] = "7";
        map[Qt.Key_Asterisk] = "8"; map[Qt.Key_ParenLeft] = "9"; map[Qt.Key_ParenRight] = "0";
        map[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume"; map[Qt.Key_VolumeDown] = "XF86AudioLowerVolume";
        map[Qt.Key_VolumeMute] = "XF86AudioMute"; map[Qt.Key_MediaPlay] = "XF86AudioPlay";
        map[Qt.Key_MediaNext] = "XF86AudioNext"; map[Qt.Key_MediaPrevious] = "XF86AudioPrev";
        return map[k] || "";
    }

    // Takes the keys while recording.
    Item {
        id: recorder
        Layout.preferredHeight: 0
        focus: page.recordingId !== ""
        Keys.onPressed: ev => {
            ev.accepted = true;
            if (page.recordingId === "") return;
            const mods = [];
            if (ev.modifiers & Qt.MetaModifier) mods.push("Mod4");
            if (ev.modifiers & Qt.ControlModifier) mods.push("Ctrl");
            if (ev.modifiers & Qt.AltModifier) mods.push("Mod1");
            if (ev.modifiers & Qt.ShiftModifier) mods.push("Shift");
            if (ev.key === Qt.Key_Escape && mods.length === 0) { page.stopRecording(); return; }
            const name = page.keyName(ev);
            if (name === "") return; // only a modifier so far, or a key sway has no name for here
            if (mods.length === 0 && !/^(F\d+|Print|XF86.*)$/.test(name)) {
                page.notice = "Use at least one of Super, Ctrl or Alt with that key.";
                return;
            }
            const combo = mods.concat([name]).join("+");
            const id = page.recordingId;
            const other = Shortcuts.conflict(id, combo);
            const isAction = Shortcuts.actions.some(a => a.label === other);
            page.stopRecording();
            if (isAction) { page.notice = Shortcuts.keyNames(combo).join(" + ") + " is already used for " + other + "."; return; }
            Shortcuts.set(id, combo);
            page.notice = other !== "" ? "Saved. " + Shortcuts.keyNames(combo).join(" + ") + " no longer runs: " + other : "";
        }
    }

    SettingsCard {
        visible: page.notice !== ""
        Text {
            Layout.fillWidth: true
            text: page.notice
            textFormat: Text.PlainText
            color: Theme.onSurfaceColor
            wrapMode: Text.Wrap
            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
        }
    }

    Repeater {
        model: ["Shell", "Apps", "Windows", "Screenshots", "Sway"]

        SettingsCard {
            id: card
            required property string modelData
            title: modelData

            Repeater {
                model: Shortcuts.actions.filter(a => a.group === card.modelData)

                SettingsItem {
                    id: item
                    required property var modelData
                    readonly property bool recording: page.recordingId === modelData.id
                    readonly property string combo: Shortcuts.loaded ? Shortcuts.key(modelData.id) : ""
                    title: modelData.label
                    description: Shortcuts.isChanged(modelData.id)
                        ? "Changed from " + Shortcuts.keyNames(Shortcuts.defaultKey(modelData.id)).join(" + ")
                        : ""

                    Pill {
                        visible: Shortcuts.isChanged(item.modelData.id) && !item.recording
                        flat: true
                        icon: "󰑓"
                        tooltipText: "Back to " + Shortcuts.keyNames(Shortcuts.defaultKey(item.modelData.id)).join(" + ")
                        onClicked: Shortcuts.reset(item.modelData.id)
                    }

                    // The keys, as keycaps; click to record new ones.
                    Rectangle {
                        implicitHeight: 34
                        implicitWidth: Math.max(150, keys.implicitWidth + 20)
                        radius: Style.r(10)
                        color: item.recording ? Theme.primary : Theme.surfaceHigh
                        border.width: 1
                        border.color: capMouse.containsMouse && !item.recording ? Theme.primary : "transparent"

                        Row {
                            id: keys
                            anchors.centerIn: parent
                            spacing: 5
                            visible: !item.recording
                            Repeater {
                                model: Shortcuts.keyNames(item.combo)
                                Rectangle {
                                    required property string modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(24, capText.implicitWidth + 12); height: 24
                                    radius: Style.r(6)
                                    color: Theme.surfaceContainer
                                    border.width: 1; border.color: Theme.outline
                                    Text {
                                        id: capText
                                        anchors.centerIn: parent
                                        text: parent.modelData
                                        color: Theme.onSurfaceColor
                                        font.family: Fonts.family; font.weight: Fonts.boldWeight; font.pointSize: 8.5 * Fonts.scale
                                    }
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: item.recording
                            text: "Press keys…"
                            color: Theme.onPrimaryColor
                            font.family: Fonts.family; font.weight: Fonts.boldWeight; font.pointSize: 9.5 * Fonts.scale
                        }
                        MouseArea {
                            id: capMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: item.recording ? page.stopRecording() : page.startRecording(item.modelData.id)
                        }
                    }
                }
            }
        }
    }

    SettingsCard {
        title: "Reset"
        SettingsItem {
            title: "Restore all shortcuts"
            description: "Back to the keys in your sway config. Other sway shortcuts are edited in ~/.config/sway/config."
            Pill { icon: "󰑓"; text: "Reset all"; onClicked: Shortcuts.resetAll() }
        }
    }
}
