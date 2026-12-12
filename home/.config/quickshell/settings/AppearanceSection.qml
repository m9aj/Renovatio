// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   A P P E A R A N C E   S E C T I O N                                    │
// │   appearance · palette, windows, fonts and motion                        │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// The wallpaper and its palette, the terminal, type and the shell's motion.
// What Hyprland does to windows is `WindowsSection`.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    signal panelRequested(string panel)

    Component.onCompleted: FontService.load()

    // The names `theme_manager.py` takes in `themeTargets`.
    readonly property var themeApplications: [
        { id: "terminal", label: "kitty" },
        { id: "cava", label: "cava" }, { id: "micro", label: "micro" },
        { id: "gtk", label: "GTK" },
        { id: "qt", label: Tr.t("Qt and KDE") },
        { id: "vscodium", label: "Code-OSS" },
        { id: "zen", label: "Zen" }, { id: "nautilus", label: "Nautilus" }
    ]

    function themeTargetOn(id: string): bool {
        const targets = SettingsService.themeTargets
        return SettingsService.shapeOf(targets) !== "list" || targets.indexOf(id) >= 0
    }

    // Null stays for "all", so a program added later is on by default.
    function setThemeTarget(id: string, on: bool): void {
        const kept = root.themeApplications.map(app => app.id)
            .filter(name => name === id ? on : root.themeTargetOn(name))
        SettingsService.set("themeTargets", kept.length === root.themeApplications.length ? null : kept)
    }

    // ── WALLPAPER ───────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "wallpaper"

        // Theme and wallpaper are chosen in the island's appearance panel;
        // this row only opens it.
        SettingGroup {
            title: Tr.t("Theme")
            note: Tr.t("The color palette is generated from your wallpaper.")
            hint: Tr.t("Opens the island appearance panel to pick wallpapers and color palettes together.")

            SettingRow {
                label: Tr.t("Theme & wallpaper")
                reading: Tr.t(Theme.activeName)

                PillButton {
                    text: Tr.t("Open")
                    icon: "󰏘"
                    active: true
                    implicitWidth: 92
                    implicitHeight: 30
                    onClicked: root.panelRequested("appearance")
                }
            }
        }

        SettingGroup {
            title: Tr.t("Day & Night")
            note: Tr.t("Switch between a Day and Night theme + wallpaper pair manually or on a schedule.")
            hint: Tr.t("Also updates GTK color-scheme (light/dark). Click 'Use current' to save your active theme and wallpaper as either the Day or Night preset.")

            SettingRow {
                label: Tr.t("Active mode")
                reading: DayNightService.isDay
                    ? Tr.t("Day preset active") : Tr.t("Night preset active")

                SegmentedControl {
                    options: [
                        { id: "day", label: Tr.t("Day") },
                        { id: "night", label: Tr.t("Night") }
                    ]
                    current: SettingsService.dayNightMode
                    onSelected: id => DayNightService.applyMode(id)
                }
            }

            SettingRow {
                label: Tr.t("Automatic schedule")
                reading: SettingsService.dayNightEnabled
                    ? Tr.t("Switch automatically at scheduled times")
                    : Tr.t("Manual switching only")

                ToggleSwitch {
                    checked: SettingsService.dayNightEnabled
                    onToggled: checked => SettingsService.set("dayNightEnabled", checked)
                }
            }

            SettingField {
                label: Tr.t("Day starts at")
                placeholder: "07:00"
                enabled: SettingsService.dayNightEnabled
                opacity: enabled ? 1 : 0.45
                value: SettingsService.dayStart
                onEdited: value => {
                    const trimmed = value.trim()
                    if (/^([01]?\d|2[0-3]):[0-5]\d$/.test(trimmed))
                        SettingsService.set("dayStart", trimmed)
                }
            }

            SettingField {
                label: Tr.t("Night starts at")
                placeholder: "19:00"
                enabled: SettingsService.dayNightEnabled
                opacity: enabled ? 1 : 0.45
                value: SettingsService.nightStart
                onEdited: value => {
                    const trimmed = value.trim()
                    if (/^([01]?\d|2[0-3]):[0-5]\d$/.test(trimmed))
                        SettingsService.set("nightStart", trimmed)
                }
            }

            SettingRow {
                label: Tr.t("Day preset")
                reading: {
                    const name = DayNightService.themeLabel(SettingsService.dayTheme)
                    const wall = SettingsService.dayWallpaper
                        ? SettingsService.dayWallpaper.split("/").pop()
                        : Tr.t("Keep wallpaper")
                    return `${name} · ${wall}`
                }

                PillButton {
                    text: Tr.t("Use current")
                    icon: "󰖙"
                    implicitHeight: 30
                    onClicked: DayNightService.captureCurrentAs("day")
                }
            }

            SettingRow {
                label: Tr.t("Night preset")
                reading: {
                    const name = DayNightService.themeLabel(SettingsService.nightTheme)
                    const wall = SettingsService.nightWallpaper
                        ? SettingsService.nightWallpaper.split("/").pop()
                        : Tr.t("Keep wallpaper")
                    return `${name} · ${wall}`
                }

                PillButton {
                    text: Tr.t("Use current")
                    icon: "󰖔"
                    implicitHeight: 30
                    onClicked: DayNightService.captureCurrentAs("night")
                }
            }
        }

        // Each tile loops its awww transition in miniature.
        SettingGroup {
            title: Tr.t("Transition")
            note: Tr.t("Animation used when switching wallpapers.")
            hint: Tr.t("Random picks a different transition effect each time the wallpaper changes.")

            SettingTiles {
                label: Tr.t("Effect")

                Repeater {
                    model: WallpaperService.transitions

                    PreviewTile {
                        id: transitionTile

                        required property var modelData

                        stageHeight: 52
                        caption: Tr.t(transitionTile.modelData.label)
                        selected: SettingsService.wallpaperTransition === transitionTile.modelData.id
                        onPicked: SettingsService.set("wallpaperTransition", transitionTile.modelData.id)

                        WallpaperTransitionPreview {
                            anchors.centerIn: parent
                            effect: transitionTile.modelData.id
                        }
                    }
                }
            }
        }

        // What `theme_manager.py` writes when the palette changes. Left on,
        // each program gets a theme file in its own config folder.
        SettingGroup {
            title: Tr.t("Themed apps")
            note: Tr.t("Applications that receive generated theme files when your palette changes.")
            hint: Tr.t("Each enabled app gets an updated theme config in its config directory whenever your wallpaper palette changes. Disable an app to manage its theme manually.")

            Repeater {
                model: root.themeApplications

                SettingRow {
                    id: applicationRow

                    required property var modelData

                    label: applicationRow.modelData.label

                    ToggleSwitch {
                        checked: root.themeTargetOn(applicationRow.modelData.id)
                        onToggled: checked => root.setThemeTarget(applicationRow.modelData.id, checked)
                    }
                }
            }
        }
    }

    // ── TERMINAL ────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "terminal"

        SettingGroup {
            title: Tr.t("Terminal surface")
            note: Tr.t("Background material for kitty.")
            hint: Tr.t("Classic is solid dark, Glass is tinted frosted blur, and Liquid is a clear frosted pane. Terminal font is set under Fonts.")

            GroundRow {
                key: "terminalGround"
            }
        }
    }

    // ── TYPE ────────────────────────────────────────────────────────────────
    //
    // Families come from fontconfig: Qt silently substitutes a family that is
    // not installed, so a typed name could look applied when it is not.

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "type"

        SettingGroup {
            title: Tr.t("Interface font")
            note: Tr.t("Font used across Quickshell.")

            SettingBlock {
                padding: 6

                FontPicker {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 132
                    families: FontService.sans
                    current: SettingsService.fontFamily
                    sample: Tr.t("The quick brown fox 0123")
                    onPicked: family => SettingsService.set("fontFamily", family)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Monospace font")
            note: Tr.t("Used for bar icons, numeric readouts, and kitty.")
            hint: Tr.t("kitty uses this font so your terminal and shell match. Must be a Nerd Font, otherwise bar icons will appear as missing glyphs.")

            SettingBlock {
                padding: 6

                FontPicker {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 132
                    families: FontService.mono
                    current: SettingsService.fontMono
                    sample: "il1 O0 {} => 0123"
                    warning: Tr.t("Requires a Nerd Font patched family.")
                    onPicked: family => SettingsService.set("fontMono", family)
                }
            }
        }
    }

    // ── MOTION ──────────────────────────────────────────────────────────────
    //
    // The shell's own pace; the windows' animation is Hyprland's, on the
    // Windows page, and neither can use the other's curves.

    ColumnLayout {
        Layout.fillWidth: true
        spacing: root.spacing
        visible: root.tab === "motion"

        SettingGroup {
            title: Tr.t("Game mode")
            note: Tr.t("Disable animations and effects for gaming or battery saving.")
            hint: Tr.t("Pauses shell animations and audio spectrum, switches surfaces to solid without shadows, and disables Hyprland animations, blur, shadows, and glass. Your settings are preserved and restored when turned off.")

            SettingRow {
                label: Tr.t("Game mode")
                reading: ShortcutService.current("Shell · Turn game mode on or off")

                ToggleSwitch {
                    checked: SettingsService.gameMode
                    onToggled: checked => SettingsService.set("gameMode", checked)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Shell animations")
            note: Tr.t("Timing and easing for the island, panels, and modules.")

            // Named only when no preset matches, since the chosen tile
            // already says which it is.
            SettingTiles {
                label: Tr.t("Speed")
                reading: Theme.motionPresets.some(
                    row => row.scale === SettingsService.motionScale
                        && row.curve === SettingsService.motionCurve) ? "" : Tr.t("Custom")

                Repeater {
                    model: Theme.motionPresets

                    PreviewTile {
                        id: shellTile

                        required property var modelData

                        stageHeight: 52
                        caption: Tr.t(shellTile.modelData.label)
                        selected: SettingsService.motionScale === shellTile.modelData.scale
                            && SettingsService.motionCurve === shellTile.modelData.curve
                        onPicked: {
                            SettingsService.set("motionScale", shellTile.modelData.scale)
                            SettingsService.set("motionCurve", shellTile.modelData.curve)
                        }

                        IslandMotionPreview {
                            anchors.centerIn: parent
                            preset: shellTile.modelData
                        }
                    }
                }
            }
        }
    }
}
