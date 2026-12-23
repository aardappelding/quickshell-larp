pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "CalendarLogic.js" as Logic

Singleton {
    id: root

    readonly property string pythonBin: Quickshell.shellPath(".venv/bin/python")
    readonly property string scriptPath: Quickshell.shellPath("scripts/gcal_sync.py")
    property var events: []
    readonly property bool loading: listProc.running || mutateProc.running
    property string lastError: ""

    // Saving or deleting an event. The editor stays open until saved().
    readonly property bool saving: mutateProc.running
    property string saveError: ""
    signal saved()
    signal saveFailed()

    // Track loaded date bounds so browsing far past/future months auto-fetches
    property string rangeStartIso: ""
    property string rangeEndIso: ""

    readonly property var eventColors: ({
        "1": "#7986cb",  // Lavender
        "2": "#33b679",  // Sage
        "3": "#8e24aa",  // Grape
        "4": "#e67c73",  // Flamingo
        "5": "#f6bf26",  // Banana
        "6": "#f4511e",  // Tangerine
        "7": "#039be5",  // Peacock
        "8": "#616161",  // Graphite
        "9": "#3f51b5",  // Blueberry
        "10": "#0b8043", // Basil
        "11": "#d50000"  // Tomato
    })

    function colorHex(colorId, fallbackColor): string {
        return root.eventColors[colorId] || fallbackColor;
    }

    function defaultWindow(): var {
        const now = new Date();
        const start = new Date(now.getFullYear() - 1, now.getMonth(), 1);
        const end = new Date(now.getFullYear() + 2, now.getMonth() + 1, 0);
        return {
            start: Qt.formatDate(start, "yyyy-MM-dd") + "T00:00:00",
            end: Qt.formatDate(end, "yyyy-MM-dd") + "T23:59:59"
        };
    }

    property bool refreshAgain: false
    function refresh(): void {
        // The running sync may have missed what this one is for: go again after it.
        if (listProc.running) { root.refreshAgain = true; return; }
        if (root.rangeStartIso === "" || root.rangeEndIso === "") {
            const win = root.defaultWindow();
            root.rangeStartIso = win.start;
            root.rangeEndIso = win.end;
        }
        listProc.command = [
            root.pythonBin, root.scriptPath, "list",
            "--time-min", root.rangeStartIso,
            "--time-max", root.rangeEndIso
        ];
        listProc.running = true;
    }

    function ensureMonthLoaded(year, month): void {
        const monthStart = Qt.formatDate(new Date(year, month, 1), "yyyy-MM-dd") + "T00:00:00";
        const monthEnd = Qt.formatDate(new Date(year, month + 1, 0), "yyyy-MM-dd") + "T23:59:59";

        if (root.rangeStartIso === "" || root.rangeEndIso === "") {
            root.refresh();
            return;
        }

        let expanded = false;
        if (monthStart < root.rangeStartIso) {
            root.rangeStartIso = Qt.formatDate(new Date(year - 1, month, 1), "yyyy-MM-dd") + "T00:00:00";
            expanded = true;
        }
        if (monthEnd > root.rangeEndIso) {
            root.rangeEndIso = Qt.formatDate(new Date(year + 1, month + 1, 0), "yyyy-MM-dd") + "T23:59:59";
            expanded = true;
        }
        if (expanded) {
            root.refresh();
        }
    }

    readonly property var byDay: Logic.dayMap(events)
    function eventsForDate(dateObj): var {
        return root.byDay[Qt.formatDate(dateObj, "yyyy-MM-dd")] || [];
    }

    // ev: { id (not for a new one), summary, start, end, description, location, allDay, recurrence,
    //       reminder, colorId, updateSeries }. Anything left out of an update is not changed.
    function createEvent(ev): void { runMutation(Logic.eventArgs("create", ev)) }
    function updateEvent(ev): void { runMutation(Logic.eventArgs("update", ev)) }
    function deleteEvent(eventId, deleteSeries): void {
        runMutation(["delete", "--id=" + eventId].concat(deleteSeries ? ["--delete-series"] : []));
    }

    function runMutation(args): void {
        if (mutateProc.running) return;
        root.saveError = "";
        mutateProc.output = "";
        mutateProc.command = [root.pythonBin, root.scriptPath].concat(args);
        mutateProc.running = true;
    }
    function mutationDone(): void {
        let data = null;
        try { data = JSON.parse(mutateProc.output); } catch (e) {}
        if (data && data.ok) {
            root.lastError = "";
            root.saved();
            root.refresh();
            return;
        }
        root.saveError = data ? data.error || "Update failed"
            : mutateErr.text.trim().split("\n").pop() || "Google Calendar is not set up, see the README.";
        root.lastError = root.saveError;
        root.saveFailed();
    }

    // running also turns off when the program could not be started at all.
    Process {
        id: listProc
        property string shown: ""
        onRunningChanged: if (!running && root.refreshAgain) { root.refreshAgain = false; Qt.callLater(root.refresh); }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    if (data.ok) {
                        // Mostly nothing changed: leave the list alone then.
                        if (this.text !== listProc.shown) root.events = data.events || [];
                        listProc.shown = this.text;
                        root.lastError = "";
                    } else {
                        root.lastError = data.error || "Sync failed";
                    }
                } catch (e) {
                    root.lastError = "Invalid JSON from gcal_sync.py";
                }
            }
        }
    }

    Process {
        id: mutateProc
        property string output: ""
        onRunningChanged: if (!running) Qt.callLater(root.mutationDone)
        stdout: StdioCollector { onStreamFinished: mutateProc.output = this.text }
        stderr: StdioCollector { id: mutateErr }
    }

    // ---- Reminder notifications ----
    // Each event lists its popup alert times in minutes before the start
    // (its own alerts, or the calendar's defaults). When one comes due a
    // desktop notification is sent. Sent reminders are remembered in the
    // state folder so restarts don't repeat them; alerts more than
    // 15 minutes overdue (e.g. the computer was off) are skipped.
    readonly property int lateLimitMs: 15 * 60000

    function eventStart(ev): var {
        if (ev.allDay) {
            const p = ev.start.slice(0, 10).split("-").map(Number);
            return new Date(p[0], p[1] - 1, p[2]);
        }
        return new Date(ev.start);
    }

    function reminderText(ev, start, now): string {
        const mins = Math.round((start - now) / 60000);
        let when;
        if (ev.allDay) {
            const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
            const days = Math.round((start - today) / 86400000);
            when = days <= 0 ? "Today (all day)" : days === 1 ? "Tomorrow (all day)" : Qt.formatDate(start, "dddd d MMMM") + " (all day)";
        } else {
            const at = Qt.formatTime(start, Settings.use24h ? "HH:mm" : "h:mm AP");
            if (mins <= 0) when = "Now · " + at;
            else if (mins < 60) when = "In " + mins + " min · " + at;
            else if (mins < 1440 && start.getDate() === now.getDate()) when = "Today at " + at;
            else if (mins < 2880) when = "Tomorrow at " + at;
            else when = Qt.formatDate(start, "ddd d MMM") + " at " + at;
        }
        return when + (ev.location ? "\n" + ev.location : "");
    }

    function checkReminders(): void {
        if (!reminderState.loaded) return;
        const now = new Date();
        const sent = Object.assign({}, reminderStore.sent || {});
        let changed = false;
        // Events that started more than two days ago are done.
        const cutoff = now.getTime() - 2 * 86400000;

        for (const ev of root.events) {
            const mins = ev.reminders || [];
            if (mins.length === 0) continue;
            const start = root.eventStart(ev);
            if (isNaN(start) || start.getTime() < cutoff) continue;
            for (const m of mins) {
                const due = start.getTime() - m * 60000;
                const key = ev.id + "|" + m;
                if (now.getTime() < due || sent[key]) continue;
                sent[key] = start.getTime();
                changed = true;
                if (now.getTime() - due > root.lateLimitMs) continue;
                Quickshell.execDetached(["notify-send", "-a", "Calendar", "-i", "x-office-calendar", "--",
                                         ev.summary || "(No title)", root.reminderText(ev, start, now)]);
            }
        }

        // Forget the reminders of those.
        for (const k of Object.keys(sent)) if (sent[k] < cutoff) { delete sent[k]; changed = true; }
        if (changed) reminderStore.sent = sent;
    }

    FileView {
        id: reminderState
        property bool loaded: false
        path: Quickshell.statePath("calendar-reminders.json")
        onAdapterUpdated: writeAdapter()
        onLoaded: { loaded = true; root.checkReminders(); }
        onLoadFailed: { loaded = true; writeAdapter(); }
        JsonAdapter {
            id: reminderStore
            property var sent: ({})
        }
    }

    onEventsChanged: checkReminders()
    Timer { interval: 20000; running: true; repeat: true; onTriggered: root.checkReminders() }

    Timer {
        interval: 300000 // Auto-sync every 5 minutes
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
