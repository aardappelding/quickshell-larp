pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string pythonBin: Quickshell.shellPath(".venv/bin/python")
    readonly property string scriptPath: Quickshell.shellPath("scripts/gcal_sync.py")
    property var events: []
    property bool loading: false
    property string lastError: ""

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

    function refresh(): void {
        if (listProc.running) return;
        if (root.rangeStartIso === "" || root.rangeEndIso === "") {
            const win = root.defaultWindow();
            root.rangeStartIso = win.start;
            root.rangeEndIso = win.end;
        }
        root.loading = true;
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

    function eventsForDate(dateObj): var {
        const target = Qt.formatDate(dateObj, "yyyy-MM-dd");
        return root.events.filter(ev => {
            const startDay = ev.start.slice(0, 10);
            const endDay = ev.end.slice(0, 10);
            return ev.allDay
                ? (target >= startDay && target < endDay)
                : (target >= startDay && target <= endDay);
        });
    }

    function createEvent(summary, startIso, endIso, description, location, allDay, recurrence, reminder, colorId): void {
        const args = [
            root.pythonBin, root.scriptPath, "create",
            "--summary", summary,
            "--start", startIso,
            "--end", endIso,
            "--description", description || "",
            "--location", location || "",
            "--recurrence", recurrence || "",
            "--reminder", reminder || "default",
            "--color-id", colorId || ""
        ];
        if (allDay) args.push("--all-day");
        runMutation(args);
    }

    function updateEvent(eventId, summary, startIso, endIso, description, location, allDay, recurrence, reminder, colorId, updateSeries): void {
        const args = [
            root.pythonBin, root.scriptPath, "update",
            "--id", eventId,
            "--summary", summary,
            "--start", startIso,
            "--end", endIso,
            "--description", description || "",
            "--location", location || "",
            "--recurrence", recurrence || "",
            "--reminder", reminder || "default",
            "--color-id", colorId || ""
        ];
        if (allDay) args.push("--all-day");
        if (updateSeries) args.push("--update-series");
        runMutation(args);
    }

    function deleteEvent(eventId, deleteSeries): void {
        const args = [root.pythonBin, root.scriptPath, "delete", "--id", eventId];
        if (deleteSeries) args.push("--delete-series");
        runMutation(args);
    }

    function runMutation(args): void {
        if (mutateProc.running) return;
        root.loading = true;
        mutateProc.command = args;
        mutateProc.running = true;
    }

    Process {
        id: listProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    const data = JSON.parse(this.text);
                    if (data.ok) {
                        root.events = data.events;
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
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    if (data.ok) {
                        root.lastError = "";
                        root.refresh();
                    } else {
                        root.loading = false;
                        root.lastError = data.error || "Update failed";
                    }
                } catch (e) {
                    root.loading = false;
                    root.lastError = "Invalid response from gcal_sync.py";
                }
            }
        }
    }

    Timer {
        interval: 300000 // Auto-sync every 5 minutes
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
