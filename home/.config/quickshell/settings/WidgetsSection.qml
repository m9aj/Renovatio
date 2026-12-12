// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   W I D G E T S   S E C T I O N                                          │
// │   desktop · arranging, the widgets' look, and when they leave            │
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
import "../desktop"

// The desktop under the windows: the way into arranging it, the look every
// widget follows unless it has its own, and what leaves when a window opens.
// Widgets are placed, resized and styled on the desktop itself; this page
// only enters that mode.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    // `SettingsPanel` closes the window on this.
    signal arranging()

    SettingGroup {
        title: Tr.t("Desktop widgets")
        note: Tr.t("Widgets are arranged directly on the wallpaper.")
        hint: Tr.t("Click Edit to enter layout mode: drag widgets onto the grid, drag a corner to resize, click to customize appearance, or drop back onto the tray to remove. Press Escape or right-click to exit.")

        SettingRow {
            label: Tr.t("Arrange widgets")
            reading: DesktopService.widgets.length > 0
                ? `${DesktopService.widgets.length} ${Tr.t("active on desktop")}`
                : Tr.t("No widgets added yet")

            PillButton {
                text: Tr.t("Edit")
                implicitHeight: 30
                onClicked: {
                    // The card opens on the screen this window is on.
                    DesktopService.edit(true, root.QsWindow.window?.screen?.name
                        || MonitorService.effectivePrimaryName)
                    root.arranging()
                }
            }
        }
    }

    SettingGroup {
        title: Tr.t("Appearance")
        note: Tr.t("Default widget styling unless overridden per widget.")
        hint: Tr.t("Click any widget while arranging to override these defaults. Modern displays clean figures with labels, Analog draws dials and gauges, and Sticker renders colored cutouts.")

        SettingTiles {
            label: Tr.t("Style")

            Repeater {
                model: DesktopService.themes

                PreviewTile {
                    id: themeTile

                    required property var modelData

                    stageHeight: 64
                    caption: Tr.t(themeTile.modelData.label)
                    selected: SettingsService.desktopTheme === themeTile.modelData.id
                    onPicked: SettingsService.set("desktopTheme", themeTile.modelData.id)

                    ThemeSwatch {
                        anchors.centerIn: parent
                        theme: themeTile.modelData.id
                        factor: 0.3
                    }
                }
            }
        }

        GroundRow {
            key: "desktopGround"
        }

        SettingSlider {
            label: Tr.t("Background opacity")
            value: SettingsService.desktopOpacity
            from: 0
            to: 100
            stepSize: 5
            unit: "%"
            onMoved: value => SettingsService.set("desktopOpacity", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Drop shadow")
            reading: SettingsService.widgetShadow
                ? Tr.t("Elevated above the wallpaper") : Tr.t("Flat")

            ToggleSwitch {
                checked: SettingsService.widgetShadow
                onToggled: checked => SettingsService.set("widgetShadow", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Behavior")
        note: Tr.t("What hides automatically when windows open on a workspace.")
        hint: Tr.t("When enabled, the audio spectrum pauses and hides whenever a window is open on the workspace. When disabled, it stays visible behind windows.")

        SettingRow {
            label: Tr.t("Audio spectrum")
            reading: SettingsService.spectrumOnEmpty
                ? Tr.t("Hide when windows are open") : Tr.t("Always visible behind windows")

            ToggleSwitch {
                checked: SettingsService.spectrumOnEmpty
                onToggled: checked => SettingsService.set("spectrumOnEmpty", checked)
            }
        }
    }
}
