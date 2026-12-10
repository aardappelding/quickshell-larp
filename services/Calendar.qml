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

    function refresh(): void {
        if (listProc.running) return;
        root.loading = true;
        listProc.running = true;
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

    function createEvent(summary, startIso, endIso, description, location, allDay): void {
        const args = [
            root.pythonBin, root.scriptPath, "create",
            "--summary", summary,
            "--start", startIso,
            "--end", endIso,
            "--description", description || "",
            "--location", location || ""
        ];
        if (allDay) args.push("--all-day");
        runMutation(args);
    }

    function updateEvent(eventId, summary, startIso, endIso, description, location, allDay): void {
        const args = [
            root.pythonBin, root.scriptPath, "update",
            "--id", eventId,
            "--summary", summary,
            "--start", startIso,
            "--end", endIso,
            "--description", description || "",
            "--location", location || ""
        ];
        if (allDay) args.push("--all-day");
        runMutation(args);
    }

    function deleteEvent(eventId): void {
        runMutation([root.pythonBin, root.scriptPath, "delete", "--id", eventId]);
    }

    function runMutation(args): void {
        if (mutateProc.running) return;
        root.loading = true;
        mutateProc.command = args;
        mutateProc.running = true;
    }

    Process {
        id: listProc
        command: [root.pythonBin, root.scriptPath, "list"]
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
