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
            bodyMarkupSupported: true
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
                const t = Object.assign({}, root.times); t[n.id] = Date.now(); root.times = t;
                if (!n.transient && Popups.current !== "notifications") root.unread++;
                n.closed.connect(() => root.hide(n));
                if (!Settings.notifDnd || n.urgency === NotificationUrgency.Critical) root.show(n);
            }
        }
    }
}
