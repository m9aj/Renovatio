// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G E M I N I   U S A G E   S E R V I C E                                │
// │   Gemini Models quota remaining from `agy usage --json`                  │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

Singleton {
    id: root

    readonly property string script: Quickshell.shellPath("scripts/gemini_usage.py")

    property bool available: true
    property bool ok: false
    property bool loading: false
    property string error: ""

    property real fiveHourFraction: 1.0
    property int fiveHourPercent: 0
    property string fiveHourReset: ""

    property real weeklyFraction: 1.0
    property int weeklyPercent: 0
    property string weeklyReset: ""

    readonly property real minFraction: Math.min(root.fiveHourFraction, root.weeklyFraction)
    readonly property int minPercent: Math.min(root.fiveHourPercent, root.weeklyPercent)
    readonly property color tint: !root.ok ? Theme.textMuted
        : root.minPercent <= 15 ? Theme.indicatorBad
        : root.minPercent <= 35 ? Theme.indicatorWarn
        : Theme.accent

    property int subscribers: 0

    function subscribe(): void {
        root.subscribers += 1
        if (root.subscribers === 1 || !root.ok)
            root.refresh()
    }

    function release(): void {
        root.subscribers = Math.max(0, root.subscribers - 1)
    }

    function refresh(): void {
        if (root.reader.running)
            return
        root.loading = true
        root.reader.running = true
    }

    readonly property Process reader: Process {
        command: ["python3", root.script]
        running: true
        onExited: root.loading = false
        stdout: StdioCollector {
            onStreamFinished: {
                let data = null
                try {
                    data = JSON.parse(text)
                } catch (error) {
                    return
                }
                root.available = data.available === true
                root.ok = data.ok === true
                root.error = data.error ?? ""
                if (data.fiveHour) {
                    root.fiveHourFraction = data.fiveHour.remaining ?? 1.0
                    root.fiveHourPercent = data.fiveHour.percent ?? 0
                    root.fiveHourReset = data.fiveHour.resetIn ?? ""
                }
                if (data.weekly) {
                    root.weeklyFraction = data.weekly.remaining ?? 1.0
                    root.weeklyPercent = data.weekly.percent ?? 0
                    root.weeklyReset = data.weekly.resetIn ?? ""
                }
            }
        }
    }

    readonly property Timer poll: Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: root.subscribers > 0
        onTriggered: root.refresh()
    }
}
