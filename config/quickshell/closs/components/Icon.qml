import QtQuick
import qs.config

// Material Symbols glyph. `fill` switches the variable FILL axis, which is
// how toggles read as "on" vs "off".
Text {
    id: root

    property string icon: ""
    property bool fill: false
    property real size: 20
    property int weight: 400

    text: icon
    color: Colors.fg
    font.family: Colors.fontIcons
    font.pixelSize: size
    // Qt's default glyph renderer grid-fits to a fixed per-weight outline;
    // applied to an interpolated variable-font instance (FILL/wght/opsz
    // all in flux here) it warps the contours into jagged, self-
    // intersecting edges, worst right where FILL carves out the glyph's
    // interior. CurveRendering draws the actual bezier outline on the GPU
    // instead of a hinted/rasterized glyph cache -- Qt 6.7+'s fix for
    // exactly this class of variable-font artifact.
    renderType: Text.CurveRendering
    font.hintingPreference: Font.PreferNoHinting
    font.variableAxes: ({
            "FILL": root.fill ? 1 : 0,
            "wght": root.weight,
            "GRAD": 0,
            "opsz": Math.max(20, Math.min(48, root.size))
        })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        ColorAnimation { duration: Style.quick }
    }
}
