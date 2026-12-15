// Notifications.qml  -  the shell's notification daemon (replaces mako).
//
// How it works: Quickshell's NotificationServer claims the standard D-Bus name
// `org.freedesktop.Notifications`, so any app that sends a notification talks to
// the island instead of a separate daemon.
//
//   active   newest-first list of live Notification objects -> the popups
//   history  newest-first list of plain { id, appName, ... } records -> the
//            "Alerts" panel in the control center
//   dnd      do-not-disturb: new ones are remembered but not shown
//
// Popups are drawn by NotificationsWindow.qml (a small layer-shell window in the
// top-right corner, independent of the island). History is drawn by
// views/NotificationsView.qml.
//
// From a terminal / keybind:
//   qs ipc call notifications dnd          toggle do-not-disturb
//   qs ipc call notifications dismissAll   close every popup
//   qs ipc call notifications clear        empty the history

pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    // ---- Tunables ----------------------------------------------------------
    // How long a popup stays before it closes itself. The app's own timeout is
    // ignored on purpose (some apps ask for "never"), exactly like mako's
    // ignore-timeout=1 did.
    property int defaultTimeout: 5000
    property int maxVisible: 4
    property int maxHistory: 50
    property bool dnd: false

    // ---- State -------------------------------------------------------------
    property var active: []      // live Notification objects, newest first
    property var history: []     // plain records, newest first
    property int nextSeq: 0      // ordering counter for history entries
    property var arrival: ({})   // notification id -> arrival order

    readonly property int activeCount: active.length
    readonly property int historyCount: history.length

    // ---- The D-Bus server --------------------------------------------------
    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: false
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: false
        inlineReplySupported: false

        onNotification: (notification) => root.receive(notification)
    }

    // ---- Incoming ----------------------------------------------------------
    function receive(n) {
        // Remember the order it arrived in: history is sorted by this, not by
        // when it happened to be recorded (batch dismissal records backwards).
        root.arrival[n.id] = root.nextSeq++
        n.tracked = true

        // Do not disturb: keep a record, close it on the wire, show nothing.
        if (root.dnd) {
            root.remember(n)
            n.dismiss()
            return
        }

        // A replaced notification (same id) moves back to the front.
        let list = root.active.filter(x => x.id !== n.id)
        list.unshift(n)

        // Too many on screen: the oldest slides into the history, no popup.
        // Take them out of `active` FIRST: expiring a still-listed
        // notification fires its `closed` signal, and the card would record
        // it a second time through forget().
        const dropped = []
        while (list.length > root.maxVisible)
            dropped.push(list.pop())

        root.active = list
        for (let i = 0; i < dropped.length; i++) {
            root.remember(dropped[i])
            dropped[i].expire()
        }
    }

    // ---- Closing -----------------------------------------------------------
    function dismiss(n) {
        if (!n) return
        const idx = root.active.indexOf(n)
        // Already handled (closed by the app, or dismissed twice): do nothing.
        if (idx === -1) return
        root.remember(n)
        const list = root.active.slice()
        list.splice(idx, 1)
        root.active = list
        n.dismiss()
    }

    function dismissAll() {
        const list = root.active
        if (list.length === 0) return
        root.active = []
        for (let i = 0; i < list.length; i++) {
            root.remember(list[i])
            list[i].dismiss()
        }
    }

    // Called when the app itself withdraws a notification while it is shown.
    function forget(n) {
        if (!n) return
        const idx = root.active.indexOf(n)
        if (idx === -1) return
        root.remember(n)
        const list = root.active.slice()
        list.splice(idx, 1)
        root.active = list
    }

    // ---- Actions -----------------------------------------------------------
    // The default action opens a notification's content. Chromium-based
    // browsers sometimes expose this as "activate" instead of "default".
    function clickAction(n) {
        if (!n || !n.actions) return null
        for (let i = 0; i < n.actions.length; i++)
            if (n.actions[i].identifier === "default") return n.actions[i]
        for (let i = 0; i < n.actions.length; i++)
            if (n.actions[i].identifier === "activate") return n.actions[i]
        return null
    }

    function focusSender(desktopEntry, appName) {
        const candidates = JSON.stringify([desktopEntry || "", appName || ""])
        const script = [
            "import json, re, subprocess, sys, time",
            "needles = [re.sub(r'[^a-z0-9]', '', x.lower().removesuffix('.desktop')) for x in json.loads(sys.argv[1]) if x]",
            "time.sleep(0.15)",
            "clients = json.loads(subprocess.check_output(['hyprctl', '-j', 'clients'], text=True))",
            "def norm(value): return re.sub(r'[^a-z0-9]', '', str(value or '').lower().removesuffix('.desktop'))",
            "matches = [c for c in clients if any(n in norm(c.get(k)) for n in needles for k in ('class', 'initialClass', 'title', 'initialTitle'))]",
            "if matches:",
            "    wid = matches[0].get('workspace', {}).get('id')",
            "    if wid is not None: subprocess.run(['hyprctl', 'dispatch', f'hl.dsp.focus({{workspace={wid}}})'], check=False)"
        ].join("\n")
        Quickshell.execDetached(["python3", "-c", script, candidates])
    }

    function invoke(n, action) {
        if (!n || !action) return
        const shouldFocusSender = action.identifier === "default" || action.identifier === "activate"
        const desktopEntry = n.desktopEntry || ""
        const appName = n.appName || ""
        // Invoke FIRST so the app receives its action while the notification
        // still exists. Then focus the sender's existing window/workspace.
        action.invoke()
        try {
            root.forget(n)   // no-op if the closed handler already removed it
        } catch (e) {
            // The notification was already destroyed by the dismiss.
        }
        if (shouldFocusSender) root.focusSender(desktopEntry, appName)
    }

    // ---- History -----------------------------------------------------------
    // `seq` is a creation counter used only for ordering, because several
    // notifications can be remembered in the same millisecond.
    function remember(n) {
        let seq = root.arrival[n.id]
        if (seq === undefined) seq = root.nextSeq++   // e.g. untracked edge case
        delete root.arrival[n.id]

        const entry = {
            id: n.id,
            appName: n.appName || "",
            summary: n.summary || "",
            body: n.body || "",
            urgency: n.urgency,
            time: Date.now(),
            seq: seq
        }
        const list = [entry].concat(root.history)
        // Batch dismissals remember newest-first, so sort explicitly instead
        // of trusting the insertion order.
        list.sort((a, b) => b.seq - a.seq)
        root.history = list.slice(0, root.maxHistory)
    }

    function clearHistory() {
        root.history = []
    }

    // ---- Do not disturb ----------------------------------------------------
    function setDnd(value) {
        root.dnd = value
        if (value) {
            // Silence what is already on screen, keeping it in the history.
            const list = root.active
            root.active = []
            for (let i = 0; i < list.length; i++) {
                root.remember(list[i])
                list[i].dismiss()
            }
        }
    }

    function toggleDnd() {
        root.setDnd(!root.dnd)
    }
}
