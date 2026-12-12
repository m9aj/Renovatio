// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P   A   L   E   T   T   E       B   O   A   R   D                      │
// │   renewal emblem · the project mark in the active palette                │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Shapes

import "../theme"

// The renovatio mark at any size: two opposing orbital arcs with palette
// accent nodes and a centred core, tinted dynamically from `Theme`.
Item {
    id: root

    property real size: 64

    implicitWidth: root.size
    implicitHeight: root.size

    readonly property real radius: root.size * 0.34
    readonly property real stroke: Math.max(1.8, root.size * 0.105)
    readonly property real nodeSize: Math.max(3, root.size * 0.125)

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // Faint orbital guide ring tying the arcs together.
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.text, 0.12)
            strokeWidth: Math.max(1, root.size * 0.025)

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Upper-right renewal arc.
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.accent
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap

            Behavior on strokeColor { ColorAnimation { duration: Theme.durationMedium } }

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -115
                sweepAngle: 145
            }
        }

        // Lower-left counter-arc.
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.blue
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap

            Behavior on strokeColor { ColorAnimation { duration: Theme.durationMedium } }

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 65
                sweepAngle: 145
            }
        }
    }

    // Orbital palette nodes in the two gaps between the arcs.
    Rectangle {
        readonly property real angle: 47.5 * Math.PI / 180
        width: root.nodeSize
        height: root.nodeSize
        radius: width / 2
        x: root.size / 2 + Math.cos(angle) * root.radius - width / 2
        y: root.size / 2 + Math.sin(angle) * root.radius - height / 2
        color: Theme.green
        antialiasing: true

        Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
    }

    Rectangle {
        readonly property real angle: 227.5 * Math.PI / 180
        width: root.nodeSize
        height: root.nodeSize
        radius: width / 2
        x: root.size / 2 + Math.cos(angle) * root.radius - width / 2
        y: root.size / 2 + Math.sin(angle) * root.radius - height / 2
        color: Theme.yellow
        antialiasing: true

        Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
    }

    // Soft halo behind the centred core.
    Rectangle {
        anchors.centerIn: parent
        width: root.size * 0.28
        height: width
        radius: width / 2
        color: Qt.alpha(Theme.accent, 0.2)
        antialiasing: true

        Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
    }

    // Centred core dot.
    Rectangle {
        anchors.centerIn: parent
        width: Math.max(4, root.size * 0.15)
        height: width
        radius: width / 2
        color: Theme.accent
        antialiasing: true

        Behavior on color { ColorAnimation { duration: Theme.durationMedium } }
    }
}
