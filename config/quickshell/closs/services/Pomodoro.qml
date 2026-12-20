pragma Singleton

import QtQuick
import Quickshell

// A one-shot focus/break countdown. When a timer runs out it rings, sends a
// notification and stops; picking what comes next (another focus block or a
// break of whatever length) is left to the user.
//
// `started` (not `running`) is what the rest view keys off of, so the bar
// pill stays up while paused or finished and only drops on reset.
Singleton {
    id: root

    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

    property int workMinutes: 25    // default length used by the play button
    property int breakMinutes: 5

    property bool started: false
    property bool running: false
    property bool finished: false   // timer hit zero, waiting for the next pick
    property bool onBreak: false
    property int minutes: workMinutes
    property int remaining: workMinutes * 60

    // Wall-clock deadline so the countdown doesn't drift (or stall across
    // suspend) the way a pure tick counter would.
    property real endsAt: 0

    readonly property bool active: started
    readonly property string mmss: {
        const m = Math.floor(root.remaining / 60);
        const s = root.remaining % 60;
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    // Load and immediately start a timer of the given kind and length.
    function begin(isBreak: bool, mins: int): void {
        if (mins < 1)
            return;
        onBreak = isBreak;
        minutes = mins;
        if (isBreak)
            breakMinutes = mins;
        else
            workMinutes = mins;
        remaining = mins * 60;
        finished = false;
        start();
    }

    function startFocus(mins: int): void {
        begin(false, mins);
    }

    function startBreak(mins: int): void {
        begin(true, mins);
    }

    function start(): void {
        if (finished || remaining <= 0) {
            // Play after a finished timer: run another focus block.
            begin(false, workMinutes);
            return;
        }
        endsAt = Date.now() + remaining * 1000;
        started = true;
        running = true;
    }

    function pause(): void {
        if (running)
            remaining = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
        running = false;
    }

    function toggle(): void {
        running ? pause() : start();
    }

    function reset(): void {
        started = false;
        running = false;
        finished = false;
        onBreak = false;
        minutes = workMinutes;
        remaining = workMinutes * 60;
    }

    // End the current timer early (counts as finished, but without ringing).
    function skip(): void {
        if (!started)
            return;
        running = false;
        remaining = 0;
        finished = true;
    }

    function complete(): void {
        running = false;
        remaining = 0;
        finished = true;
        Quickshell.execDetached(["notify-send", "-a", "Pomodoro", "-u", "critical", onBreak ? "Break is over" : "Focus is over"]);
        Quickshell.execDetached(["sh", "-c", "pw-play \"$1\" 2>/dev/null", "sh", root.sound]);
        dismissTimer.restart();
    }

    // A finished timer lingers on the bar pill briefly, then the pill goes
    // back to the regular clock (the next timer is still one tap away).
    Timer {
        id: dismissTimer
        interval: 8000
        onTriggered: if (root.finished) root.reset()
    }

    Timer {
        interval: 250
        running: root.running
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const left = Math.max(0, Math.ceil((root.endsAt - Date.now()) / 1000));
            root.remaining = left;
            if (left === 0)
                root.complete();
        }
    }
}
