pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

// Built-in notification daemon. Turning it off in Settings releases the
// D-Bus name so another daemon (mako, dunst...) can take over.
Singleton {
    id: root

    // Notifications currently shown as popups (newest first).
    property var popups: []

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
        active: Settings.notifEnabled

        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true

            onNotification: (n) => {
                n.tracked = true;
                n.closed.connect(() => root.hide(n));
                if (!Settings.notifDnd || n.urgency === NotificationUrgency.Critical) root.show(n);
            }
        }
    }
}
