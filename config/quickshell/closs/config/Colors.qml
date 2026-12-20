pragma Singleton

import QtQuick
import Quickshell

// Closs palette — neutral Apple-dark graphite surfaces, soft off-white text,
// pure black island notch, and muted sage accent.
Singleton {
    readonly property color black: "#000000"
    readonly property color bg: "#151516"
    readonly property color bgAlt: "#0e0e0f"
    readonly property color surface: "#1c1c1e"
    readonly property color surface2: "#2c2c2e"
    readonly property color surface3: "#3a3a3c"

    readonly property color fg: "#ebebf0"
    readonly property color fgDim: "#9a9a9f"
    readonly property color fgFaint: "#636366"

    readonly property color primary: "#b4bea4"
    readonly property color primaryHi: "#c9d1bb"
    readonly property color primaryFg: "#151612"

    readonly property color red: "#d98b80"
    readonly property color orange: "#d6a27c"
    readonly property color yellow: "#d8c38e"
    readonly property color green: "#a7b98f"
    readonly property color cyan: "#93b8b1"
    readonly property color blue: "#94aac2"
    readonly property color magenta: "#b8a0bc"

    readonly property string fontUi: "SF Compact Display"
    readonly property string fontRounded: "SF Compact Rounded"
    readonly property string fontMono: "Terminess Nerd Font"
    readonly property string fontIcons: "Material Symbols Rounded"

    readonly property string wallpaperDir: (Quickshell.env("HOME") ?? "") + "/Pictures/wallpapers"
    readonly property string defaultWallpaper: wallpaperDir + "/bedroom.jpg"
}
