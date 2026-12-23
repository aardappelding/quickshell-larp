import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.widgets

// Notification popups. Position comes from Settings.notifPosition:
// top-left, top, top-right, bottom-left, bottom, bottom-right.
PanelWindow {
    id: root
    required property var bar

    readonly property string pos: Settings.notifPosition
    readonly property bool atTop: pos.startsWith("top")
    readonly property bool atLeft: pos.endsWith("left")
    readonly property bool atRight: pos.endsWith("right")

    screen: bar.screen
    // Hidden while a dynamic island is out: the island is drawn by the bar, under
    // this layer, so toasts would float between it and the popup content.
    // Toasts show on the screen you work on only.
    visible: Notifs.popups.length > 0 && Popups.islands.length === 0
        && bar.screen !== null && bar.screen.name === Popups.focusedScreen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"

    anchors { top: atTop; bottom: !atTop; left: atLeft; right: atRight }
    margins { top: bar.barHeight + 8; bottom: Style.margin + 6; left: Style.margin + 6; right: Style.margin + 6 }
    implicitWidth: 380
    implicitHeight: Math.max(1, column.implicitHeight)

    Column {
        id: column
        width: parent.width
        spacing: Style.s(10)

        Repeater {
            model: Notifs.popups

            Rectangle {
                id: card
                required property var modelData
                readonly property var n: modelData
                readonly property bool critical: n.urgency === NotificationUrgency.Critical

                width: column.width
                implicitHeight: content.implicitHeight + 24
                radius: Style.r(16)
                color: Style.panel(Theme.surface)
                border.width: 2
                border.color: critical ? Theme.danger : Theme.outline

                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Style.d(180) } }

                // Expire after the timeout the app asked for (5s by default),
                // paused while the mouse is over the card. Critical ones stay.
                Timer {
                    interval: card.n.expireTimeout > 0 ? card.n.expireTimeout * 1000 : 5000 // expireTimeout is in seconds
                    running: !card.critical && !hover.containsMouse
                    onTriggered: Notifs.hide(card.n)
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        const def = card.n.actions.find(a => a.identifier === "default");
                        if (def) def.invoke();
                        Notifs.dismiss(card.n);
                    }
                }

                RowLayout {
                    id: content
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 12

                    ClippingRectangle {
                        Layout.alignment: Qt.AlignTop
                        visible: card.n.image !== "" || card.n.appIcon !== ""
                        implicitWidth: 44; implicitHeight: 44
                        radius: Style.r(10)
                        color: Theme.surfaceContainer
                        IconImage {
                            anchors.fill: parent
                            anchors.margins: card.n.image !== "" ? 0 : 6
                            source: card.n.image !== "" ? card.n.image : Quickshell.iconPath(card.n.appIcon, true)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: card.n.appName || "Notification"
                                textFormat: Text.PlainText
                                color: Theme.onSurfaceVariantColor
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                                elide: Text.ElideRight
                            }
                            Text {
                                text: "✕"
                                color: closeArea.containsMouse ? Theme.danger : Theme.onSurfaceVariantColor
                                font.pointSize: 9 * Fonts.scale
                                MouseArea {
                                    id: closeArea
                                    anchors.fill: parent; anchors.margins: -6
                                    hoverEnabled: true
                                    onClicked: Notifs.dismiss(card.n)
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: card.n.summary
                            textFormat: Text.PlainText
                            color: Theme.onSurfaceColor
                            font.family: Fonts.family; font.pointSize: 10.5 * Fonts.scale; font.weight: Fonts.boldWeight
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: card.n.body !== ""
                            text: Notifs.plain(card.n.body)
                            textFormat: Text.PlainText
                            color: Theme.onSurfaceColor
                            opacity: 0.85
                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                            wrapMode: Text.Wrap
                            maximumLineCount: 5
                            elide: Text.ElideRight
                        }
                        Flow {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 6
                            visible: actions.count > 0
                            Repeater {
                                id: actions
                                model: card.n.actions.filter(a => a.identifier !== "default")
                                Pill {
                                    required property var modelData
                                    implicitHeight: 28
                                    text: modelData.text
                                    onClicked: { modelData.invoke(); Notifs.dismiss(card.n); }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
