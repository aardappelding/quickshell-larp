.pragma library

// The parts of the calendar that only work on data: repeat rules, script arguments
// and which events fall on which day.

// A repeat rule (RRULE) as the editor shows it:
//   freq   "", "DAILY", "WEEKLY", "BIWEEKLY", "MONTHLY", "YEARLY" or "CUSTOM" for rules the
//          editor has no choice for (several weekdays, every third week...)
//   end    "FOREVER", "COUNT" or "UNTIL", with count / until (yyyy-MM-dd)
//   custom the rule without its end, so a custom one can be saved as it was
function parseRule(rrule) {
    const f = { freq: "", end: "FOREVER", count: "10", until: "", custom: "" };
    if (!rrule) return f;
    const parts = {}, kept = [];
    for (const pair of rrule.replace(/^RRULE:/, "").split(";")) {
        const i = pair.indexOf("=");
        if (i < 0) continue;
        parts[pair.slice(0, i)] = pair.slice(i + 1);
        if (!/^(COUNT|UNTIL)=/.test(pair)) kept.push(pair);
    }
    f.custom = kept.join(";");

    const interval = parseInt(parts.INTERVAL || "1", 10);
    // One plain weekday or day of the month only repeats what the start date says.
    const extra = Object.keys(parts).filter(k => !["FREQ", "INTERVAL", "COUNT", "UNTIL", "WKST"].includes(k)
        && !(k === "BYDAY" && parts.FREQ === "WEEKLY" && /^[A-Z]{2}$/.test(parts[k]))
        && !(k === "BYMONTHDAY" && parts.FREQ === "MONTHLY" && /^\d+$/.test(parts[k])));
    if (extra.length > 0) f.freq = "CUSTOM";
    else if (parts.FREQ === "WEEKLY" && interval === 2) f.freq = "BIWEEKLY";
    else if (interval === 1 && ["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].includes(parts.FREQ)) f.freq = parts.FREQ;
    else f.freq = "CUSTOM";

    if (parts.COUNT) { f.end = "COUNT"; f.count = parts.COUNT; }
    else if (/^\d{8}/.test(parts.UNTIL || "")) {
        f.end = "UNTIL";
        f.until = parts.UNTIL.replace(/^(\d{4})(\d\d)(\d\d).*$/, "$1-$2-$3");
    }
    return f;
}

function buildRule(f) {
    if (f.freq === "") return "";
    let rule = "RRULE:" + (f.freq === "CUSTOM" ? f.custom : f.freq === "BIWEEKLY" ? "FREQ=WEEKLY;INTERVAL=2" : "FREQ=" + f.freq);
    if (f.end === "COUNT") rule += ";COUNT=" + Math.max(1, parseInt(f.count, 10) || 10);
    else if (f.end === "UNTIL") {
        const digits = f.until.trim().replace(/-/g, "").slice(0, 8);
        if (digits.length === 8) rule += ";UNTIL=" + digits + (f.allDay ? "" : "T235959Z");
    }
    return rule;
}

// Arguments for gcal_sync.py. Written as --name=value, or a title like "-dentist" is
// taken for an option. What is left out (undefined) stays as it is in the calendar.
function eventArgs(command, ev) {
    const args = [command];
    const names = { id: "id", summary: "summary", start: "start", end: "end", description: "description",
                    location: "location", recurrence: "recurrence", reminder: "reminder", colorId: "color-id" };
    for (const k in names) if (ev[k] !== undefined) args.push("--" + names[k] + "=" + ev[k]);
    if (ev.allDay) args.push("--all-day");
    if (ev.updateSeries) args.push("--update-series");
    return args;
}

// "yyyy-MM-dd" -> the events on that day. An all-day event ends the day before its end date.
function dayMap(events) {
    const map = {};
    for (const ev of events) {
        const last = ev.end.slice(0, 10), day = new Date(ev.start.slice(0, 10) + "T00:00:00Z");
        for (let n = 0; n < 4000 && !isNaN(day); n++) {
            const key = day.toISOString().slice(0, 10);
            if (ev.allDay ? key >= last : key > last) break;
            (map[key] = map[key] || []).push(ev);
            day.setUTCDate(day.getUTCDate() + 1);
        }
    }
    return map;
}
