pragma Singleton
import QtQuick
import Quickshell
import qs.config

// Installed applications for the launcher: search, pins and how often each is used.
Singleton {
    id: root

    readonly property string terminal: "alacritty"

    readonly property var all: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase()))

    function isPinned(app) { return Settings.launcherPins.includes(app.id); }
    function togglePin(app) {
        const pins = Settings.launcherPins.filter(id => id !== app.id);
        Settings.launcherPins = isPinned(app) ? pins : pins.concat([app.id]);
    }
    function uses(app) { return Settings.launcherUsage[app.id] || 0; }

    function launch(app) {
        const usage = Object.assign({}, Settings.launcherUsage);
        usage[app.id] = (usage[app.id] || 0) + 1;
        Settings.launcherUsage = usage;
        if (app.runInTerminal) Quickshell.execDetached([root.terminal, "-e"].concat(app.command));
        else app.execute();
    }

    function icon(name) {
        return Quickshell.iconPath(name || "", "application-x-executable");
    }
    // Icon for a window's app id (e.g. "firefox", "org.gnome.Nautilus").
    function iconForAppId(appId) {
        const entry = appId ? DesktopEntries.heuristicLookup(appId) : null;
        return icon(entry ? entry.icon : appId);
    }
    function nameForAppId(appId) {
        const entry = appId ? DesktopEntries.heuristicLookup(appId) : null;
        return entry ? entry.name : appId;
    }

    // How well `app` matches `q` (lower case); 0 = no match.
    function score(app, q) {
        const name = app.name.toLowerCase();
        if (name === q) return 100;
        if (name.startsWith(q)) return 80;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 65;
        if (name.includes(q)) return 50;
        const extra = [app.genericName, app.comment, app.id].concat(app.keywords || []).join(" ").toLowerCase();
        if (extra.includes(q)) return 30;
        // Letters in order, e.g. "lbo" for LibreOffice
        let i = 0;
        for (const c of name) if (c === q[i]) i++;
        return i === q.length ? 15 : 0;
    }

    // Empty query: pinned apps first (in pin order), then the rest by use and name.
    function search(query) {
        const q = query.trim().toLowerCase();
        if (q === "") {
            const pinned = Settings.launcherPins.map(id => all.find(a => a.id === id)).filter(a => a);
            const rest = all.filter(a => !isPinned(a))
                .sort((a, b) => uses(b) - uses(a) || a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
            return pinned.concat(rest);
        }
        return all.map(a => ({ a: a, s: score(a, q) }))
            .filter(x => x.s > 0)
            .map(x => ({ a: x.a, s: x.s + Math.min(10, uses(x.a)) + (isPinned(x.a) ? 5 : 0) }))
            .sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
            .map(x => x.a);
    }
}
