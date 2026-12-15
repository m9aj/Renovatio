// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A L E N D A R   W I N D O W                                          │
// │   full-month grid with events and tasks inside each day box              │
// │                                                                          │
// │   renovatio                                                              │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../components"
import "../../services"

// Large floating month calendar showing events (AgendaService) and due tasks
// (TasksService) inside each day cell, with a day-detail side pane on click.
// `windowrules.lua` floats, centres and sizes it, matched on the title.
FloatingWindow {
    id: root

    CornerGuard {}

    property bool shown: false
    function toggle(): void { root.shown = !root.shown }

    // Matched by the window rule in `windowrules.lua`.
    title: "Calendar"

    implicitWidth: 1520
    implicitHeight: 980

    color: Theme.island
    visible: root.shown

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    property int offsetMonths: 0
    property string selectedDay: ""

    readonly property date today: clock.date
    readonly property string todayKey: TasksService.dayKey(root.today)
    readonly property date shownMonth:
        new Date(root.today.getFullYear(), root.today.getMonth() + root.offsetMonths, 1)
    readonly property int year: root.shownMonth.getFullYear()
    readonly property int month: root.shownMonth.getMonth()
    readonly property int daysInMonth: new Date(root.year, root.month + 1, 0).getDate()
    readonly property int daysInPrevious: new Date(root.year, root.month, 0).getDate()
    // Monday-first column index (0..6).
    readonly property int leadingBlanks: (new Date(root.year, root.month, 1).getDay() + 6) % 7

    readonly property var weekdays: [
        Tr.t("Mon"), Tr.t("Tue"), Tr.t("Wed"), Tr.t("Thu"),
        Tr.t("Fri"), Tr.t("Sat"), Tr.t("Sun")
    ]

    // 42 cells (6 weeks × 7 days) covering leading/trailing days.
    readonly property var cells: {
        const list = []
        for (let i = 0; i < 42; i++) {
            const offset = i - root.leadingBlanks + 1
            let cellDate
            let inMonth = true
            if (offset < 1) {
                cellDate = new Date(root.year, root.month - 1, root.daysInPrevious + offset)
                inMonth = false
            } else if (offset > root.daysInMonth) {
                cellDate = new Date(root.year, root.month + 1, offset - root.daysInMonth)
                inMonth = false
            } else {
                cellDate = new Date(root.year, root.month, offset)
            }
            list.push({
                dayKey: TasksService.dayKey(cellDate),
                dayNumber: cellDate.getDate(),
                inMonth: inMonth
            })
        }
        return list
    }

    onShownMonthChanged: {
        if (root.visible)
            AgendaService.show(root.shownMonth)
    }

    onVisibleChanged: {
        if (root.visible) {
            root.offsetMonths = 0
            root.selectedDay = root.todayKey
            AgendaService.show(root.shownMonth)
            AgendaService.subscribe()
            stage.forceActiveFocus()
        } else {
            AgendaService.release()
            if (root.shown)
                root.shown = false
        }
    }

    Item {
        id: stage

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (root.selectedDay !== "")
                root.selectedDay = ""
            else
                root.shown = false
        }
        Keys.onLeftPressed: root.offsetMonths -= 1
        Keys.onRightPressed: root.offsetMonths += 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.panelPadding + Theme.radiusSmall
            spacing: 14

            // ── HEADER ──────────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: Tr.date(root.shownMonth, "MMMM yyyy")
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeWidget
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                PillButton {
                    visible: root.offsetMonths !== 0
                    text: Tr.t("Today")
                    onClicked: {
                        root.offsetMonths = 0
                        root.selectedDay = root.todayKey
                    }
                }

                IconButton {
                    icon: "󰅁"
                    iconSize: 14
                    onClicked: root.offsetMonths -= 1
                }

                IconButton {
                    icon: "󰅂"
                    iconSize: 14
                    onClicked: root.offsetMonths += 1
                }

                IconButton {
                    icon: "󰑐"
                    iconSize: 14
                    onClicked: AgendaService.refresh(true)
                }

                IconButton {
                    icon: "󰅖"
                    iconSize: 13
                    onClicked: root.shown = false
                }
            }

            // ── BODY: MONTH GRID + OPTIONAL DAY DETAIL PANE ─────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 6

                    // Weekday header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: root.weekdays

                            Text {
                                required property string modelData
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.toUpperCase()
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                color: Theme.textMuted
                            }
                        }
                    }

                    // 6×7 Month grid
                    GridLayout {
                        id: grid

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 7
                        rows: 6
                        columnSpacing: 6
                        rowSpacing: 6

                        Repeater {
                            model: root.cells

                            Rectangle {
                                id: cell

                                required property var modelData

                                readonly property bool isToday: cell.modelData.dayKey === root.todayKey
                                readonly property bool isSelected: cell.modelData.dayKey === root.selectedDay
                                readonly property var events: AgendaService.on(cell.modelData.dayKey)
                                readonly property var tasks: TasksService.on(cell.modelData.dayKey)
                                readonly property var items: {
                                    const out = []
                                    for (const ev of cell.events) {
                                        out.push({
                                            kind: "event",
                                            title: ev.allDay ? ev.title : `${ev.time} ${ev.title}`,
                                            done: false
                                        })
                                    }
                                    for (const t of cell.tasks) {
                                        out.push({
                                            kind: "task",
                                            title: t.text,
                                            done: t.state === "done"
                                        })
                                    }
                                    return out
                                }
                                readonly property int maxItems: 4

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 100
                                Layout.preferredHeight: 80
                                radius: Theme.radiusMedium
                                color: cell.isSelected ? Theme.islandSurfaceHover
                                    : (cellMouse.containsMouse ? Theme.islandSurfaceHover : Theme.islandSurface)
                                border.color: cell.isToday ? Theme.accent
                                    : (cell.isSelected ? Theme.textMuted : Theme.islandBorder)
                                border.width: cell.isToday ? 2 : 1
                                opacity: cell.modelData.inMonth ? 1 : 0.42
                                clip: true

                                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Text {
                                            text: `${cell.modelData.dayNumber}`
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: cell.isToday ? Font.Bold : Font.DemiBold
                                            color: cell.isToday ? Theme.accent : Theme.text
                                        }

                                        Item { Layout.fillWidth: true }

                                        Text {
                                            visible: cell.items.length > cell.maxItems
                                            text: `+${cell.items.length - cell.maxItems}`
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            color: Theme.textMuted
                                        }
                                    }

                                    Repeater {
                                        model: cell.items.slice(0, cell.maxItems)

                                        Rectangle {
                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 20
                                            radius: Theme.radiusSmall - 2
                                            color: modelData.kind === "event"
                                                ? Qt.alpha(Theme.accent, 0.16)
                                                : Theme.island

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 6
                                                anchors.rightMargin: 6
                                                spacing: 5

                                                Rectangle {
                                                    Layout.preferredWidth: 3
                                                    Layout.preferredHeight: 10
                                                    radius: 1.5
                                                    color: modelData.kind === "event"
                                                        ? Theme.accent
                                                        : (modelData.done ? Theme.green : Theme.yellow)
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.title
                                                    elide: Text.ElideRight
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    font.strikeout: modelData.done
                                                    color: modelData.done ? Theme.textMuted : Theme.text
                                                }
                                            }
                                        }
                                    }

                                    Item { Layout.fillHeight: true }
                                }

                                MouseArea {
                                    id: cellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectedDay =
                                        root.selectedDay === cell.modelData.dayKey ? "" : cell.modelData.dayKey
                                }
                            }
                        }
                    }
                }

                // ── DAY DETAIL SIDE PANE ────────────────────────────────────
                Rectangle {
                    id: detailPane

                    visible: root.selectedDay !== ""
                    Layout.preferredWidth: 320
                    Layout.fillHeight: true
                    radius: Theme.radiusLarge
                    color: Theme.islandSurface
                    border.color: Theme.islandBorder
                    border.width: 1

                    readonly property var pickedDate: TasksService.dateOf(root.selectedDay)
                    readonly property var events: AgendaService.on(root.selectedDay)
                    readonly property var tasks: TasksService.on(root.selectedDay)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                Layout.fillWidth: true
                                text: detailPane.pickedDate
                                    ? Tr.date(detailPane.pickedDate, "dddd, d MMMM") : ""
                                elide: Text.ElideRight
                                font.family: Theme.fontDisplay
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.DemiBold
                                color: Theme.text
                            }

                            IconButton {
                                icon: "󰅖"
                                iconSize: 12
                                implicitWidth: 26
                                implicitHeight: 26
                                onClicked: root.selectedDay = ""
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: Theme.islandBorder
                        }

                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentHeight: detailCol.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            ColumnLayout {
                                id: detailCol

                                width: parent.width
                                spacing: 10

                                Text {
                                    visible: detailPane.events.length === 0 && detailPane.tasks.length === 0
                                    Layout.fillWidth: true
                                    Layout.topMargin: 24
                                    horizontalAlignment: Text.AlignHCenter
                                    text: Tr.t("Nothing scheduled for this day")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: Theme.textMuted
                                }

                                Text {
                                    visible: detailPane.events.length > 0
                                    text: Tr.t("EVENTS")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.8
                                    color: Theme.accent
                                }

                                Repeater {
                                    model: detailPane.events

                                    Rectangle {
                                        required property var modelData

                                        Layout.fillWidth: true
                                        implicitHeight: evCol.implicitHeight + 16
                                        radius: Theme.radiusMedium
                                        color: Qt.alpha(Theme.accent, 0.12)
                                        border.color: Qt.alpha(Theme.accent, 0.35)
                                        border.width: 1

                                        ColumnLayout {
                                            id: evCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.margins: 10
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.title
                                                wrapMode: Text.WordWrap
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.weight: Font.DemiBold
                                                color: Theme.text
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.allDay ? Tr.t("All day")
                                                    : (modelData.endTime ? `${modelData.time} – ${modelData.endTime}` : modelData.time)
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeLabel
                                                color: Theme.textMuted
                                            }
                                        }
                                    }
                                }

                                Text {
                                    visible: detailPane.tasks.length > 0
                                    Layout.topMargin: detailPane.events.length > 0 ? 6 : 0
                                    text: Tr.t("TASKS")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.8
                                    color: Theme.yellow
                                }

                                Repeater {
                                    model: detailPane.tasks

                                    Rectangle {
                                        required property var modelData

                                        Layout.fillWidth: true
                                        implicitHeight: taskRow.implicitHeight + 14
                                        radius: Theme.radiusMedium
                                        color: taskMouse.containsMouse ? Theme.islandSurfaceHover : Theme.island
                                        border.color: Theme.islandBorder
                                        border.width: 1

                                        RowLayout {
                                            id: taskRow
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.margins: 10
                                            spacing: 8

                                            Text {
                                                text: modelData.state === "done" ? "󰄲"
                                                    : (modelData.state === "doing" ? "󰪡" : "󰄰")
                                                font.family: Theme.fontMono
                                                font.pixelSize: 14
                                                color: modelData.state === "done" ? Theme.green : Theme.accent
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.text
                                                wrapMode: Text.WordWrap
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Theme.fontSizeSmall
                                                font.strikeout: modelData.state === "done"
                                                color: modelData.state === "done" ? Theme.textMuted : Theme.text
                                            }
                                        }

                                        MouseArea {
                                            id: taskMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: TasksService.setState(
                                                modelData.key,
                                                modelData.state === "done" ? "todo" : "done"
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
