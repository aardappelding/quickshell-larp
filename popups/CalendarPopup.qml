import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../services/CalendarLogic.js" as Logic

BarPopup {
    id: popup
    name: "calendar"
    centered: true
    popupWidth: Math.round(380 * Fonts.scale)
    popupHeight: Math.round(590 * Fonts.scale)
    radius: Style.r(16)
    focusable: popup.shown && popup.editorOpen

    property date today: new Date()
    property date selectedDate: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()

    property bool editorOpen: false
    property string editingEventId: ""
    property string editingRecurringId: ""
    property bool editorUpdateSeries: true
    property bool editorAllDay: false

    // Waiting for the event in this editor to be saved. It closes when that worked;
    // otherwise it stays open with the error, so nothing typed is lost.
    property bool savingHere: false
    Connections {
        target: Calendar
        function onSaved() { if (popup.savingHere) { popup.savingHere = false; popup.editorOpen = false; } }
        function onSaveFailed() { popup.savingHere = false }
    }
    onEditorOpenChanged: { savingHere = false; Calendar.saveError = ""; }
    // How the event was when the editor opened: only what was changed is sent.
    property var opened: ({ rule: "", reminder: "", start: "" })

    // Recurrence state: "", "DAILY", "WEEKLY", "BIWEEKLY", "MONTHLY", "YEARLY" or "CUSTOM"
    property string editorRepeatFreq: ""
    property string editorCustomRule: ""
    // Recurrence end: "FOREVER", "COUNT", "UNTIL"
    property string editorRepeatEnd: "FOREVER"
    property string editorReminder: "default"
    property string editorColorId: ""

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var dayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] // weeks start on Monday

    readonly property var repeatPresets: [
        { key: "", label: "No repeat" },
        { key: "DAILY", label: "Daily" },
        { key: "WEEKLY", label: "Weekly" },
        { key: "BIWEEKLY", label: "Every 2 wks" },
        { key: "MONTHLY", label: "Monthly" },
        { key: "YEARLY", label: "Yearly" }
    ]

    readonly property var reminderPresets: [
        { key: "default", label: "Default alert" },
        { key: "none", label: "No alert" },
        { key: "10", label: "10m before" },
        { key: "30", label: "30m before" },
        { key: "60", label: "1h before" },
        { key: "1440", label: "1d before" }
    ]

    readonly property var colorChoices: ["", "9", "2", "5", "6", "11", "3", "7"]

    function shiftMonth(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
        Calendar.ensureMonthLoaded(viewYear, viewMonth);
    }
    function goToday() {
        today = new Date();
        selectedDate = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        viewYear = today.getFullYear();
        viewMonth = today.getMonth();
        Calendar.ensureMonthLoaded(viewYear, viewMonth);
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

    function repeatLabel() {
        const found = popup.repeatPresets.find(p => p.key === popup.editorRepeatFreq);
        return found ? found.label : "Custom";
    }
    function setRepeatFreq(key) {
        popup.editorRepeatFreq = key;
        if (popup.editorRepeatFreq !== "" && untilInput.text.trim() === "") {
            const base = startInput.text.trim().slice(0, 10) || Qt.formatDate(popup.selectedDate, "yyyy-MM-dd");
            const p = base.split("-").map(Number);
            untilInput.text = Qt.formatDate(new Date(p[0], p[1] + 2, p[2]), "yyyy-MM-dd");
        }
    }
    readonly property var repeatEndPresets: [
        { key: "FOREVER", label: "Forever" },
        { key: "COUNT", label: "Count" },
        { key: "UNTIL", label: "Until" }
    ]
    function reminderLabel() {
        const found = popup.reminderPresets.find(p => p.key === popup.editorReminder);
        return found ? found.label : popup.editorReminder + "m before";
    }

    function parseRruleIntoForm(rrule) {
        const f = Logic.parseRule(rrule);
        popup.editorRepeatFreq = f.freq;
        popup.editorRepeatEnd = f.end;
        popup.editorCustomRule = f.custom;
        countInput.text = f.count;
        untilInput.text = f.until;
    }

    function buildRruleString() {
        return Logic.buildRule({ freq: popup.editorRepeatFreq, end: popup.editorRepeatEnd, custom: popup.editorCustomRule,
                                 count: countInput.text, until: untilInput.text, allDay: popup.editorAllDay });
    }

    function openCreateForm() {
        const dayStr = Qt.formatDate(popup.selectedDate, "yyyy-MM-dd");
        popup.editingEventId = "";
        popup.editingRecurringId = "";
        popup.editorUpdateSeries = true;
        popup.editorAllDay = false;
        popup.editorReminder = "default";
        popup.editorColorId = "";
        popup.parseRruleIntoForm("");
        titleInput.text = "";
        startInput.text = dayStr + " 09:00";
        endInput.text = dayStr + " 10:00";
        locationInput.text = "";
        descInput.text = "";
        popup.editorOpen = true;
        titleInput.forceActiveFocus();
    }

    function openEditForm(ev) {
        popup.editingEventId = ev.id;
        popup.editingRecurringId = ev.recurringEventId || "";
        popup.editorUpdateSeries = true;
        popup.editorAllDay = !!ev.allDay;
        popup.editorReminder = ev.reminder || "default";
        popup.editorColorId = ev.colorId || "";
        popup.parseRruleIntoForm(ev.recurrence || "");
        titleInput.text = ev.summary || "";
        if (ev.allDay) {
            startInput.text = ev.start.slice(0, 10);
            endInput.text = ev.end.slice(0, 10);
        } else {
            startInput.text = ev.start.slice(0, 16).replace("T", " ");
            endInput.text = ev.end.slice(0, 16).replace("T", " ");
        }
        locationInput.text = ev.location || "";
        descInput.text = ev.description || "";
        popup.opened = { rule: popup.buildRruleString(), reminder: popup.editorReminder, start: startInput.text.slice(0, 10) };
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
        if (title === "" || Calendar.saving) return;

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

        const rrule = popup.buildRruleString();
        const loc = locationInput.text.trim();
        const desc = descInput.text.trim();

        const ev = { summary: title, start: startIso, end: endIso, description: desc, location: loc,
                     allDay: popup.editorAllDay, colorId: popup.editorColorId };
        popup.savingHere = true;
        if (popup.editingEventId === "") {
            Calendar.createEvent(Object.assign(ev, { recurrence: rrule, reminder: popup.editorReminder }));
            return;
        }
        ev.id = popup.editingEventId;
        ev.updateSeries = popup.editingRecurringId !== "" && popup.editorUpdateSeries;
        // The editor shows less than there is (one alert, simple rules), so sending these
        // back unchanged would lose the rest. A simple rule goes along with a new date.
        const moved = startIso.slice(0, 10) !== popup.opened.start && popup.editorRepeatFreq !== "CUSTOM";
        if (rrule !== popup.opened.rule || moved) ev.recurrence = rrule;
        if (popup.editorReminder !== popup.opened.reminder) ev.reminder = popup.editorReminder;
        Calendar.updateEvent(ev);
    }

    onShownChanged: {
        if (shown) {
            // Keep an event that is still being saved, or couldn't be.
            if (!popup.savingHere && Calendar.saveError === "") popup.editorOpen = false;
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
                font.family: Fonts.family; font.weight: Fonts.boldWeight; font.pointSize: 12 * Fonts.scale
                MouseArea { anchors.fill: parent; onClicked: popup.goToday() }
            }
            Pill { icon: "\uf054"; onClicked: popup.shiftMonth(1) }
            Pill { icon: "\uf021"; onClicked: Calendar.refresh() }
        }

        // Weekday names, with a column for week numbers on the left
        GridLayout {
            Layout.fillWidth: true
            columns: 8; columnSpacing: 0; rowSpacing: 0
            Text { Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignHCenter; text: "wk"; color: Theme.onSurfaceVariantColor; opacity: 0.6; font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale }
            Repeater {
                model: popup.dayNames
                Text {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: index >= 5 ? Theme.primary : Theme.onSurfaceVariantColor
                    font.family: Fonts.family; font.pointSize: 9 * Fonts.scale; font.weight: Fonts.boldWeight
                }
            }
        }

        // 6 weeks x (week number + 7 days) — fixed height so editing never stretches the calendar
        GridLayout {
            id: grid
            Layout.fillWidth: true
            Layout.preferredHeight: 186
            Layout.minimumHeight: 186
            Layout.maximumHeight: 186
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
                    readonly property var dayEvents: isWeekNum ? [] : Calendar.eventsForDate(date)
                    readonly property bool hasEvents: dayEvents.length > 0

                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.preferredWidth: 1; Layout.preferredHeight: 1

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height) - 4; height: width; radius: width / 2
                        visible: !cell.isWeekNum
                        color: cell.isToday ? Theme.primary : (cell.isSelected || hover.containsMouse) ? Theme.surfaceHigh : "transparent"
                        border.width: cell.isSelected && !cell.isToday ? 1 : 0
                        border.color: Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.isWeekNum ? popup.isoWeek(new Date(cell.date.getTime() + 86400000)) : cell.date.getDate()
                        font.family: Fonts.family
                        font.pointSize: (cell.isWeekNum ? 8 : 11) * Fonts.scale
                        font.weight: (cell.isToday || cell.isSelected) ? Fonts.boldWeight : Fonts.weight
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
                        color: cell.isToday ? Theme.onPrimaryColor : cell.hasEvents ? Calendar.colorHex(cell.dayEvents[0].colorId, Theme.primary) : Theme.primary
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
                    font.family: Fonts.family; font.pointSize: 10 * Fonts.scale; font.weight: Fonts.boldWeight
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
                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                wrapMode: Text.Wrap
            }

            ListView {
                id: eventList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: Calendar.eventsForDate(popup.selectedDate)

                Text {
                    anchors.centerIn: parent
                    visible: eventList.count === 0
                    text: "No events"
                    color: Theme.onSurfaceVariantColor
                    opacity: 0.6
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 10 * Fonts.scale
                }

                delegate: Rectangle {
                    required property var modelData
                    width: eventList.width
                    implicitHeight: cardLayout.implicitHeight + 20
                    radius: Style.r(12)
                    color: Theme.surfaceContainer

                    Rectangle {
                        width: 4
                        radius: Style.r(2)
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 6
                        color: Calendar.colorHex(modelData.colorId, Theme.primary)
                    }

                    ColumnLayout {
                        id: cardLayout
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 16
                        anchors.rightMargin: 10
                        anchors.topMargin: 10
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: modelData.summary
                            textFormat: Text.PlainText
                            color: Theme.onSurfaceColor
                            font.family: Fonts.family; font.pointSize: 10.5 * Fonts.scale; font.weight: Fonts.boldWeight
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: (modelData.location || "") !== ""
                            Layout.fillWidth: true
                            text: "\uf3c5 " + modelData.location
                            textFormat: Text.PlainText
                            color: Theme.onSurfaceVariantColor
                            font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9 * Fonts.scale
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: (modelData.allDay
                                    ? "\uf073 All day"
                                    : "\uf017 " + modelData.start.slice(11, 16) + " - " + modelData.end.slice(11, 16))
                                    + (modelData.recurringEventId || modelData.recurrence ? "  \uf01e" : "")
                                color: Theme.onSurfaceVariantColor
                                font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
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
                                onClicked: Calendar.deleteEvent(modelData.id, false)
                            }
                        }
                    }
                }
            }
        }

        // Inline Create / Edit Event form — all fields visible without scrolling
        ColumnLayout {
            visible: popup.editorOpen
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: popup.editingEventId === "" ? "New event" : "Edit event"
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.pointSize: 10 * Fonts.scale; font.weight: Fonts.boldWeight
                }

                Pill {
                    visible: popup.editingRecurringId !== ""
                    icon: "\uf01e"
                    text: popup.editorUpdateSeries ? "All events" : "This event"
                    onClicked: popup.editorUpdateSeries = !popup.editorUpdateSeries
                }

                SegmentedSwitch {
                    leftText: "Timed"
                    rightText: "All day"
                    rightSelected: popup.editorAllDay
                    onToggled: (right) => { if (right !== popup.editorAllDay) popup.toggleEditorAllDay() }
                }
            }

            // Title input
            Rectangle {
                Layout.fillWidth: true; height: 29; radius: Style.r(8)
                color: Theme.surfaceContainer
                border.width: titleInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                TextInput {
                    id: titleInput
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 8; anchors.rightMargin: 8
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                    clip: true
                    KeyNavigation.tab: startInput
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
                    Layout.fillWidth: true; height: 29; radius: Style.r(8)
                    color: Theme.surfaceContainer
                    border.width: startInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: startInput
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                        clip: true
                        KeyNavigation.tab: endInput
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 29; radius: Style.r(8)
                    color: Theme.surfaceContainer
                    border.width: endInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: endInput
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                        clip: true
                        KeyNavigation.tab: locationInput
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false
                    }
                }
            }

            // Repeat frequency + Repeat end condition
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Dropdown {
                    icon: "\uf01e"
                    model: popup.repeatPresets
                    currentKey: popup.editorRepeatFreq
                    text: popup.repeatLabel()
                    onSelected: (key) => popup.setRepeatFreq(key)
                }

                Dropdown {
                    visible: popup.editorRepeatFreq !== ""
                    icon: "\uf073"
                    model: popup.repeatEndPresets
                    currentKey: popup.editorRepeatEnd
                    onSelected: (key) => popup.editorRepeatEnd = key
                }

                Rectangle {
                    visible: popup.editorRepeatFreq !== "" && popup.editorRepeatEnd === "COUNT"
                    Layout.fillWidth: true; height: 29; radius: Style.r(8)
                    color: Theme.surfaceContainer
                    border.width: countInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: countInput
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                        inputMethodHints: Qt.ImhDigitsOnly
                        clip: true
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false

                        Text {
                            anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                            text: "10 times"
                            color: Theme.onSurfaceVariantColor; opacity: 0.5
                            font: countInput.font
                            visible: !countInput.text && !countInput.activeFocus
                        }
                    }
                }

                Rectangle {
                    visible: popup.editorRepeatFreq !== "" && popup.editorRepeatEnd === "UNTIL"
                    Layout.fillWidth: true; height: 29; radius: Style.r(8)
                    color: Theme.surfaceContainer
                    border.width: untilInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    TextInput {
                        id: untilInput
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        color: Theme.onSurfaceColor
                        font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                        clip: true
                        Keys.onReturnPressed: popup.saveEvent()
                        Keys.onEscapePressed: popup.editorOpen = false

                        Text {
                            anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                            text: "YYYY-MM-DD"
                            color: Theme.onSurfaceVariantColor; opacity: 0.5
                            font: untilInput.font
                            visible: !untilInput.text && !untilInput.activeFocus
                        }
                    }
                }
            }

            // Reminder + Event Color swatches
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Dropdown {
                    icon: "\uf0f3"
                    model: popup.reminderPresets
                    currentKey: popup.editorReminder
                    text: popup.reminderLabel()
                    onSelected: (key) => popup.editorReminder = key
                }

                Item { Layout.fillWidth: true }

                Row {
                    spacing: 5
                    Repeater {
                        model: popup.colorChoices
                        Rectangle {
                            required property string modelData
                            width: 16; height: 16; radius: 8
                            color: Calendar.colorHex(modelData, Theme.primary)
                            border.width: popup.editorColorId === modelData ? 2 : 0
                            border.color: Theme.onSurfaceColor

                            MouseArea {
                                anchors.fill: parent
                                onClicked: popup.editorColorId = modelData
                            }
                        }
                    }
                }
            }

            // Location input
            Rectangle {
                Layout.fillWidth: true; height: 29; radius: Style.r(8)
                color: Theme.surfaceContainer
                border.width: locationInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                TextInput {
                    id: locationInput
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 8; anchors.rightMargin: 8
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                    clip: true
                    KeyNavigation.tab: descInput
                    Keys.onReturnPressed: popup.saveEvent()
                    Keys.onEscapePressed: popup.editorOpen = false

                    Text {
                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                        text: "Location (optional)"
                        color: Theme.onSurfaceVariantColor; opacity: 0.5
                        font: locationInput.font
                        visible: !locationInput.text && !locationInput.activeFocus
                    }
                }
            }

            // Description input
            Rectangle {
                Layout.fillWidth: true; height: 29; radius: Style.r(8)
                color: Theme.surfaceContainer
                border.width: descInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                TextInput {
                    id: descInput
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 8; anchors.rightMargin: 8
                    color: Theme.onSurfaceColor
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 9.5 * Fonts.scale
                    clip: true
                    KeyNavigation.tab: titleInput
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

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Calendar.saveError !== "" ? "Not saved: " + Calendar.saveError : ""
                    textFormat: Text.PlainText
                    color: Theme.danger
                    font.family: Fonts.family; font.weight: Fonts.weight; font.pointSize: 8 * Fonts.scale
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Pill {
                    icon: "\uf00c"
                    text: popup.savingHere ? "Saving..." : "Save"
                    onClicked: popup.saveEvent()
                }
            }
        }

        // Bottom Today pill — hidden while editing so Cancel/Save sits cleanly at the bottom
        Pill {
            visible: !popup.editorOpen
            Layout.alignment: Qt.AlignHCenter
            icon: "\uf073"
            text: Qt.formatDate(popup.today, "dddd d MMMM")
            onClicked: popup.goToday()
        }
    }
}
