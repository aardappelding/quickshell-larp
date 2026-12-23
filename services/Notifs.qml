pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config
import qs.services

// Built-in notification daemon. Turning it off in Settings releases the
// D-Bus name so another daemon (mako, dunst...) can take over.
Singleton {
    id: root

    // The notification center keeps this many; older ones go.
    readonly property int maxHistory: 200

    // Notifications currently shown as popups (newest first).
    property var popups: []

    // Everything still tracked by the server (the notification center), newest first.
    // Transient notifications (volume OSDs and such) are left out.
    readonly property var history: loader.item
        ? loader.item.trackedNotifications.values.filter(n => !n.transient).sort((a, b) => b.id - a.id)
        : []
    // New since the notification center was last opened.
    property int unread: 0
    // When each notification arrived (by id), for "5 min ago".
    property var times: ({})

    function markRead() { unread = 0; }
    function clearAll() {
        for (const n of history.slice()) n.dismiss();
        popups = [];
        unread = 0;
    }
    function clearApp(app) {
        for (const n of history.filter(x => (x.appName || "Notification") === app)) dismiss(n);
    }
    function timeOf(n) { return times[n.id] || 0; }

    function trim() {
        if (!loader.item) return;
        const all = loader.item.trackedNotifications.values.slice().sort((a, b) => a.id - b.id);
        for (const old of all.slice(0, Math.max(0, all.length - maxHistory))) old.expire();
    }

    // The body as plain text. Apps are told we don't read HTML (a picture in it would be
    // fetched from the internet), but some send it anyway: drop the tags they may use.
    function plain(body) {
        const chars = { lt: "<", gt: ">", quot: '"', apos: "'", "#39": "'", nbsp: " ", amp: "&" };
        return body.replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|p|img|span)(\s[^>]*)?\/?>/gi, "")
            .replace(/&(lt|gt|quot|apos|#39|nbsp|amp);/g, (m, name) => chars[name]);
    }

    function appAllowed(app) { return !Settings.notifMuted.includes(app); }
    function setAppAllowed(app, allowed) {
        const muted = Settings.notifMuted.filter(a => a !== app);
        Settings.notifMuted = allowed ? muted : muted.concat([app]);
        if (!allowed) clearApp(app);
    }
    function forgetApp(app) {
        Settings.notifApps = Settings.notifApps.filter(a => a !== app);
        Settings.notifMuted = Settings.notifMuted.filter(a => a !== app);
    }

    function show(n) {
        popups = [n].concat(popups.filter(p => p !== n)).slice(0, 6);
    }
    function hide(n) {
        popups = popups.filter(p => p !== n);
    }
    function dismiss(n) {
        hide(n);
        n.dismiss();
    }
    function test() {
        Quickshell.execDetached(["notify-send", "-a", "Quickshell", "-i", "dialog-information",
                                 "Test notification", "This is how notifications look."]);
    }

    LazyLoader {
        id: loader
        active: Settings.notifEnabled

        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: false
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true

            onNotification: (n) => {
                // Remember every app that sent something, for Settings > Notifications.
                const app = n.appName || "Notification";
                if (!Settings.notifApps.includes(app)) Settings.notifApps = Settings.notifApps.concat([app]);
                // Turned off for this app: not tracked, so it is dropped right away.
                if (Settings.notifMuted.includes(app)) return;
                n.tracked = true;
                const id = n.id;
                const t = Object.assign({}, root.times); t[id] = Date.now(); root.times = t;
                if (!n.transient && Popups.current !== "notifications") root.unread++;
                n.closed.connect(() => {
                    root.hide(n);
                    const left = Object.assign({}, root.times); delete left[id]; root.times = left;
                });
                Qt.callLater(root.trim); // it is in the list only after this
                if (!Settings.notifDnd || n.urgency === NotificationUrgency.Critical) root.show(n);
            }
        }
    }
}
