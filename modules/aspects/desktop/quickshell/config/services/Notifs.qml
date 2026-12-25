pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core

// The notification daemon. `popups` are the cards currently floating on screen,
// `history` is everything that hasn't been dismissed yet (newest first).
Singleton {
    id: root

    property bool dnd: false
    property int unread: 0
    // notification id -> { notif, arrival, unseen, popup }
    property var states: ({})
    property var touchQueue: []

    // An already-visible popup was updated by its app: restart its countdown
    signal popupTouched(var n)
    property var popups: []           // Notification objects, newest first

    readonly property int count: server.trackedNotifications.values.length
    readonly property var history: {
        const v = server.trackedNotifications.values;
        const out = [];
        for (let i = v.length - 1; i >= 0; i--)
            out.push(v[i]);
        return out;
    }

    // Hides the popup only; the notification stays in the history
    function hidePopup(n) {
        popups = popups.filter(p => p !== n);
        const s = states[n.id];
        if (s && s.notif === n)
            s.popup = false;
    }

    // Removes the notification for good
    function dismiss(n) {
        hidePopup(n);
        n.dismiss();
    }
    function showPopup(n) {
        const s = states[n.id];
        if (!s || s.notif !== n)
            return;
        // Do Not Disturb silences popups, except critical ones
        if (dnd && n.urgency !== NotificationUrgency.Critical)
            return;
        let arr = [n].concat(popups.filter(p => p !== n));
        if (arr.length > Config.notifMaxPopups) {
            // Dropped popups are still in history, but an update must not
            // bring them back on screen.
            arr.slice(Config.notifMaxPopups).forEach(p => {
                const ps = states[p.id];
                if (ps && ps.notif === p)
                    ps.popup = false;
            });
            arr = arr.slice(0, Config.notifMaxPopups);
        }
        popups = arr;
        s.popup = true;
    }

    function dismissPopups() {
        popups.forEach(n => {
            markSeen(n);   // you saw them, so they don't count as unread
            const s = states[n.id];
            if (s && s.notif === n)
                s.popup = false;
        });
        popups = [];
    }

    function clearAll() {
        popups = [];
        const all = history;
        all.forEach(n => n.dismiss());
        markRead();
    }
    // Keeps only the newest Config.notifMaxHistory notifications (values are oldest first)
    function trimHistory() {
        const v = server.trackedNotifications.values;
        const extra = v.length - Config.notifMaxHistory;
        if (extra <= 0)
            return;
        const oldest = [];
        for (let i = 0; i < extra; i++)
            oldest.push(v[i]);
        oldest.forEach(o => dismiss(o));
    }

    function setSeen(id, seen) {
        const s = states[id];
        if (!s || s.unseen === !seen)
            return;
        s.unseen = !seen;
        recountUnread();
    }
    function recountUnread() {
        let count = 0;
        for (const id in states)
            if (states[id].unseen)
                count++;
        unread = count;
    }
    function markSeen(n) {
        setSeen(n.id, true);
    }
    function markRead() {
        for (const id in states)
            states[id].unseen = false;
        unread = 0;
    }

    // Apps replace notifications in place (progress, status updates). Several properties
    // change together, so collect them briefly and handle the update once.
    function touch(n) {
        if (touchQueue.indexOf(n) < 0)
            touchQueue.push(n);
        touchTimer.restart();
    }
    function refreshPopup(n) {
        const s = states[n.id];
        if (!s || s.notif !== n)
            return;
        // Only a popup that is still on screen is touched. Once it has been
        // hidden, expired, dropped, or suppressed, an app update changes the
        // history entry silently: it must not bring the popup back or mark an
        // already-read notification unread again.
        if (s.popup && popups.indexOf(n) >= 0)
            popupTouched(n);
        // notifymuch keeps a single notification alive in its daemon and
        // updates it for every new email. Once that popup has expired, those
        // updates would otherwise only edit the history entry and the user
        // would never see a popup for subsequent mail.
        else if (n.appName === "notifymuch")
            showPopup(n);
    }

    function age(n) {
        const state = states[n.id];
        const t = state && state.notif === n ? state.arrival : 0;
        if (!t)
            return "";
        const sec = Math.floor((Date.now() - t) / 1000);
        if (sec < 60)
            return "now";
        if (sec < 3600)
            return Math.floor(sec / 60) + "m";
        if (sec < 86400)
            return Math.floor(sec / 3600) + "h";
        return Math.floor(sec / 86400) + "d";
    }

    NotificationServer {
        id: server

        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;                 // without this the notification is dropped
            const id = n.id;
            const carried = n.lastGeneration === true;
            root.states[id] = {
                notif: n,
                arrival: carried ? 0 : Date.now(),
                unseen: false,
                popup: false
            };

            n.closed.connect(() => {
                root.hidePopup(n);
                root.touchQueue = root.touchQueue.filter(x => x !== n);
                const s = root.states[id];
                if (s && s.notif === n) {
                    root.setSeen(id, true);
                    delete root.states[id];
                }
            });

            const hooks = ["summaryChanged", "bodyChanged", "appIconChanged", "imageChanged", "urgencyChanged", "expireTimeoutChanged", "actionsChanged"];
            hooks.forEach(name => {
                const s = n[name];
                if (s && s.connect)
                    s.connect(() => root.touch(n));
            });
            // Survived a config reload: keep it in the history, but no popup and not unread
            if (carried)
                return;
            if (Config.notifDebug)
                console.log("[notif]", "app=" + n.appName, "icon=" + n.appIcon, "image=" + n.image, "desktop=" + n.desktopEntry, "urgency=" + n.urgency, "timeout=" + n.expireTimeout);

            root.setSeen(id, false);
            root.showPopup(n);
            Qt.callLater(root.trimHistory);
        }
    }
    Timer {
        id: touchTimer
        interval: 40
        onTriggered: {
            const q = root.touchQueue;
            root.touchQueue = [];
            q.forEach(n => root.refreshPopup(n));
        }
    }
}
