import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

BarPopup {
    id: popup
    name: "calendar"
    popupWidth: 340
    popupHeight: 400
    radius: 16

    property date today: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var dayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] // weeks start on Monday

    function shiftMonth(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear(); viewMonth = d.getMonth();
    }
    function goToday() { today = new Date(); viewYear = today.getFullYear(); viewMonth = today.getMonth() }
    function cellDate(i) {
        const offset = (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7;
        return new Date(viewYear, viewMonth, 1 - offset + i);
    }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7);
    }

    // Always show the right day, also after midnight, and start on the current month when opened.
    onShownChanged: if (shown) goToday()
    Timer { interval: 30000; running: popup.shown; repeat: true; onTriggered: popup.today = new Date() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 8

        // Header: previous, month and year, next. Click the title to jump to today.
        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 36 // room for the close button
            spacing: 6

            Pill { icon: "\uf053"; onClicked: popup.shiftMonth(-1) }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: popup.monthNames[popup.viewMonth] + " " + popup.viewYear
                color: Theme.onSurfaceColor
                font.family: "Fira Code"; font.bold: true; font.pointSize: 12
                MouseArea { anchors.fill: parent; onClicked: popup.goToday() }
            }
            Pill { icon: "\uf054"; onClicked: popup.shiftMonth(1) }
        }

        // Weekday names, with a column for week numbers on the left
        GridLayout {
            Layout.fillWidth: true
            columns: 8; columnSpacing: 0; rowSpacing: 0
            Text { Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignHCenter; text: "wk"; color: Theme.onSurfaceVariantColor; opacity: 0.6; font.family: "Fira Code"; font.pointSize: 9 }
            Repeater {
                model: popup.dayNames
                Text {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: index >= 5 ? Theme.primary : Theme.onSurfaceVariantColor
                    font.family: "Fira Code"; font.pointSize: 9; font.bold: true
                }
            }
        }

        // 6 weeks x (week number + 7 days)
        GridLayout {
            id: grid
            Layout.fillWidth: true; Layout.fillHeight: true
            columns: 8; columnSpacing: 0; rowSpacing: 0

            Repeater {
                model: 48
                Item {
                    id: cell
                    required property int index
                    readonly property bool isWeekNum: index % 8 === 0
                    readonly property var date: popup.cellDate(Math.floor(index / 8) * 7 + (index % 8) - 1)
                    readonly property bool inMonth: !isWeekNum && date.getMonth() === popup.viewMonth
                    readonly property bool isToday: !isWeekNum && date.getFullYear() === popup.today.getFullYear()
                        && date.getMonth() === popup.today.getMonth() && date.getDate() === popup.today.getDate()

                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.preferredWidth: 1; Layout.preferredHeight: 1

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 4; height: width; radius: width / 2
                        visible: !cell.isWeekNum
                        color: cell.isToday ? Theme.primary : hover.containsMouse ? Theme.surfaceContainer : "transparent"
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.isWeekNum ? popup.isoWeek(new Date(cell.date.getTime() + 86400000)) : cell.date.getDate()
                        font.family: "Fira Code"
                        font.pointSize: cell.isWeekNum ? 8 : 11
                        font.bold: cell.isToday
                        opacity: cell.isWeekNum ? 0.5 : cell.inMonth ? 1 : 0.35
                        color: cell.isToday ? Theme.onPrimaryColor : cell.isWeekNum ? Theme.onSurfaceVariantColor : Theme.onSurfaceColor
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent; hoverEnabled: true
                        enabled: !cell.isWeekNum
                        // Clicking a greyed-out day jumps to its month.
                        onClicked: if (!cell.inMonth) popup.shiftMonth(cell.date.getMonth() > popup.viewMonth || cell.date.getFullYear() > popup.viewYear ? 1 : -1)
                    }
                }
            }
        }

        Pill {
            Layout.alignment: Qt.AlignHCenter
            icon: "\uf073"
            text: Qt.formatDate(popup.today, "dddd d MMMM")
            onClicked: popup.goToday()
        }
    }

    // Scroll wheel flips months
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => popup.shiftMonth(wheel.angleDelta.y < 0 ? 1 : -1)
    }
}
