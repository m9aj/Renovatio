// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B A R   S E C T I O N                                                  │
// │   bar · style, layout, workspaces and notifications                      │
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

// Four parts: how the bar is drawn (`style`), what it carries and the island's
// clock/activities (`layout`), its workspaces and startup apps (`workspaces`),
// and the notifications that take over the island (`notifications`).
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // A live clock, so the format tiles show the real time in the real
    // typeface.
    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }

    readonly property var startupApps: Array.from(SettingsService.workspaceStartupApps ?? [])
    property int newAppWorkspace: 1

    function addStartupApp(workspace: int, command: string): void {
        const trimmed = command.trim()
        if (trimmed === "")
            return
        const next = root.startupApps.map(item => Object.assign({}, item))
        next.push({ workspace: Math.max(1, Math.min(HyprlandService.maximum, workspace)),
                    command: trimmed })
        SettingsService.set("workspaceStartupApps", next)
    }

    function removeStartupApp(index: int): void {
        SettingsService.set("workspaceStartupApps", root.startupApps.filter((item, at) => at !== index))
    }

    // ── STYLE ───────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "style"

        SettingGroup {
            title: Tr.t("Shape")
            note: Tr.t("How the top bar and island are drawn.")
            hint: Tr.t("Choose between a single unified island, modules grouped around the island (centered or edge-aligned), or a full-width bezel along the top edge. Side modules are configured in Layout.")

            SettingTiles {
                label: Tr.t("Style")
                reading: Tr.t((SettingsService.barStyles.find(
                    entry => entry.id === SettingsService.barStyle) ?? { note: "" }).note)

                PreviewTile {
                    caption: Tr.t("One island")
                    selected: SettingsService.barStyle === "island"
                    onPicked: SettingsService.set("barStyle", "island")

                    BarPreview {
                        anchors.centerIn: parent
                        attached: SettingsService.islandAttached
                        barStyle: "island"
                    }
                }

                PreviewTile {
                    caption: Tr.t("Grouped")
                    selected: SettingsService.barStyle === "grouped"
                        || SettingsService.barStyle === "spread"
                    onPicked: {
                        if (SettingsService.barStyle !== "grouped"
                                && SettingsService.barStyle !== "spread")
                            SettingsService.set("barStyle", "grouped")
                    }

                    BarPreview {
                        anchors.centerIn: parent
                        attached: SettingsService.islandAttached
                        barStyle: SettingsService.barStyle === "spread" ? "spread" : "grouped"
                    }
                }

                PreviewTile {
                    caption: Tr.t("Bezel")
                    selected: SettingsService.barStyle === "bezel"
                    onPicked: SettingsService.set("barStyle", "bezel")

                    BarPreview {
                        anchors.centerIn: parent
                        attached: SettingsService.islandAttached
                        barStyle: "bezel"
                    }
                }
            }

            SettingTiles {
                label: Tr.t("Position")
                locked: SettingsService.barStyle === "bezel"
                reason: Tr.t("Bezel is always attached to the top edge")
                reading: SettingsService.notched
                    ? Tr.t("Attached to the top edge")
                    : Tr.t("Floating below the top edge")

                PreviewTile {
                    caption: Tr.t("Floating")
                    selected: !SettingsService.islandAttached
                    onPicked: SettingsService.set("islandAttached", false)

                    BarPreview {
                        anchors.centerIn: parent
                        attached: false
                        barStyle: SettingsService.barStyle
                    }
                }

                PreviewTile {
                    caption: Tr.t("Notch")
                    selected: SettingsService.islandAttached
                    onPicked: SettingsService.set("islandAttached", true)

                    BarPreview {
                        anchors.centerIn: parent
                        attached: true
                        barStyle: SettingsService.barStyle
                    }
                }
            }

            SettingRow {
                label: Tr.t("Placement")
                reading: SettingsService.barStyle === "spread"
                    ? Tr.t("Workspaces and modules pushed to the screen edges")
                    : Tr.t("Workspaces, island, and modules centered together")
                locked: SettingsService.barStyle === "island"
                    || SettingsService.barStyle === "bezel"
                reason: Tr.t("Only applies when Grouped is selected")

                SegmentedControl {
                    options: [
                        { id: "grouped", label: Tr.t("Centered") },
                        { id: "spread",  label: Tr.t("Edge-aligned") }
                    ]
                    current: SettingsService.barStyle === "spread" ? "spread" : "grouped"
                    onSelected: id => {
                        SettingsService.set("barStyle", id)
                        if (id === "grouped" && SettingsService.barSides === "island")
                            SettingsService.set("barSides", "capsule")
                    }
                }
            }

            // Locked in one capsule or bezel, where the sides sit on its band.
            SettingRow {
                label: Tr.t("Sides")
                reading: SettingsService.barSides === "bare"
                    ? Tr.t("Icons directly on the wallpaper")
                    : SettingsService.barSides === "island"
                        ? Tr.t("Combined islands flush with screen edges")
                        : Tr.t("Each group in its own capsule")
                locked: SettingsService.barStyle === "island" || SettingsService.barStyle === "bezel"
                reason: Tr.t("Modules sit inside the main bar")

                SegmentedControl {
                    options: SettingsService.barStyle === "spread"
                        ? [
                            { id: "capsule", label: Tr.t("Capsules") },
                            { id: "island", label: Tr.t("Side islands") },
                            { id: "bare", label: Tr.t("On wallpaper") }
                          ]
                        : [
                            { id: "capsule", label: Tr.t("Capsules") },
                            { id: "bare", label: Tr.t("On wallpaper") }
                          ]
                    current: SettingsService.barSides
                    onSelected: id => SettingsService.set("barSides", id)
                }
            }

            SettingRow {
                label: Tr.t("Show on all displays")
                reading: SettingsService.barEverywhere
                    ? Tr.t("Bar shown on every connected display")
                    : Tr.t("Bar shown only on the active display")
                locked: Quickshell.screens.length < 2
                reason: Tr.t("Only one display connected")

                ToggleSwitch {
                    checked: SettingsService.barEverywhere
                    onToggled: checked => SettingsService.set("barEverywhere", checked)
                }
            }

            SettingRow {
                label: Tr.t("Auto-hide")
                reading: SettingsService.barAutohide
                    ? Tr.t("Hidden until pointer reaches top edge")
                    : Tr.t("Always visible")

                ToggleSwitch {
                    checked: SettingsService.barAutohide
                    onToggled: checked => SettingsService.set("barAutohide", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Dimensions")
            note: Tr.t("Changes apply live to the bar as you drag the sliders.")
            hint: Tr.t("Bar items scale with bar height. Top margin sets the gap from the top edge (ignored in Notch mode), and side margin sets horizontal padding from screen edges.")

            SettingSlider {
                label: Tr.t("Bar height")
                value: SettingsService.barHeight
                from: 24
                to: 48
                unit: " px"
                onMoved: value => SettingsService.set("barHeight", Math.round(value))
            }

            SettingSlider {
                label: Tr.t("Top margin")
                value: SettingsService.barMargin
                from: 0
                to: 32
                unit: " px"
                onMoved: value => SettingsService.set("barMargin", Math.round(value))
            }

            SettingSlider {
                label: Tr.t("Side margin")
                value: SettingsService.barSideMargin
                from: 0
                to: 48
                unit: " px"
                onMoved: value => SettingsService.set("barSideMargin", Math.round(value))
            }
        }

        SettingGroup {
            title: Tr.t("Surface")
            note: Tr.t("Material used for the bar and island.")
            hint: Tr.t("Classic is solid dark, Glass is tinted frosted blur, and Liquid is a clear frosted pane that lets wallpaper colors through.")

            GroundRow {
                key: "surfaceStyle"
            }

            SettingRow {
                label: Tr.t("Drop shadow")
                reading: SettingsService.barShadow
                    ? Tr.t("Elevated above the wallpaper") : Tr.t("Flat")

                ToggleSwitch {
                    checked: SettingsService.barShadow
                    onToggled: checked => SettingsService.set("barShadow", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Screen corners")

            SettingRow {
                label: Tr.t("Rounded screen corners")
                reading: SettingsService.screenCorners
                    ? Tr.t("Round outer display corners to match windows")
                    : Tr.t("Square display corners")

                ToggleSwitch {
                    checked: SettingsService.screenCorners
                    onToggled: checked => SettingsService.set("screenCorners", checked)
                }
            }

            SettingSlider {
                label: Tr.t("Corner radius")
                value: SettingsService.screenCornerRadius
                from: 4
                to: 40
                unit: " px"
                locked: !SettingsService.screenCorners
                reason: Tr.t("Rounded screen corners are disabled")
                onMoved: value => SettingsService.set("screenCornerRadius", Math.round(value))
            }
        }
    }

    // ── LAYOUT ──────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "layout"

        ModulesPart {
            Layout.fillWidth: true
            spacing: root.spacing
        }

        // The tray items the applications have now, to leave out of the bar.
        SettingGroup {
            visible: TrayService.all.length > 0
            title: Tr.t("System tray")
            note: Tr.t("Applications currently showing a tray icon.")

            Repeater {
                model: ScriptModel {
                    objectProp: "id"
                    values: TrayService.all
                }

                SettingRow {
                    id: trayRow

                    required property var modelData
                    readonly property bool shown: Array.from(SettingsService.trayHidden ?? [])
                        .indexOf(trayRow.modelData.id) < 0

                    label: trayRow.modelData.tooltipTitle || trayRow.modelData.title || trayRow.modelData.id
                    reading: trayRow.modelData.id

                    ToggleSwitch {
                        checked: trayRow.shown
                        onToggled: checked => {
                            const rest = Array.from(SettingsService.trayHidden ?? [])
                                .filter(id => id !== trayRow.modelData.id)
                            SettingsService.set("trayHidden", checked ? rest : rest.concat([trayRow.modelData.id]))
                        }
                    }
                }
            }
        }

        SettingGroup {
            title: Tr.t("Island")
            note: Tr.t("Hover and media behavior for the top island.")

            SettingRow {
                label: Tr.t("Preview on hover")
                reading: SettingsService.islandSummary
                    ? Tr.t("Hovering over the island opens a quick summary")
                    : Tr.t("Click only")

                ToggleSwitch {
                    checked: SettingsService.islandSummary
                    onToggled: checked => SettingsService.set("islandSummary", checked)
                }
            }

            SettingRow {
                label: Tr.t("Audio spectrum")
                reading: SettingsService.islandSpectrum ? Tr.t("Animate with playing audio") : Tr.t("Static music icon")

                ToggleSwitch {
                    checked: SettingsService.islandSpectrum
                    onToggled: checked => SettingsService.set("islandSpectrum", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Clock")
            note: Tr.t("Time and date format shown on the island.")
            hint: Tr.t("Showing seconds updates the clock every second.")

            SettingTiles {
                label: Tr.t("Time format")

                Repeater {
                    model: SettingsService.clockFormats

                    PreviewTile {
                        id: formatTile

                        required property var modelData

                        caption: Tr.t(formatTile.modelData.label)
                        selected: SettingsService.clockFormat === formatTile.modelData.id
                        onPicked: SettingsService.set("clockFormat", formatTile.modelData.id)

                        Text {
                            anchors.centerIn: parent
                            text: Tr.date(clock.date, SettingsService.clockShowsSeconds
                                ? formatTile.modelData.id.replace("mm", "mm:ss")
                                : formatTile.modelData.id)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLarge
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }
                    }
                }
            }

            SettingRow {
                label: Tr.t("Show date")
                reading: SettingsService.clockShowsDate
                    ? Tr.t("Displayed beside the time") : Tr.t("Time only")

                ToggleSwitch {
                    checked: SettingsService.clockShowsDate
                    onToggled: checked => SettingsService.set("clockShowsDate", checked)
                }
            }

            SettingRow {
                label: Tr.t("Show seconds")

                ToggleSwitch {
                    checked: SettingsService.clockShowsSeconds
                    onToggled: checked => SettingsService.set("clockShowsSeconds", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Beside the clock")
            note: Tr.t("Active indicators shown on either side of the clock (up to two).")
            hint: Tr.t("Screen recordings always appear first (click to stop). Privacy indicators, timers, and media appear while active. Workspace indicator is useful when the workspace strip is hidden.")

            Repeater {
                model: SettingsService.besideChoices

                SettingRow {
                    id: besideRow

                    required property string modelData

                    readonly property bool privacy: besideRow.modelData === "privacy"
                    readonly property bool workspace: besideRow.modelData === "workspace"
                    readonly property bool on: SettingsService.beside(besideRow.modelData)

                    label: besideRow.privacy ? Tr.t("Privacy")
                        : besideRow.workspace ? Tr.t("Workspace")
                        : Tr.t(ModuleService.entry(besideRow.modelData).name)
                    reading: besideRow.privacy
                        ? (besideRow.on ? Tr.t("Microphone, camera, or screen share indicator") : Tr.t("Hidden"))
                        : besideRow.workspace
                            ? (besideRow.on ? Tr.t("Current workspace number") : Tr.t("Hidden"))
                        : besideRow.on
                            ? Tr.t("Shown on the island while active") : Tr.t("Bar module only")

                    ToggleSwitch {
                        checked: SettingsService.beside(besideRow.modelData)
                        onToggled: checked => SettingsService.setBeside(besideRow.modelData, checked)
                    }
                }
            }
        }
    }

    // ── WORKSPACES ──────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "workspaces"

        SettingGroup {
            title: Tr.t("Workspaces")
            note: Tr.t("Pinned workspaces are always visible; extra workspaces appear only when occupied.")

            SettingBlock {
                WorkspaceStyles {
                    Layout.fillWidth: true
                }
            }

            SettingRow {
                label: Tr.t("App icons")
                reading: SettingsService.workspaceApps
                    ? Tr.t("Show open app icons on the active workspace")
                    : Tr.t("Workspace indicators only")

                ToggleSwitch {
                    checked: SettingsService.workspaceApps
                    onToggled: checked => SettingsService.set("workspaceApps", checked)
                }
            }

            SettingRow {
                label: Tr.t("Show numbers while holding Super")
                reading: SettingsService.workspaceNumbersOnSuper
                    ? Tr.t("Temporarily display workspace numbers")
                    : Tr.t("Keep current indicator style")

                ToggleSwitch {
                    checked: SettingsService.workspaceNumbersOnSuper
                    onToggled: checked => SettingsService.set("workspaceNumbersOnSuper", checked)
                }
            }

            SettingSlider {
                label: Tr.t("Pinned workspaces")
                value: HyprlandService.slots
                from: 1
                to: HyprlandService.maximum
                onMoved: value => SettingsService.set("workspaceCount", Math.round(value))
            }

            SettingSlider {
                label: Tr.t("Maximum workspaces")
                // Per screen, each screen has ten.
                value: HyprlandService.maximum
                from: 4
                to: HyprlandService.perScreen ? 10 : 20
                onMoved: value => {
                    const max = Math.round(value)
                    SettingsService.set("workspaceMax", max)
                    // The ceiling cannot end up below the floor.
                    if (SettingsService.workspaceCount > max)
                        SettingsService.set("workspaceCount", max)
                }
            }

            SettingRow {
                label: Tr.t("Workspace numbering")
                reading: SettingsService.workspaceNumbers === "real"
                    ? Tr.t("Use global workspace IDs (e.g., 23)")
                    : Tr.t("Number each display from 1")
                locked: !HyprlandService.perScreen
                reason: Tr.t("Only applies in Per-display workspace mode")

                SegmentedControl {
                    options: [
                        { id: "block", label: Tr.t("From 1") },
                        { id: "real", label: Tr.t("Global") }
                    ]
                    current: SettingsService.workspaceNumbers
                    onSelected: id => SettingsService.set("workspaceNumbers", id)
                }
            }

            SettingRow {
                label: Tr.t("Multi-display mode")
                reading: HyprlandService.perScreen
                    ? Tr.t("10 dedicated workspaces per display (1–10, 11–20, ...)")
                    : Tr.t("All displays share the same workspaces")
                locked: Quickshell.screens.length < 2
                reason: Tr.t("Only one display connected")

                SegmentedControl {
                    options: [
                        { id: "shared", label: Tr.t("Shared") },
                        { id: "screen", label: Tr.t("Per display") }
                    ]
                    current: SettingsService.workspaceMode
                    onSelected: id => SettingsService.set("workspaceMode", id)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Default workspace apps")
            note: Tr.t("Applications started silently on a chosen workspace when the session begins.")
            hint: Tr.t("Each command runs with Hyprland's silent workspace rule on login, so the app opens on that workspace without pulling focus away.")

            Repeater {
                model: ScriptModel {
                    values: root.startupApps
                }

                SettingRow {
                    id: startupRow

                    required property var modelData
                    required property int index

                    label: startupRow.modelData.command ?? ""
                    reading: `${Tr.t("Workspace")} ${startupRow.modelData.workspace ?? 1}`

                    RowLayout {
                        spacing: 6

                        IconButton {
                            icon: "󰐊"
                            iconSize: 14
                            implicitWidth: 30
                            implicitHeight: 28
                            onClicked: Quickshell.execDetached([
                                "hyprctl", "dispatch",
                                `hl.dsp.exec_cmd(${JSON.stringify(startupRow.modelData.command ?? "")}, { workspace = "${startupRow.modelData.workspace ?? 1} silent" })`
                            ])
                        }

                        IconButton {
                            icon: "󰆴"
                            iconSize: 14
                            implicitWidth: 30
                            implicitHeight: 28
                            onClicked: root.removeStartupApp(startupRow.index)
                        }
                    }
                }
            }

            SettingBlock {
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    IconButton {
                        icon: "󰍴"
                        iconSize: 12
                        implicitWidth: 28
                        implicitHeight: 28
                        enabled: root.newAppWorkspace > 1
                        onClicked: root.newAppWorkspace = Math.max(1, root.newAppWorkspace - 1)
                    }

                    Text {
                        text: `${Tr.t("WS")} ${root.newAppWorkspace}`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeLabel
                        color: Theme.text
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 46
                    }

                    IconButton {
                        icon: "󰐕"
                        iconSize: 12
                        implicitWidth: 28
                        implicitHeight: 28
                        enabled: root.newAppWorkspace < HyprlandService.maximum
                        onClicked: root.newAppWorkspace = Math.min(HyprlandService.maximum, root.newAppWorkspace + 1)
                    }

                    LinkField {
                        id: appCommandField

                        Layout.fillWidth: true
                        placeholder: Tr.t("Command (e.g. gnome-calendar)")
                        onAccepted: appAddButton.add()
                    }

                    PillButton {
                        id: appAddButton

                        function add(): void {
                            const cmd = appCommandField.text.trim()
                            if (cmd === "")
                                return
                            root.addStartupApp(root.newAppWorkspace, cmd)
                            appCommandField.text = ""
                        }

                        text: Tr.t("Add")
                        icon: "󰐕"
                        enabled: appCommandField.text.trim() !== ""
                        onClicked: appAddButton.add()
                    }
                }
            }
        }
    }

    // ── NOTIFICATIONS ───────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "notifications"

        SettingGroup {
            title: Tr.t("Notifications")
            note: Tr.t("New notifications appear briefly in the top island.")
            hint: Tr.t("Notifications without their own timeout use the duration below; critical notifications stay until dismissed. Do Not Disturb hides popups while still collecting notifications in the Control Center.")

            // Locked while Do not disturb is on, since nothing is shown.
            SettingSlider {
                label: Tr.t("Display duration")
                value: SettingsService.notificationTimeout / 1000
                from: 2
                to: 15
                unit: " s"
                locked: NotificationService.doNotDisturb
                reason: Tr.t("Popups are silenced while Do Not Disturb is on")
                onMoved: value => SettingsService.set(
                    "notificationTimeout", Math.round(value) * 1000)
            }

            SettingRow {
                label: Tr.t("Do Not Disturb")
                reading: NotificationService.doNotDisturb
                    ? Tr.t("Notification popups silenced")
                    : Tr.t("Show notification popups")

                ToggleSwitch {
                    checked: NotificationService.doNotDisturb
                    onToggled: NotificationService.toggleDoNotDisturb()
                }
            }

            SettingRow {
                label: Tr.t("Notification history")
                reading: NotificationService.history.length > 0
                    ? `${NotificationService.history.length} ${Tr.t("in this session")}`
                    : Tr.t("Empty")

                PillButton {
                    text: Tr.t("Clear")
                    icon: "󰜉"
                    implicitWidth: 92
                    implicitHeight: 30
                    enabled: NotificationService.history.length > 0
                    onClicked: NotificationService.clearHistory()
                }
            }
        }

        // The applications that have notified this session, and any with a rule.
        SettingGroup {
            visible: appRules.count > 0
            title: Tr.t("Per-app rules")
            note: Tr.t("Notification behavior for individual applications.")

            Repeater {
                id: appRules

                model: ScriptModel {
                    values: {
                        const names = Object.keys(SettingsService.notificationRules ?? ({}))
                        for (const entry of NotificationService.history)
                            if (entry.appName && names.indexOf(entry.appName) < 0)
                                names.push(entry.appName)
                        return names.sort()
                    }
                }

                SettingRow {
                    id: appRow

                    required property string modelData
                    readonly property string rule: NotificationService.ruleFor(appRow.modelData)

                    label: appRow.modelData
                    reading: appRow.rule === "mute" ? Tr.t("Blocked completely")
                        : appRow.rule === "silent" ? Tr.t("Saved silently in Control Center")
                        : appRow.rule === "popup" ? Tr.t("Shown as popup only, not saved")
                        : Tr.t("Shown and saved normally")

                    SegmentedControl {
                        options: [
                            { id: "", label: Tr.t("Default") },
                            { id: "mute", label: Tr.t("Mute") },
                            { id: "silent", label: Tr.t("Silent") },
                            { id: "popup", label: Tr.t("Popup only") }
                        ]
                        current: appRow.rule
                        onSelected: id => {
                            const rules = Object.assign({}, SettingsService.notificationRules ?? ({}))
                            if (id === "")
                                delete rules[appRow.modelData]
                            else
                                rules[appRow.modelData] = id
                            SettingsService.set("notificationRules", rules)
                        }
                    }
                }
            }
        }

        // ── CHANGES OF STATE ────────────────────────────────────────────────

        SettingGroup {
            title: Tr.t("On-screen display (OSD)")
            note: Tr.t("Where volume, brightness, and toggle changes are shown.")
            hint: Tr.t("On the island shows all readouts in the top island. As notification sends toggle changes as notifications while keeping volume and brightness on the island. Off hides all OSD readouts.")

            SettingRow {
                label: Tr.t("Display style")

                SegmentedControl {
                    options: [
                        { id: "island", label: Tr.t("On the island") },
                        { id: "notification", label: Tr.t("As notification") },
                        { id: "off", label: Tr.t("Off") }
                    ]
                    current: SettingsService.osdStyle
                    onSelected: id => SettingsService.set("osdStyle", id)
                }
            }
        }
    }
}
