import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Scrollable settings page: a title, a subtitle and cards below.
Flickable {
    id: root
    property string title: ""
    property string subtitle: ""
    default property alias content: column.data

    contentHeight: column.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // After a settings search: scroll to the setting with that title and flash it.
    function findTitled(item, t) {
        for (const c of item.children) {
            if (c !== root && c.visible && c.title === t) return c;
            const d = findTitled(c, t);
            if (d) return d;
        }
        return null;
    }
    function focusSetting() {
        const t = Popups.settingsFocus;
        if (t === "" || !visible) return;
        Popups.settingsFocus = "";
        const item = findTitled(column, t);
        if (!item) return;
        const pos = item.mapToItem(column, 0, 0);
        flash.x = column.x + pos.x - 8;
        flash.y = column.y + pos.y - 8;
        flash.width = item.width + 16;
        flash.height = item.height + 16;
        scrollAnim.to = Math.max(0, Math.min(contentHeight - height, flash.y - height / 3));
        scrollAnim.restart();
        flashAnim.restart();
    }
    // Wait for the layout to settle after the page is loaded.
    Timer { id: focusTimer; interval: 60; onTriggered: root.focusSetting() }
    Component.onCompleted: focusTimer.restart()
    Connections {
        target: Popups
        function onSettingsFocusChanged() { if (Popups.settingsFocus !== "") focusTimer.restart() }
    }
    NumberAnimation { id: scrollAnim; target: root; property: "contentY"; duration: Style.d(260); easing.type: Easing.OutCubic }

    Rectangle {
        id: flash
        z: 1
        radius: Style.r(14)
        color: Qt.alpha(Theme.primary, 0.10)
        border.width: 2
        border.color: Theme.primary
        opacity: 0
        SequentialAnimation {
            id: flashAnim
            NumberAnimation { target: flash; property: "opacity"; to: 1; duration: Style.d(180) }
            PauseAnimation { duration: 900 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: Style.d(500) }
        }
    }

    ColumnLayout {
        id: column
        x: 30; y: 26
        width: root.width - 60
        spacing: Style.s(16)

        ColumnLayout {
            spacing: 2
            Layout.bottomMargin: 6
            Text {
                text: root.title
                textFormat: Text.PlainText
                color: Theme.onSurfaceColor
                font.family: Fonts.family; font.pointSize: 17 * Fonts.scale; font.weight: Fonts.boldWeight
            }
            Text {
                text: root.subtitle
                textFormat: Text.PlainText
                color: Theme.onSurfaceVariantColor
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
            }
        }
    }
}
