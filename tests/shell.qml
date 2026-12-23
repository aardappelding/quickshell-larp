import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "services/CalendarLogic.js" as Logic

// The tests that run.sh starts in place of the real shell.
ShellRoot {
    id: root
    readonly property string home: Quickshell.env("HOME")

    FileView { id: calls; path: Quickshell.env("STUB_LOG"); blockAllReads: true; printErrors: false }
    FileView { id: reply; path: Quickshell.env("STUB_REPLY"); blockWrites: true; printErrors: false }
    // Calls of one stubbed command so far, each a list of its arguments.
    function called(name) {
        calls.reload(); calls.waitForJob();
        return calls.text().split("\n").map(l => l.split("\t")).filter(l => l[0] === name).map(l => l.slice(1));
    }
    function check(name, got, want) {
        const g = JSON.stringify(got), w = JSON.stringify(want);
        console.info(g === w ? "PASS " + name : "FAIL " + name + ": got " + g + ", want " + w);
    }

    Process { id: shell; property var then: null; stdout: StdioCollector { id: shellOut }
        onExited: Qt.callLater(() => shell.then(shellOut.text.trim())) }
    function sh(script, then) { shell.then = then; shell.command = ["sh", "-c", script]; shell.running = true; }
    Timer { id: later; property var then: null; onTriggered: then() }
    function wait(ms, then) { later.then = then; later.interval = ms; later.restart(); }

    function event(o) { return Object.assign({ id: "e", start: "", end: "", allDay: false, summary: "x", location: "", reminders: [], colorId: "" }, o); }
    function iso(ms) { return new Date(ms).toISOString(); }

    readonly property var tests: [
        next => {
            const id = (make, model, serial) => Displays.outputId({ make: make, model: model, serial: serial, name: "DP-1" });
            check("normal monitor keeps its name", id("BOE", "0x0AE0", "Unknown"), "BOE 0x0AE0 Unknown");
            check("monitor name with a quote is not used", id("Acer", '";exec  touch', 'pwned;"'), "DP-1");
            check("monitor name with a variable is not used", id("Acer", "$term", "1"), "DP-1");
            check("monitor name with a line break is not used", id("Acer", "a\nexec x", "1"), "DP-1");
            next();
        },
        next => {
            const keep = (rule, change) => { const f = Logic.parseRule(rule); return Logic.buildRule(Object.assign({ allDay: false }, f, change || {})); };
            check("simple weekly rule", keep("RRULE:FREQ=WEEKLY"), "RRULE:FREQ=WEEKLY");
            check("every two weeks", keep("RRULE:FREQ=WEEKLY;INTERVAL=2"), "RRULE:FREQ=WEEKLY;INTERVAL=2");
            check("several weekdays survive", keep("RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR"), "RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR");
            check("second Tuesday survives", keep("RRULE:FREQ=MONTHLY;BYDAY=2TU"), "RRULE:FREQ=MONTHLY;BYDAY=2TU");
            check("every three weeks survives", keep("RRULE:FREQ=WEEKLY;INTERVAL=3"), "RRULE:FREQ=WEEKLY;INTERVAL=3");
            check("custom rule can get an end", keep("RRULE:FREQ=WEEKLY;BYDAY=MO,WE;COUNT=4", { end: "COUNT", count: "8" }), "RRULE:FREQ=WEEKLY;BYDAY=MO,WE;COUNT=8");
            check("custom rule can be replaced", keep("RRULE:FREQ=WEEKLY;BYDAY=MO,WE", { freq: "DAILY" }), "RRULE:FREQ=DAILY");
            check("one weekday follows the start date", keep("RRULE:FREQ=WEEKLY;WKST=MO;BYDAY=WE"), "RRULE:FREQ=WEEKLY");
            check("until a date", keep("RRULE:FREQ=DAILY;UNTIL=20270105T225959Z"), "RRULE:FREQ=DAILY;UNTIL=20270105T235959Z");
            check("no rule", keep(""), "");
            next();
        },
        next => {
            const map = Logic.dayMap([
                { id: "a", start: "2026-12-30T10:00:00+01:00", end: "2027-01-01T09:00:00+01:00", allDay: false },
                { id: "b", start: "2026-12-31", end: "2027-01-01", allDay: true }]);
            const ids = d => (map[d] || []).map(e => e.id).join("");
            check("events per day", ["2026-12-29", "2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02"].map(ids), ["", "a", "ab", "a", ""]);
            next();
        },
        next => {
            reply.setText('{"ok": true, "event": {}}');
            let saved = 0, failed = 0;
            Calendar.saved.connect(() => saved++);
            Calendar.saveFailed.connect(() => failed++);
            Calendar.updateEvent({ id: "-id", summary: "-dentist", start: "2026-12-24T09:00:00", end: "2026-12-24T10:00:00", description: "- a", location: "", allDay: false, colorId: "" });
            wait(600, () => {
                const args = called("python").find(a => a[1] === "update") || [];
                check("title that starts with a dash", args.filter(a => a.startsWith("--summary")), ["--summary=-dentist"]);
                check("untouched repeat rule is not sent", args.some(a => a.startsWith("--recurrence")), false);
                check("untouched alert is not sent", args.some(a => a.startsWith("--reminder")), false);
                check("save reported", [saved, failed], [1, 0]);
                reply.setText('{"ok": false, "error": "offline"}');
                Calendar.deleteEvent("x", false);
                wait(600, () => { check("failed save reported", [saved, failed, Calendar.saveError], [1, 1, "offline"]); next(); });
            });
        },
        next => {
            const now = Date.now();
            Calendar.events = [event({ id: "due", summary: "- dentist", reminders: [10], start: iso(now + 9 * 60000), end: iso(now + 60 * 60000) })];
            wait(300, () => {
                const sent = called("notify-send").find(a => a.includes("- dentist")) || [];
                check("reminder title is not read as an option", sent.indexOf("--") >= 0 && sent.indexOf("--") < sent.indexOf("- dentist"), true);
                const file = Quickshell.statePath("calendar-reminders.json");
                Calendar.events = [event({ id: "old", reminders: [10], start: iso(now - 20 * 86400000), end: iso(now - 20 * 86400000 + 3600000) })];
                wait(300, () => sh("stat -c %y '" + file + "'", before => {
                    Calendar.checkReminders();
                    wait(300, () => sh("stat -c %y '" + file + "'", after => { check("old events don't rewrite the reminder file", after, before); next(); }));
                }));
            });
        },
        next => {
            sh("mv '" + Quickshell.shellPath(".venv") + "' '" + Quickshell.shellPath(".gone") + "'", () => {
                Calendar.refresh();
                wait(500, () => {
                    check("not syncing forever without the Python environment", Calendar.loading, false);
                    next();
                });
            });
        },
        next => {
            let given = "";
            Wifi.connect({ name: "Home", ssid: "Home", connected: false, connectWithPsk: key => given = key }, "hunter22");
            wait(300, () => {
                check("Wi-Fi password is not on a command line", called("nmcli").some(a => a.includes("hunter22")), false);
                check("Wi-Fi password goes to NetworkManager", given, "hunter22");
                next();
            });
        },
        next => {
            const dir = Clipboard.cacheDir;
            const fill = "mkdir -p '" + dir + "' && cd '" + dir + "' && echo x > 1.png && echo x > 2.png && echo keep > note.txt";
            // It tidies up once when it starts: let that pass.
            wait(800, () => sh(fill, () => {
                Clipboard.remove({ line: "1\t[[ binary data 1 KiB png 1x1 ]]", id: "1", isImage: true, thumb: dir + "/1.png" });
                wait(300, () => sh("ls '" + dir + "'", left => {
                    check("removing one image deletes its preview", left, "2.png\nnote.txt");
                    Clipboard.clear();
                    wait(300, () => sh("ls '" + dir + "'", rest => { check("clearing deletes the previews", rest, "note.txt"); next(); }));
                }));
            }));
        },
        next => {
            for (let i = 1; i <= 50; i++) SystemState.setVolume(i);
            wait(700, () => {
                const sets = called("pactl").filter(a => a[0] === "set-sink-volume");
                check("a slider drag starts few programs", sets.length <= 5, true);
                check("a slider drag ends on the last value", (sets[sets.length - 1] || [])[2], "50%");
                next();
            });
        },
        next => {
            check("notification text without markup", Notifs.plain('<b>Hi</b> <img src="http://x/y.png" alt="z"/>a &lt;b&gt; &amp;amp;<br>c'), "Hi a <b> &amp;\nc");
            check("less-than signs are left alone", Notifs.plain("1 < 2 and <3"), "1 < 2 and <3");
            check("cpu, memory and clock have values", [Number(SystemState.cpuStr) >= 0, Number(SystemState.memStr) > 0, /\d\d:\d\d/.test(SystemState.timeStr)], [true, true, true]);
            const polled = ["nmcli", "bluetoothctl", "brightnessctl", "pactl", "date", "vmstat", "free"];
            const count = () => polled.reduce((n, c) => n + called(c).length, 0);
            const before = count();
            wait(8000, () => { check("no programs started while idle for 8 s", count() - before, 0); next(); });
        }
    ]
    function runFrom(i) {
        if (i >= tests.length) { console.info("DONE all tests"); Qt.quit(); return; }
        try { tests[i](() => runFrom(i + 1)); }
        catch (e) { console.info("FAIL group " + (i + 1) + " stopped: " + e); runFrom(i + 1); }
    }
    Timer { running: true; interval: 3500; onTriggered: root.runFrom(0) }
}
