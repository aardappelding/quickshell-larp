import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

BarPopup {
    id: popup
    name: "calendar"
    popupWidth: 380
    popupHeight: popup.editorOpen ? 610 : 580
    radius: 16
    focusable: popup.editorOpen

    property date today: new Date()
    property date selectedDate: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()

    property bool editorOpen: false
    property string editingEventId: ""
    property bool editorAllDay: false

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var dayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] // weeks start on Monday

    function shiftMonth(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear(); viewMonth = d.getMonth();
    }
    function goToday() {
        today = new Date();
        selectedDate = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        viewYear = today.getFullYear();
        viewMonth = today.getMonth();
    }
    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate();
    }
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
    function nextDayIso(yyyyMmDd) {
        const parts = yyyyMmDd.split("-").map(Number);
        const d = new Date(parts[0], parts[1] - 1, parts[2] + 1);
        return Qt.formatDate(d, "yyyy-MM-dd");
    }
    function toIsoDateTime(input) {
        const clean = input.trim().replace(" ", "T");
        return clean.length === 16 ? clean + ":00" : clean;
    }

    function openCreateForm() {
        const dayStr = Qt.formatDate(popup.selectedDate, "yyyy-MM-dd");
        popup.editingEventId = "";
        popup.editorAllDay = false;
        titleInput.text = "";
        startInput.text = dayStr + " 09:00";
        endInput.text = dayStr + " 10:00";
        descInput.text = "";
        popup.editorOpen = true;
        titleInput.forceActiveFocus();
    }

    function openEditForm(ev) {
        popup.editingEventId = ev.id;
        popup.editorAllDay = !!ev.allDay;
        titleInput.text = ev.summary || "";
        if (ev.allDay) {
            startInput.text = ev.start.slice(0, 10);
            endInput.text = ev.end.slice(0, 10);
        } else {
            startInput.text = ev.start.slice(0, 16).replace("T", " ");
            endInput.text = ev.end.slice(0, 16).replace("T", " ");
        }
        descInput.text = ev.description || "";
        popup.editorOpen = true;
        titleInput.forceActiveFocus();
    }

    function toggleEditorAllDay() {
        const baseDay = startInput.text.trim().slice(0, 10) || Qt.formatDate(popup.selectedDate, "yyyy-MM-dd");
        popup.editorAllDay = !popup.editorAllDay;
        if (popup.editorAllDay) {
            startInput.text = baseDay;
            endInput.text = popup.nextDayIso(baseDay);
        } else {
            startInput.text = baseDay + " 09:00";
            endInput.text = baseDay + " 10:00";
        }
    }

    function saveEvent() {
        const title = titleInput.text.trim();
        if (title === "") return;

        let startIso = "";
        let endIso = "";
        if (popup.editorAllDay) {
            startIso = startInput.text.trim().slice(0, 10);
            endIso = endInput.text.trim().slice(0, 10);
            if (endIso <= startIso) endIso = popup.nextDayIso(startIso);
        } else {
            startIso = popup.toIsoDateTime(startInput.text);
            endIso = popup.toIsoDateTime(endInput.text);
        }

        if (popup.editingEventId === "") {
            Calendar.createEvent(title, startIso, endIso, descInput.text.trim(), "", popup.editorAllDay);
        } else {
            Calendar.updateEvent(popup.editingEventId, title, startIso, endIso, descInput.text.trim(), "", popup.editorAllDay);
        }
        popup.editorOpen = false;
    }

    // Always show the right day, also after midnight, and start on the current month when opened.
    onShownChanged: {
        if (shown) {
            popup.editorOpen = false;
            goToday();
            Calendar.refresh();
        }
    }
    Timer { interval: 30000; running: popup.shown; repeat: true; onTriggered: popup.today = new Date() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 8

        // Header: previous, month and year, next, sync. Click the title to jump to today.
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
            Pill { icon: "\uf021"; onClicked: Calendar.refresh() }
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
            Layout.fillWidth: true
            Layout.preferredHeight: 192
            columns: 8; columnSpacing: 0; rowSpacing: 0

            Repeater {
                model: 48
                Item {
                    id: cell
                    required property int index
                    readonly property bool isWeekNum: index % 8 === 0
                    readonly property var date: popup.cellDate(Math.floor(index / 8) * 7 + (index % 8) - 1)
                    readonly property bool inMonth: !isWeekNum && date.getMonth() === popup.viewMonth
                    readonly property bool isToday: !isWeekNum && popup.sameDay(date, popup.today)
                    readonly property bool isSelected: !isWeekNum && popup.sameDay(date, popup.selectedDate)
                    readonly property bool hasEvents: !isWeekNum && Calendar.eventsForDate(date).length > 0

                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.preferredWidth: 1; Layout.preferredHeight: 1

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 4; height: width; radius: width / 2
                        visible: !cell.isWeekNum
                        color: cell.isToday ? Theme.primary : (cell.isSelected || hover.containsMouse) ? Theme.surfaceContainer : "transparent"
                        border.width: cell.isSelected && !cell.isToday ? 1 : 0
                        border.color: Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.isWeekNum ? popup.isoWeek(new Date(cell.date.getTime() + 86400000)) : cell.date.getDate()
                        font.family: "Fira Code"
                        font.pointSize: cell.isWeekNum ? 8 : 11
                        font.bold: cell.isToday || cell.isSelected
                        opacity: cell.isWeekNum ? 0.5 : cell.inMonth ? 1 : 0.35
                        color: cell.isToday ? Theme.onPrimaryColor : cell.isWeekNum ? Theme.onSurfaceVariantColor : Theme.onSurfaceColor
                    }
                    // Event indicator dot
                    Rectangle {
                        width: 4; height: 4; radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        visible: cell.hasEvents
                        color: cell.isToday ? Theme.onPrimaryColor : Theme.primary
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent; hoverEnabled: true
                        enabled: !cell.isWeekNum
                        onClicked: {
                            popup.selectedDate = new Date(cell.date.getFullYear(), cell.date.getMonth(), cell.date.getDate());
                            popup.editorOpen = false;
                            if (!cell.inMonth) {
                                popup.shiftMonth(cell.date.getMonth() > popup.viewMonth || cell.date.getFullYear() > popup.viewYear ? 1 : -1);
                            }
                        }
                    }
                }
            }
        }

        // Divider between calendar grid and selected-day agenda / editor
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.onSurfaceVariantColor
            opacity: 0.15
        }

        // Agenda view for the selected day
        ColumnLayout {
            visible: !popup.editorOpen
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(popup.selectedDate, "ddd d MMM")
                        + (Calendar.loading ? " · syncing..." : "")
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 10; font.bold: true
                }

                Pill {
                    icon: "\uf067"
                    text: "New"
                    onClicked: popup.openCreateForm()
                }
            }

            Text {
                visible: Calendar.lastError !== ""
                Layout.fillWidth: true
                text: Calendar.lastError
                color: Theme.primary
                font.family: "Fira Code"; font.pointSize: 9
                wrapMode: Text.Wrap
            }

            ListView {
                id: eventList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 110
                clip: true
                spacing: 8
                model: Calendar.eventsForDate(popup.selectedDate)

                Text {
                    anchors.centerIn: parent
                    visible: eventList.count === 0
                    text: "No events"
                    color: Theme.onSurfaceVariantColor
                    opacity: 0.6
                    font.family: "Fira Code"; font.pointSize: 10
                }

                delegate: Rectangle {
                    required property var modelData
                    width: eventList.width
                    implicitHeight: cardLayout.implicitHeight + 20
                    radius: 12
                    color: Theme.surfaceContainer

                    ColumnLayout {
                        id: cardLayout
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 8

                        // Event title (wraps cleanly up to 2 lines)
                        Text {
                            Layout.fillWidth: true
                            text: modelData.summary
                            color: Theme.onSurfaceColor
                            font.family: "Fira Code"; font.pointSize: 10.5; font.bold: true
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        // Time + Edit / Delete buttons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: modelData.allDay
                                    ? "\uf073 All day"
                                    : "\uf017 " + modelData.start.slice(11, 16) + " - " + modelData.end.slice(11, 16)
                                color: Theme.onSurfaceVariantColor
                                font.family: "Fira Code"; font.pointSize: 9.5
                                elide: Text.ElideRight
                            }

                            Pill {
                                icon: "\uf044"
                                text: "Edit"
                                onClicked: popup.openEditForm(modelData)
                            }

                            Pill {
                                icon: "\uf1f8"
                                text: "Delete"
                                onClicked: Calendar.deleteEvent(modelData.id)
                            }
                        }
                    }
                }
            }
        }

        // Inline Create / Edit Event form
        ColumnLayout {
            visible: popup.editorOpen
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: popup.editingEventId === "" ? "New event" : "Edit event"
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 10; font.bold: true
                }

                Pill {
                    icon: popup.editorAllDay ? "\uf00c" : "\uf017"
                    text: popup.editorAllDay ? "All day" : "Timed"
                    onClicked: popup.toggleEditorAllDay()
                }
            }

            // Title input
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 8
                color: Theme.surfaceContainer
                border.width: titleInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                TextInput {
                    id: titleInput
                    anchors.fill: parent; anchors.margins: 8
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 10
                    clip: true
                    Keys.onReturnPressed: popup.saveEvent()
                    Keys.onEscapePressed: popup.editorOpen = false

                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        text: "Title"
                        color: Theme.onSurfaceVariantColor; opacity: 0.5
                        font: titleInput.font
                        visible: !titleInput.text && !titleInput.activeFocus
                    }
                }
            }

            // Start & End inputs
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 8
                    color: Theme.surfaceContainer
                    border.width: startInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: startInput
                        anchors.fill: parent; anchors.margins: 8
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.onSurfaceColor
                        font.family: "Fira Code"; font.pointSize: 9.5
                        clip: true
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 8
                    color: Theme.surfaceContainer
                    border.width: endInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: endInput
                        anchors.fill: parent; anchors.margins: 8
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.onSurfaceColor
                        font.family: "Fira Code"; font.pointSize: 9.5
                        clip: true
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false
                    }
                }
            }

            // Description input
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 8
                color: Theme.surfaceContainer
                border.width: descInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                TextInput {
                    id: descInput
                    anchors.fill: parent; anchors.margins: 8
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.onSurfaceColor
                    font.family: "Fira Code"; font.pointSize: 9.5
                    clip: true
                    Keys.onReturnPressed: popup.saveEvent()
                    Keys.onEscapePressed: popup.editorOpen = false

                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        text: "Description (optional)"
                        color: Theme.onSurfaceVariantColor; opacity: 0.5
                        font: descInput.font
                        visible: !descInput.text && !descInput.activeFocus
                    }
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true

                Pill {
                    icon: "\uf00d"
                    text: "Cancel"
                    onClicked: popup.editorOpen = false
                }

                Item { Layout.fillWidth: true }

                Pill {
                    icon: "\uf00c"
                    text: "Save"
                    onClicked: popup.saveEvent()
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
}
