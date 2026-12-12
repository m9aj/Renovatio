// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N T R O L S   S E C T I O N                                        │
// │   control centre · its grid, and the buttons over it                     │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"
import "../bar/island/controls"

// The control centre: its grid's size (also under the island while
// arranging), the way into arranging it and back to its default, and the
// buttons of its top row. A toggles or shortcuts block picks what it carries
// in `BlockInspector`.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    // `SettingsPanel` opens the control centre, then closes the window.
    signal arranging()

    SettingGroup {
        title: Tr.t("Sound")
        note: Tr.t("Maximum volume level.")
        hint: Tr.t("Volumes above 100% are amplified and may distort. The sliders, volume keys, and CLI volume commands all share this limit.")

        SettingRow {
            label: Tr.t("Allow volume above 100%")
            reading: SettingsService.volumeMax > 100
                ? Tr.t("Maximum set to 150%") : Tr.t("Capped at 100%")

            ToggleSwitch {
                checked: SettingsService.volumeMax > 100
                onToggled: checked => SettingsService.set("volumeMax", checked ? 150 : 100)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Layout")
        note: Tr.t("Grid dimensions and block arrangement.")
        hint: Tr.t("Click Edit to arrange blocks directly on the Control Center. Drag blocks to move them, drag a corner or scroll to resize, or drop onto the bottom tray to remove. Click a toggles or shortcuts block to choose its items. Press Escape or click the edit button again to finish.")

        // The same picker as under the island while arranging.
        SettingRow {
            label: Tr.t("Grid size")
            reading: Tr.t("Click a cell to set the grid dimensions")

            GridSize {
                bare: true
            }
        }

        SettingRow {
            label: Tr.t("Arrange Control Center")

            Row {
                spacing: 8

                PillButton {
                    text: Tr.t("Reset layout")
                    implicitHeight: 30
                    onClicked: ControlsService.restore()
                }

                PillButton {
                    text: Tr.t("Edit")
                    implicitHeight: 30
                    onClicked: {
                        ControlsService.edit(true)
                        root.arranging()
                    }
                }
            }
        }
    }

    // ── THE TOP ROW ─────────────────────────────────────────────────────────

    SettingGroup {
        title: Tr.t("Header buttons")
        note: Tr.t("Quick action buttons on the top right of the Control Center.")

        SettingBlock {
            TopRowEditor {
                Layout.fillWidth: true
            }
        }
    }
}
