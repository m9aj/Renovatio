// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O N I T O R S   S E C T I O N                                        │
// │   displays · arrangement, the screen and the lid                         │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"

// `MonitorService` keeps one arrangement per set of connected screens in the
// shell's settings and applies it with `hyprctl eval`; `monitors.lua` is the
// fallback and is never written.
//
// One group for the selected screen rather than one per screen. Changes apply
// on release with no confirmation; Forget hands the set back to Hyprland's
// `auto` placement. Rows for a disabled screen are locked, not hidden.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    Component.onCompleted: MonitorService.load()

    readonly property var monitors: MonitorService.monitors

    // Selection is the description, not an index: an index into a list that a
    // hotplug reorders points at a different screen afterwards.
    property string chosen: ""

    // Defaults to the primary screen rather than the first one enumerated.
    readonly property var current: {
        const found = root.monitors.find(m => m.description === root.chosen)
        if (found)
            return found
        const primary = root.monitors.find(
            m => m.name === MonitorService.effectivePrimaryName)
        return primary ?? root.monitors[0] ?? null
    }

    readonly property bool currentOff: root.current?.disabled ?? false

    // Merges fields into the selected screen's stored rule.
    function change(fields: var): void {
        if (root.current)
            MonitorService.remember(root.current.description, fields)
    }

    readonly property var screenOptions: root.monitors.map(m => ({
        id: m.description, label: m.name
    }))

    // Refresh rates available at the current resolution.
    readonly property var currentRefreshes: {
        const screen = root.current
        if (!screen)
            return []
        const group = (screen.resolutions ?? []).find(
            r => r.width === screen.width && r.height === screen.height)
        return group ? group.refreshes : []
    }

    // One screen plugged in, lit or not: nothing to arrange or choose between.
    readonly property bool single: root.monitors.length < 2

    readonly property bool lastLit:
        root.monitors.filter(m => !m.disabled).length <= 1
        && !root.currentOff

    readonly property bool mirrored: MonitorService.mirroring

    // Hyprland `transform` 0–3; the flipped transforms (4–7) are left out.
    readonly property var rotations: [
        { id: 0, label: Tr.t("None") },
        { id: 1, label: "90°" },
        { id: 2, label: "180°" },
        { id: 3, label: "270°" }
    ]


    // ── ARRANGEMENT ─────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "arrangement"

        SettingGroup {
            title: Tr.t("Displays")
            note: Tr.t("Drag displays to arrange them, or click one to configure it.")
            hint: Tr.t("Arrangements are saved per display hardware ID rather than port, so reconnecting cables or closing the lid preserves your layout.")

            SettingBlock {
                MonitorCanvas {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 230

                    monitors: root.monitors
                    selected: root.current?.description ?? ""
                    enabled: !root.mirrored
                    opacity: root.mirrored ? 0.5 : 1

                    Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

                    onPicked: description => root.chosen = description

                    onArranged: positions => {
                        for (const description in positions)
                            MonitorService.remember(description, {
                                position: `${positions[description].x}x${positions[description].y}`
                            })
                    }
                }
            }

            // Disabled screens have no geometry to draw on the canvas, so each
            // gets a row here instead; clicking one picks it.
            Repeater {
                model: root.monitors.filter(m => m.disabled)

                Item {
                    id: dark

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 42

                    SettingDivider {}

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: 60
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.chosen = dark.modelData.description
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        Text {
                            text: "󰶐"
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            color: root.chosen === dark.modelData.description
                                ? Theme.accent : Theme.textMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Tr.t("%1 — off, and still plugged in").arg(dark.modelData.name)
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textMuted
                        }

                        ToggleSwitch {
                            checked: false
                            onToggled: checked => {
                                if (checked)
                                    MonitorService.remember(dark.modelData.description, { disabled: false })
                            }
                        }
                    }
                }
            }

            SettingRow {
                visible: !root.single
                label: root.current ? `${root.current.name} · ${Tr.t("Power")}` : Tr.t("Display power")
                reading: root.currentOff
                    ? Tr.t("Off — removed from layout (still connected)")
                    : Tr.t("On — active in layout")
                locked: root.lastLit
                reason: Tr.t("Cannot disable the only active display")

                ToggleSwitch {
                    checked: !root.currentOff
                    onToggled: checked => root.change({ disabled: !checked })
                }
            }

            SettingRow {
                label: Tr.t("Display mode")
                reading: root.mirrored
                    ? Tr.t("Mirror primary display") : Tr.t("Extend desktop across displays")
                locked: root.single
                reason: Tr.t("Only one display connected")

                SegmentedControl {
                    options: [
                        { id: "extend", label: Tr.t("Extend") },
                        { id: "mirror", label: Tr.t("Mirror") }
                    ]
                    current: root.mirrored ? "mirror" : "extend"
                    onSelected: id => MonitorService.rememberMirror(id === "mirror")
                }
            }

            SettingRow {
                label: Tr.t("Primary display")
                reading: Tr.t("Default display for new windows and mirror source")
                locked: root.single
                reason: Tr.t("Only one display connected")

                SegmentedControl {
                    options: root.screenOptions
                    current: MonitorService.primaryScreen
                        ? (root.monitors.find(m => m.name === MonitorService.primaryScreen.name)
                            ?.description ?? "")
                        : ""
                    onSelected: id => MonitorService.rememberPrimary(id)
                }
            }
        }

        SettingGroup {
            visible: MonitorService.arranged
            title: Tr.t("Saved layout")
            note: Tr.t("Stored for this specific combination of displays.")

            SettingRow {
                label: Tr.t("Reset layout")
                reading: Tr.t("Revert to Hyprland's default display placement")

                PillButton {
                    text: Tr.t("Reset")
                    onClicked: MonitorService.forget()
                }
            }
        }
    }


    // ── SELECTED SCREEN ─────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "screen"

        // A chooser, not a setting: with one screen it has nothing to offer.
        SettingGroup {
            visible: !root.single
            title: Tr.t("Select display")

            SettingRow {
                label: Tr.t("Display")
                reading: root.current
                    ? `${root.current.make} ${root.current.model}`.trim() : ""

                SegmentedControl {
                    options: root.screenOptions
                    current: root.current?.description ?? ""
                    onSelected: id => root.chosen = id
                }
            }
        }

        // Named for the screen, and the monitor's own make and model.
        SettingGroup {
            visible: !!root.current
            title: root.current
                ? [root.current.name, `${root.current.make} ${root.current.model}`.trim()]
                    .filter(part => part !== "").join(" · ")
                : ""

            SettingRow {
                label: Tr.t("Enabled")
                // Disabled: out of the layout, workspaces moved off it. DPMS
                // off: still in the layout with its workspaces, just dark.
                reading: {
                    if (root.currentOff)
                        return Tr.t("Off — removed from layout (still connected)")
                    if (root.current && !root.current.dpms)
                        return Tr.t("Asleep — display is off via DPMS")
                    return ""
                }
                // The last enabled screen cannot be disabled; there would be
                // no way back.
                locked: root.lastLit
                reason: Tr.t("Cannot disable the only active display")

                ToggleSwitch {
                    checked: !root.currentOff
                    onToggled: checked => root.change({ disabled: !checked })
                }
            }

            SettingRow {
                label: Tr.t("Scale")
                locked: root.currentOff
                reason: Tr.t("Display is disabled")

                SegmentedControl {
                    options: [
                        { id: "1",    label: "1×" },
                        { id: "1.25", label: "1.25×" },
                        { id: "1.5",  label: "1.5×" },
                        { id: "1.75", label: "1.75×" },
                        { id: "2",    label: "2×" }
                    ]
                    current: String(Number((root.current?.scale ?? 1).toFixed(2)))
                    onSelected: id => root.change({ scale: Number(id) })
                }
            }

            SettingRow {
                label: Tr.t("Rotation")
                locked: root.currentOff
                reason: Tr.t("Display is disabled")

                SegmentedControl {
                    options: root.rotations.map(entry => ({
                        id: String(entry.id), label: entry.label
                    }))
                    current: String(root.current?.transform ?? 0)
                    onSelected: id => root.change({ transform: Number(id) })
                }
            }

            SettingRow {
                label: Tr.t("Variable refresh rate (VRR)")
                locked: root.currentOff
                reason: Tr.t("Display is disabled")

                ToggleSwitch {
                    checked: (root.current?.vrr ?? 0) !== 0
                    onToggled: checked => root.change({ vrr: checked ? 1 : 0 })
                }
            }
        }

        SettingGroup {
            visible: !!root.current
            title: Tr.t("Resolution")
            note: Tr.t("Supported display modes, largest first.")
            hint: Tr.t("Lists modes reported by the display. Selecting a resolution picks its highest refresh rate.")

            SettingBlock {
                padding: 6
                enabled: !root.currentOff
                opacity: root.currentOff ? 0.55 : 1

                Behavior on opacity { NumberAnimation { duration: Theme.durationFast } }

                ListView {
                    id: resolutions

                    Layout.fillWidth: true
                    Layout.preferredHeight: 148
                    clip: true
                    model: root.current?.resolutions ?? []
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: line

                        required property var modelData

                        readonly property bool active:
                            !!root.current
                            && line.modelData.width === root.current.width
                            && line.modelData.height === root.current.height

                        width: resolutions.width
                        height: 32
                        radius: Theme.radiusSmall
                        color: active ? Theme.accent
                            : (hover.containsMouse ? Theme.islandSurfaceHover : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10

                            Text {
                                Layout.fillWidth: true
                                text: `${line.modelData.width} × ${line.modelData.height}`
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall
                                color: line.active ? Theme.accentText : Theme.text
                            }

                            Text {
                                text: `${line.modelData.refreshes[0]} Hz`
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeLabel
                                color: line.active ? Theme.accentText : Theme.textMuted
                            }
                        }

                        MouseArea {
                            id: hover

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.change({
                                mode: `${line.modelData.width}x${line.modelData.height}@`
                                      + line.modelData.refreshes[0].toFixed(2)
                            })
                        }
                    }
                }
            }

            SettingRow {
                label: Tr.t("Refresh rate")
                reading: `${(root.current?.refresh ?? 0).toFixed(2)} Hz`
                locked: root.currentOff || (root.currentRefreshes?.length ?? 0) < 2
                reason: root.currentOff
                    ? Tr.t("The screen is off") : Tr.t("The only rate at this resolution")

                Row {
                    spacing: 6

                    Repeater {
                        model: root.currentRefreshes

                        PillButton {
                            required property var modelData

                            text: `${modelData} Hz`
                            active: Math.abs((root.current?.refresh ?? 0) - modelData) < 0.05
                            onClicked: root.change({
                                mode: `${root.current.width}x${root.current.height}@`
                                      + modelData.toFixed(2)
                            })
                        }
                    }
                }
            }
        }

        // Every screen's brightness, not the selected one's.
        SettingGroup {
            title: Tr.t("Brightness")

            SettingRow {
                label: Tr.t("Dim below minimum backlight")
                reading: SettingsService.brightnessBelowFloor
                    ? Tr.t("Software dimming past minimum hardware brightness") : Tr.t("Stop at minimum hardware brightness")

                ToggleSwitch {
                    checked: SettingsService.brightnessBelowFloor
                    onToggled: checked => SettingsService.set("brightnessBelowFloor", checked)
                }
            }
        }
    }


    // ── LID ─────────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "lid"

        SettingGroup {
            title: Tr.t("When the lid closes")
            note: Tr.t("Applies when an external display is connected.")
            hint: Tr.t("With no external display connected, closing the lid lets logind suspend the laptop. When an external display is connected, the shell can turn off the built-in display and move its workspaces over.")

            SettingTiles {
                label: Tr.t("Built-in display")
                reading: SettingsService.lidPolicy === "off"
                    ? Tr.t("Turn off and move workspaces to external display")
                    : (SettingsService.lidPolicy === "keep"
                        ? Tr.t("Keep active while closed")
                        : Tr.t("Handled by system (logind)"))
                locked: MonitorService.internalName === ""
                reason: Tr.t("No built-in laptop display detected")

                PreviewTile {
                    caption: Tr.t("Turn off")
                    selected: SettingsService.lidPolicy === "off"
                    onPicked: SettingsService.set("lidPolicy", "off")

                    LidPreview {
                        anchors.centerIn: parent
                        lit: false
                        external: true
                    }
                }

                PreviewTile {
                    caption: Tr.t("Keep on")
                    selected: SettingsService.lidPolicy === "keep"
                    onPicked: SettingsService.set("lidPolicy", "keep")

                    LidPreview {
                        anchors.centerIn: parent
                        lit: true
                        external: true
                    }
                }

                PreviewTile {
                    caption: Tr.t("System default")
                    selected: SettingsService.lidPolicy === "system"
                    onPicked: SettingsService.set("lidPolicy", "system")

                    LidPreview {
                        anchors.centerIn: parent
                        lit: true
                        external: false
                    }
                }
            }
        }

        SettingGroup {
            title: Tr.t("Current status")
            note: Tr.t("Detected display hardware state.")

            SettingRow {
                label: Tr.t("Built-in display")
                reading: {
                    if (MonitorService.internalName === "")
                        return Tr.t("Not detected")
                    const found = MonitorService.internal
                    if (!found)
                        return Tr.t("Not detected")
                    if (found.disabled)
                        return Tr.t("%1 — disabled").arg(found.name)
                    return Tr.t("%1 — active").arg(found.name)
                }

                Text {
                    text: MonitorService.internal
                        && !MonitorService.internal.disabled ? "󰍹" : "󰶐"
                    font.family: Theme.fontMono
                    font.pixelSize: 15
                    color: Theme.textMuted
                }
            }

            SettingRow {
                label: Tr.t("External displays")
                reading: {
                    const others = root.monitors.filter(
                        m => m.name !== MonitorService.internalName)
                    if (others.length === 0)
                        return Tr.t("None — lid close handled by system")
                    return others.map(m => m.name).join(", ")
                }

                Text {
                    text: String(root.monitors.filter(
                        m => m.name !== MonitorService.internalName).length)
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }
            }
        }
    }
}
