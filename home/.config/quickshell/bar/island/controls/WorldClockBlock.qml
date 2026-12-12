// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W O R L D   C L O C K   B L O C K                                      │
// │   world clock block · configured cities and relative offsets             │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import "../../../theme"
import "../../../services"
import "../../../components"

// Displays configured cities with their current wall-clock time, day/night
// indicator, and relative day/hour offset from local time.
Card {
    id: root

    property int cols: 2
    property int rows: 2

    readonly property bool wideGrid: root.cols >= 3 && root.rows <= 2
    readonly property var cities: Array.from(SettingsService.worldClocks ?? [])

    property var tzData: ({ localOffsetMinutes: 0, zones: {} })

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function refreshZones(): void {
        const zones = root.cities
            .map(entry => (entry.zone ?? "").trim())
            .filter(zone => zone !== "")
        tzProcess.running = false
        tzProcess.command = [Quickshell.shellPath("scripts/world_clock.py")].concat(zones)
        tzProcess.running = true
    }

    onCitiesChanged: root.refreshZones()
    Component.onCompleted: root.refreshZones()

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refreshZones()
    }

    Process {
        id: tzProcess

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    if (parsed && typeof parsed === "object")
                        root.tzData = parsed
                } catch (error) {
                    // Keep previous offsets on transient parse failure.
                }
            }
        }
    }

    function zoneInfo(zone: string): var {
        const zones = root.tzData?.zones ?? ({})
        return zones[zone] ?? null
    }

    function cityDate(zone: string): var {
        const info = root.zoneInfo(zone)
        if (!info || !info.valid)
            return null
        return new Date(clock.date.getTime() + info.offsetMinutes * 60000)
    }

    function use12Hour(): bool {
        const fmt = SettingsService.clockFormat ?? ""
        return fmt.indexOf("ap") >= 0 || (fmt.indexOf("h") >= 0 && fmt.indexOf("H") < 0)
    }

    function formatTime(zone: string): string {
        const d = root.cityDate(zone)
        if (!d)
            return "—"
        const hours = d.getUTCHours()
        const mins = String(d.getUTCMinutes()).padStart(2, "0")
        if (root.use12Hour()) {
            const suffix = hours >= 12 ? "PM" : "AM"
            const h12 = hours % 12 === 0 ? 12 : hours % 12
            return `${h12}:${mins} ${suffix}`
        }
        return `${String(hours).padStart(2, "0")}:${mins}`
    }

    function isDaytime(zone: string): bool {
        const d = root.cityDate(zone)
        if (!d)
            return true
        const h = d.getUTCHours()
        return h >= 6 && h < 18
    }

    function formatRelative(zone: string): string {
        const info = root.zoneInfo(zone)
        if (!info || !info.valid)
            return Tr.t("Unknown timezone")

        const there = root.cityDate(zone)
        const now = clock.date
        const thereDay = Date.UTC(there.getUTCFullYear(), there.getUTCMonth(), there.getUTCDate())
        const localDay = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate())
        const dayDiff = Math.round((thereDay - localDay) / 86400000)
        const dayLabel = dayDiff > 0 ? Tr.t("Tomorrow")
            : dayDiff < 0 ? Tr.t("Yesterday")
            : Tr.t("Today")

        const localOffset = root.tzData?.localOffsetMinutes ?? -now.getTimezoneOffset()
        const diffMinutes = info.offsetMinutes - localOffset
        if (diffMinutes === 0)
            return `${dayLabel} · ${Tr.t("Same time")}`

        const sign = diffMinutes > 0 ? "+" : "-"
        const abs = Math.abs(diffMinutes)
        const h = Math.floor(abs / 60)
        const m = abs % 60
        const offsetText = m === 0 ? `${sign}${h}h` : `${sign}${h}h ${m}m`
        return `${dayLabel} · ${offsetText}`
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        clip: true

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "󰅐"
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.accent
            }

            Text {
                text: Tr.t("WORLD CLOCK")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
                color: Theme.textMuted
            }

            Item { Layout.fillWidth: true }
        }

        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.cities.length === 0
            text: Tr.t("No cities configured")
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        // Wide cards (3x2, 4x2) lay cities out in two columns.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.cities.length > 0 && root.wideGrid
            columns: 2
            columnSpacing: 14
            rowSpacing: 6

            Repeater {
                model: root.cities.slice(0, 6)

                RowLayout {
                    id: gridEntry

                    required property var modelData
                    readonly property string zone: (gridEntry.modelData.zone ?? "").trim()
                    readonly property bool day: root.isDaytime(gridEntry.zone)

                    Layout.fillWidth: true
                    spacing: 6

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: gridEntry.modelData.label || gridEntry.zone
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            color: Theme.text
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.formatRelative(gridEntry.zone)
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabel - 1
                            color: Theme.textMuted
                        }
                    }

                    Text {
                        text: gridEntry.day ? "󰖙" : "󰖔"
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeLabel
                        color: gridEntry.day ? Theme.yellow : Theme.blue
                    }

                    Text {
                        text: root.formatTime(gridEntry.zone)
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }
            }
        }

        // Standard vertical list for 2x2, 2x3, 2x4.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.cities.length > 0 && !root.wideGrid
            spacing: 4

            Repeater {
                model: root.cities.slice(0, root.rows >= 4 ? 6 : (root.rows >= 3 ? 4 : 3))

                ColumnLayout {
                    id: listEntry

                    required property var modelData
                    required property int index
                    readonly property string zone: (listEntry.modelData.zone ?? "").trim()
                    readonly property bool day: root.isDaytime(listEntry.zone)

                    Layout.fillWidth: true
                    spacing: 4

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        visible: listEntry.index > 0
                        color: Theme.hairline
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: listEntry.modelData.label || listEntry.zone
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                color: Theme.text
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.formatRelative(listEntry.zone)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel - 1
                                color: Theme.textMuted
                            }
                        }

                        Text {
                            text: listEntry.day ? "󰖙" : "󰖔"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeLabel
                            color: listEntry.day ? Theme.yellow : Theme.blue
                        }

                        Text {
                            text: root.formatTime(listEntry.zone)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }
    }
}
