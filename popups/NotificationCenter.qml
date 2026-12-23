import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.widgets

// Notification center: everything that arrived, grouped by app, newest first.
BarPopup {
    id: popup
    name: "notifications"
    side: "center"
    centered: true
    closeButton: false
    popupWidth: 420
    popupHeight: Math.min(680, content.implicitHeight + 40)

    onShownChanged: if (shown) { Notifs.markRead(); now = Date.now(); }

    // Groups of [{ app, icon, items }], ordered by their newest notification.
    readonly property var groups: {
        const out = [];
        const byApp = {};
        for (const n of Notifs.history) {
            const app = n.appName || "Notification";
            if (!byApp[app]) { byApp[app] = { app: app, icon: n.appIcon, items: [] }; out.push(byApp[app]); }
            byApp[app].items.push(n);
        }
        return out;
    }

    property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: popup.shown; onTriggered: popup.now = Date.now() }

    function ago(n) {
        const t = Notifs.timeOf(n);
        if (!t) return "";
        const s = Math.max(0, (popup.now - t) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return Math.floor(s / 60) + " min ago";
        if (s < 86400) return Math.floor(s / 3600) + " h ago";
        return Qt.formatDateTime(new Date(t), "d MMM");
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 14

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                Layout.fillWidth: true
                text: "Notifications"
                color: Theme.onSurfaceColor
                font.family: Fonts.family; font.pointSize: 13 * Fonts.scale; font.weight: Fonts.boldWeight
            }
            Pill {
                visible: Notifs.history.length > 0
                implicitHeight: 30
                icon: ""; text: "Clear all"
                onClicked: Notifs.clearAll()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                text: Settings.notifDnd ? "" : ""
                color: Settings.notifDnd ? Theme.onSurfaceVariantColor : Theme.primary
                font.family: Fonts.iconFamily; font.pointSize: 12 * Fonts.scale
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: "Do not disturb"
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                }
                Text {
                    text: Settings.notifDnd ? "Only urgent ones pop up; the rest wait here." : "Notifications pop up on screen."
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                }
            }
            ToggleSwitch {
                checked: Settings.notifDnd
                onToggled: Settings.notifDnd = !Settings.notifDnd
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.surfaceContainer }

        // Empty state
        Item {
            visible: popup.groups.length === 0
            Layout.fillWidth: true
            implicitHeight: emptyCol.implicitHeight + 40
            Column {
                id: emptyCol
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "\udb80\udc9c" // bell-outline
                    color: Theme.onSurfaceVariantColor; opacity: 0.5
                    font.family: Fonts.iconFamily; font.pointSize: 36 * Fonts.scale
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No notifications"
                    color: Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                }
            }
        }

        // The list
        Flickable {
            visible: popup.groups.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(list.implicitHeight, 680 - 40 - 130)
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: list
                width: parent.width
                spacing: 14

                Repeater {
                    model: popup.groups

                    ColumnLayout {
                        id: group
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        // App header
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            IconImage {
                                visible: group.modelData.icon !== ""
                                implicitSize: 16
                                source: group.modelData.icon !== "" ? Quickshell.iconPath(group.modelData.icon, true) : ""
                            }
                            Text {
                                Layout.fillWidth: true
                                text: group.modelData.app + (group.modelData.items.length > 1 ? "  ·  " + group.modelData.items.length : "")
                                textFormat: Text.PlainText
                                color: Theme.onSurfaceVariantColor
                                font.family: Fonts.family; font.pointSize: 8.5 * Fonts.scale; font.weight: Fonts.boldWeight
                                elide: Text.ElideRight
                            }
                            Text {
                                text: "Clear"
                                color: clearGroup.containsMouse ? Theme.danger : Theme.onSurfaceVariantColor
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8.5 * Fonts.scale
                                MouseArea {
                                    id: clearGroup
                                    anchors.fill: parent; anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Notifs.clearApp(group.modelData.app)
                                }
                            }
                        }

                        Repeater {
                            model: group.modelData.items

                            Rectangle {
                                id: card
                                required property var modelData
                                readonly property var n: modelData
                                readonly property bool critical: n.urgency === NotificationUrgency.Critical

                                Layout.fillWidth: true
                                implicitHeight: row.implicitHeight + 20
                                radius: Style.r(14)
                                color: Theme.surfaceContainer
                                border.width: critical ? 2 : 0
                                border.color: Theme.danger

                                // Swipe right to dismiss
                                property real dragX: 0
                                transform: Translate { x: card.dragX }
                                opacity: 1 - Math.min(0.8, Math.abs(dragX) / width)
                                Behavior on dragX { enabled: !swipe.drag.active; NumberAnimation { duration: Style.d(160); easing.type: Easing.OutCubic } }

                                MouseArea {
                                    id: swipe
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    property real startX: 0
                                    property bool moved: false
                                    onPressed: mouse => { startX = mouse.x; moved = false; }
                                    onPositionChanged: mouse => {
                                        if (!pressed) return;
                                        const dx = mouse.x - startX;
                                        if (Math.abs(dx) > 6) moved = true;
                                        if (moved) card.dragX = Math.max(0, dx);
                                    }
                                    onReleased: {
                                        if (card.dragX > card.width * 0.35) { Notifs.dismiss(card.n); return; }
                                        card.dragX = 0;
                                        if (moved) return;
                                        // Click: open it in its app when the app supports that
                                        const def = card.n.actions.find(a => a.identifier === "default");
                                        if (def) { def.invoke(); Notifs.dismiss(card.n); Popups.close(); }
                                    }
                                }

                                RowLayout {
                                    id: row
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                                    spacing: 10

                                    ClippingRectangle {
                                        Layout.alignment: Qt.AlignTop
                                        visible: card.n.image !== ""
                                        implicitWidth: 40; implicitHeight: 40
                                        radius: Style.r(8)
                                        color: Theme.surface
                                        IconImage { anchors.fill: parent; source: card.n.image }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 3

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text {
                                                Layout.fillWidth: true
                                                text: card.n.summary
                                                textFormat: Text.PlainText
                                                color: Theme.onSurfaceColor
                                                font.family: Fonts.family; font.pointSize: 10 * Fonts.scale; font.weight: Fonts.boldWeight
                                                wrapMode: Text.Wrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                text: popup.ago(card.n)
                                                color: Theme.onSurfaceVariantColor
                                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                                            }
                                            Text {
                                                text: "✕"
                                                color: closeArea.containsMouse ? Theme.danger : Theme.onSurfaceVariantColor
                                                font.pointSize: 9 * Fonts.scale
                                                MouseArea {
                                                    id: closeArea
                                                    anchors.fill: parent; anchors.margins: -6
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: Notifs.dismiss(card.n)
                                                }
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            visible: card.n.body !== ""
                                            text: Notifs.plain(card.n.body)
                                            textFormat: Text.PlainText
                                            color: Theme.onSurfaceColor
                                            opacity: 0.85
                                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 4
                                            elide: Text.ElideRight
                                        }
                                        Flow {
                                            Layout.fillWidth: true
                                            Layout.topMargin: 4
                                            spacing: 6
                                            visible: actionRep.count > 0
                                            Repeater {
                                                id: actionRep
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
            }
        }
    }
}
