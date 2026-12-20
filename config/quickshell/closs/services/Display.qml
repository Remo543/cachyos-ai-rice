pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Dynamic refresh-rate toggle for the focused monitor. Queries `hyprctl monitors -j`
// so it adapts automatically to any monitor name, resolution, position, scale,
// and maximum refresh rate on CachyOS instead of hardcoding a specific laptop panel.
Singleton {
    id: root

    property string output: ""
    property string resolution: ""
    property string position: "0x0"
    property string scale: "1"
    property int hz: 60
    property int maxHz: 60
    property int lowHz: 60

    function refresh(): void {
        probe.running = true;
    }

    function apply(targetHz: int): void {
        if (root.output === "" || root.resolution === "")
            return;
        root.hz = targetHz;
        Quickshell.execDetached([
            "hyprctl", "keyword", "monitor",
            `${root.output},${root.resolution}@${targetHz},${root.position},${root.scale}`
        ]);
    }

    function set(newHz: int): void {
        apply(newHz);
    }

    function toggle(): void {
        if (root.maxHz <= root.lowHz) {
            refresh();
            return;
        }
        apply(root.hz > root.lowHz + 5 ? root.lowHz : root.maxHz);
    }

    Process {
        id: probe
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    if (!Array.isArray(list) || list.length === 0)
                        return;
                    const m = list.find(x => x.focused) ?? list[0];
                    root.output = m.name ?? "";
                    root.resolution = `${m.width}x${m.height}`;
                    root.position = `${m.x ?? 0}x${m.y ?? 0}`;
                    root.scale = String(m.scale ?? 1);
                    root.hz = Math.round(m.refreshRate ?? 60);

                    const prefix = root.resolution + "@";
                    const rates = (m.availableModes ?? [])
                        .filter(s => s.startsWith(prefix))
                        .map(s => Math.round(parseFloat(s.slice(prefix.length))))
                        .filter(n => !isNaN(n) && n > 0);

                    if (rates.length > 0) {
                        root.maxHz = Math.max(...rates);
                        const sixties = rates.filter(r => r >= 59 && r <= 61);
                        root.lowHz = sixties.length > 0 ? 60 : Math.min(...rates);
                    } else {
                        root.maxHz = root.hz;
                        root.lowHz = 60;
                    }
                } catch (e) {
                    // Compositor not active yet
                }
            }
        }
    }
}
