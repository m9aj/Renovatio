// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   U P D A T E S   S E R V I C E                                          │
// │   pending packages · the repositories and the AUR                        │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

// Counts pending updates (repositories and AUR) with `updates.py`. Nothing is
// installed from here; the packages panel opens a terminal for that.
//
// `tool` records which source answered: checkupdates (synced to a temporary
// database) or, without it, the local database as last synced.
Singleton {
    id: root

    // 30 minutes.
    readonly property int pollInterval: 1800000

    property int watchers: 0
    property bool available: false
    property bool _checkingPackages: false
    readonly property bool checking: root._checkingPackages || VersionService.checking

    property var packageUpdates: []
    readonly property bool hasPackageUpdates: root.packageUpdates.length > 0
    readonly property bool renovatioAvailable: VersionService.available
        && VersionService.repo !== ""
        && VersionService.behind > 0
        && VersionService.ahead === 0
    // `{ name, from, to, source }`, source "repo", "aur", or "git". `packages`
    // holds only the first few names, for the module's single line.
    readonly property var updates: {
        const list = root.packageUpdates.slice()
        if (root.renovatioAvailable) {
            list.push({
                name: "renovatio",
                from: VersionService.version,
                to: VersionService.target !== "" ? VersionService.target : VersionService.checkoutBranch,
                source: "git",
                description: VersionService.behind === 1
                    ? Tr.t("1 commit waiting upstream")
                    : Tr.t("%1 commits waiting upstream").arg(VersionService.behind)
            })
        }
        return list
    }
    readonly property int count: root.updates.length
    readonly property var packages: root.updates.slice(0, 15).map(row => row.name)
    // Whether the AUR answered; offline the count covers the repositories only.
    property bool aur: false
    property string tool: ""
    property real checkedAt: 0

    // Query on construction: the bar only builds the module once `available`
    // is known, and reading it is what constructs the singleton.
    Component.onCompleted: root.refresh()

    // Wall-clock, so "checked … ago" moves between polls rather than jumping.
    readonly property SystemClock clock: SystemClock {
        precision: SystemClock.Minutes
        enabled: root.watchers > 0
    }

    readonly property string age: {
        if (root.checkedAt <= 0)
            return ""
        const minutes = Math.max(0, Math.round(
            (root.clock.date.getTime() - root.checkedAt) / 60000))
        if (minutes < 1)
            return Tr.t("just now")
        if (minutes < 60)
            return Tr.t("%1 min ago").arg(minutes)
        const hours = Math.floor(minutes / 60)
        return Tr.t("%1 h %2 min ago").arg(hours).arg(minutes % 60)
    }

    function subscribe(): void {
        root.watchers += 1
    }

    function release(): void {
        root.watchers = Math.max(0, root.watchers - 1)
    }

    function refresh(): void {
        VersionService.check()
        if (root._checkingPackages)
            return
        root._checkingPackages = true
        root.query.running = true
    }

    readonly property Timer poller: Timer {
        interval: root.pollInterval
        repeat: true
        running: root.watchers > 0
        onTriggered: root.refresh()
    }

    readonly property Process query: Process {
        command: [Quickshell.shellPath("scripts/updates.py")]
        onExited: root._checkingPackages = false
        stdout: StdioCollector {
            // Per stream, never per chunk: JSON.parse on half a document
            // throws, and the collector fires as the pipe fills.
            onStreamFinished: {
                let report = null
                try {
                    report = JSON.parse(text)
                } catch (error) {
                    console.warn("Cannot parse the updates report:", error)
                    return
                }
                root.available = report.available === true
                if (!root.available)
                    return
                root.packageUpdates = report.updates ?? []
                root.aur = report.aur === true
                root.tool = report.tool ?? ""
                root.checkedAt = Date.now()
            }
        }
    }
}
