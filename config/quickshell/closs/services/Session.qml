pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property string user: Quickshell.env("USER") ?? "user"
    property string uptime: ""

    // True for the whole time hyprlock holds the session lock. Ambient
    // island popups (OSD, notif) check this and skip their animation while
    // locked -- the surface is occluded the entire time, so Qt's render
    // loop gets no frame callbacks and any Behavior mid-flight just freezes
    // until unlock, then snaps straight to its end state. Tracked ourselves
    // via a real child process (not execDetached) so we know exactly when
    // hyprlock actually exits.
    property bool locked: false

    // hyprlock does the locking. It reads the wallpaper through a link,
    // refreshed here so it matches the desktop.
    //
    // If the island was open, closing it kicks off the morph animation;
    // launching hyprlock right away cuts that animation off mid-flight
    // (its lock surface takes over before the morph settles, so it
    // freezes and then snaps shut once the surface is hidden). Give the
    // animation time to finish first; skip the wait if it was already
    // at rest, so a plain lock stays instant.
    function lock(): void {
        const wasOpen = Closs.interactive;
        Closs.close();
        if (wasOpen)
            lockTimer.restart();
        else
            doLock();
    }

    function doLock(): void {
        if (root.locked)
            return;
        root.locked = true;
        lockProc.command = ["sh", "-c",
            'mkdir -p "$HOME/.cache/closs" && ln -sfn "$1" "$HOME/.cache/closs/lock-wallpaper"; exec hyprlock',
            "sh", Wallpapers.current];
        lockProc.running = true;
    }

    Process {
        id: lockProc
        onExited: root.locked = false
    }

    Timer {
        id: lockTimer
        interval: Style.morphDuration
        onTriggered: root.doLock()
    }

    function suspend(): void {
        Quickshell.execDetached(["systemctl", "suspend"]);
    }
    function logout(): void {
        Compositor.dispatch("exit");
    }
    function reboot(): void {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }
    function poweroff(): void {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function refreshUptime(): void {
        uptimeFile.reload();
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: {
            const s = Math.floor(parseFloat(text().split(" ")[0]));
            const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60);
            root.uptime = "Up " + (d > 0 ? `${d}d ` : "") + (h > 0 ? `${h}h ` : "") + `${m}min`;
        }
    }
}
