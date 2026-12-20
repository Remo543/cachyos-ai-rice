import QtQuick
import qs.config
import qs.services
import qs.components

// Pomodoro timer: big countdown, play/pause/reset/skip, and — whenever the
// timer isn't running — a picker to start the next focus block or break.
// Tapping a length starts it straight away; the "min" field takes any
// custom length (Enter to start).
Item {
    id: root

    implicitWidth: 320
    implicitHeight: column.implicitHeight + 2 * Style.pad

    readonly property var workLengths: [15, 25, 45]
    readonly property var breakLengths: [5, 10, 15]

    readonly property string phase: Pomodoro.finished
        ? (Pomodoro.onBreak ? "Break over" : "Focus done")
        : (Pomodoro.onBreak ? "Break" : "Focus")

    component Chip: Rectangle {
        id: chip
        property string label
        property bool on: false
        signal clicked

        height: 32
        radius: height / 2
        color: on ? Colors.primary
            : chipMouse.pressed ? Colors.surface3
            : chipMouse.containsMouse ? Colors.surface3
            : Colors.surface2
        scale: chipMouse.pressed ? 0.95 : 1

        Behavior on color {
            ColorAnimation { duration: Style.quick }
        }
        Behavior on scale {
            NumberAnimation { duration: Style.quick; easing.type: Easing.OutCubic }
        }

        Txt {
            anchors.centerIn: parent
            text: chip.label
            font.pixelSize: Style.fontSm
            font.weight: chip.on ? Font.DemiBold : Font.Medium
            color: chip.on ? Colors.primaryFg : Colors.fg
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component CustomField: Rectangle {
        id: field
        signal accepted(int minutes)

        height: 32
        radius: height / 2
        color: Colors.surface2
        border.width: input.activeFocus ? 1 : 0
        border.color: Colors.primary

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            color: Colors.fg
            selectionColor: Colors.primary
            selectedTextColor: Colors.primaryFg
            font.family: Colors.fontUi
            font.pixelSize: Style.fontSm
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 1; top: 999 }
            maximumLength: 3
            clip: true

            onAccepted: {
                const m = parseInt(text);
                if (m > 0) {
                    field.accepted(m);
                    text = "";
                    focus = false;
                }
            }

            Txt {
                anchors.centerIn: parent
                text: "min"
                color: Colors.fgFaint
                font.pixelSize: Style.fontSm
                visible: input.text === "" && !input.activeFocus
            }
        }
    }

    Column {
        id: column
        anchors.fill: parent
        anchors.margins: Style.pad
        spacing: Style.gap

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.phase
            color: Pomodoro.finished ? Colors.primary : Colors.fgDim
            font.pixelSize: Style.fontSm
            font.weight: Font.DemiBold
        }

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Pomodoro.mmss
            font.family: Colors.fontRounded
            font.pixelSize: 56
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: Pomodoro.onBreak ? Colors.green : Colors.fg
            opacity: Pomodoro.started && !Pomodoro.running && !Pomodoro.finished ? 0.6 : 1
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18

            CircleButton {
                icon: "replay"
                flat: true
                onClicked: Pomodoro.reset()
            }
            CircleButton {
                implicitWidth: 52
                iconSize: 24
                icon: Pomodoro.running ? "pause" : "play_arrow"
                active: true
                onClicked: Pomodoro.toggle()
            }
            CircleButton {
                icon: "skip_next"
                flat: true
                opacity: Pomodoro.running ? 1 : 0.35
                onClicked: Pomodoro.skip()
            }
        }

        Column {
            width: parent.width
            spacing: 6
            visible: !Pomodoro.running

            Txt {
                text: "Focus"
                font.pixelSize: Style.fontXs
                color: Colors.fgFaint
            }
            Row {
                id: focusRow
                width: parent.width
                spacing: 6
                readonly property real cell: (width - spacing * 3) / 4

                Repeater {
                    model: root.workLengths
                    Chip {
                        required property int modelData
                        width: focusRow.cell
                        label: modelData + "m"
                        on: !Pomodoro.onBreak && Pomodoro.minutes === modelData && Pomodoro.started
                        onClicked: Pomodoro.startFocus(modelData)
                    }
                }
                CustomField {
                    width: focusRow.cell
                    onAccepted: m => Pomodoro.startFocus(m)
                }
            }

            Txt {
                text: "Break"
                font.pixelSize: Style.fontXs
                color: Colors.fgFaint
                topPadding: 4
            }
            Row {
                id: breakRow
                width: parent.width
                spacing: 6
                readonly property real cell: (width - spacing * 3) / 4

                Repeater {
                    model: root.breakLengths
                    Chip {
                        required property int modelData
                        width: breakRow.cell
                        label: modelData + "m"
                        on: Pomodoro.onBreak && Pomodoro.minutes === modelData && Pomodoro.started
                        onClicked: Pomodoro.startBreak(modelData)
                    }
                }
                CustomField {
                    width: breakRow.cell
                    onAccepted: m => Pomodoro.startBreak(m)
                }
            }
        }
    }
}
