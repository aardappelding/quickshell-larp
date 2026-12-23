import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.services
import qs.widgets

Page {
    id: page
    title: "About"
    subtitle: "This machine and this shell."

    readonly property string repoUrl: "https://github.com/aardappelding/quickshell-larp"
    readonly property string repoLabel: "aardappelding/quickshell-larp"

    property var info: ({})
    property var gpus: []

    Process {
        running: true
        command: ["sh", Quickshell.shellPath("scripts/sysinfo.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                const gpus = [];
                for (const l of this.text.split("\n")) {
                    const i = l.indexOf("=");
                    if (i <= 0) continue;
                    const k = l.slice(0, i), v = l.slice(i + 1);
                    if (k === "gpu") gpus.push(v); else kv[k] = v;
                }
                page.info = kv;
                page.gpus = gpus;
            }
        }
    }

    // ---- Shell / maker ----
    SettingsCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 20

            ClippingRectangle {
                implicitWidth: 84; implicitHeight: 84
                radius: 42
                color: Theme.surface
                border.width: 3
                border.color: Theme.primary
                Image {
                    anchors.fill: parent
                    source: Profile.avatarUrl
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 168; sourceSize.height: 168
                    cache: false
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text {
                    text: "Quickshell LARP"
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 18 * Fonts.scale; font.weight: Fonts.boldWeight
                }
                Text {
                    text: "A Quickshell desktop for SwayFX, made by Leon"
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                }
                RowLayout {
                    Layout.topMargin: 6
                    spacing: 8
                    Pill {
                        icon: ""
                        text: "GitHub"
                        onClicked: { Quickshell.execDetached(["xdg-open", page.repoUrl]); Popups.close(); }
                    }
                    Text {
                        text: page.repoLabel
                        textFormat: Text.PlainText
                        color: Theme.primary
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                        font.underline: linkArea.containsMouse
                        MouseArea {
                            id: linkArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Quickshell.execDetached(["xdg-open", page.repoUrl]); Popups.close(); }
                        }
                    }
                }
            }
        }
    }

    // ---- Machine ----
    SettingsCard {
        title: "Machine"

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 24
            rowSpacing: 10

            Repeater {
                model: [
                    { icon: "", label: "Device", value: page.info.machine },
                    { icon: "", label: "Hostname", value: page.info.host },
                    { icon: "", label: "System", value: page.info.os },
                    { icon: "", label: "Kernel", value: page.info.kernel },
                    { icon: "", label: "Processor", value: page.info.cpu }
                ].concat(page.gpus.map((g, i) => ({ icon: "󰢮", label: page.gpus.length > 1 ? "Graphics " + (i + 1) : "Graphics", value: g })))
                 .concat([
                    { icon: "󰍛", label: "Memory", value: page.info.memory },
                    { icon: "", label: "Disk (/)", value: page.info.disk },
                    { icon: "", label: "Uptime", value: page.info.uptime }
                ])

                delegate: RowLayout {
                    required property var modelData
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                    spacing: 12
                    Text {
                        Layout.preferredWidth: 20
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.icon
                        color: Theme.primary
                        font.family: Fonts.iconFamily; font.pointSize: 11 * Fonts.scale
                    }
                    Text {
                        Layout.preferredWidth: 110
                        text: modelData.label
                        textFormat: Text.PlainText
                        color: Theme.onSurfaceVariantColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.value || "…"
                        textFormat: Text.PlainText
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // ---- Software ----
    SettingsCard {
        title: "Software"

        Repeater {
            model: [
                { label: "Compositor", value: page.info.compositor },
                { label: "Shell", value: page.info.quickshell },
                { label: "Terminal shell", value: page.info.shell },
                { label: "Theme", value: Settings.themeName }
            ]
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 12
                Text {
                    Layout.preferredWidth: 142
                    text: modelData.label
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.value || "…"
                    textFormat: Text.PlainText
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                }
            }
        }
    }
}
