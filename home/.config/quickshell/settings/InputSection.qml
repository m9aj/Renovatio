// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I N P U T   S E C T I O N                                              │
// │   keyboard and pointer settings                                          │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// Keyboard and pointer. Stored in the shell's settings and pushed to Hyprland
// at login and after every reload; `hypr/modules/input.lua` holds the
// defaults.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    Component.onCompleted: {
        CompositorService.load()
        CompositorService.loadLayouts()
    }

    // "palette" follows the accent; the rest are fixed (`Theme.fixedColours`).
    // compositor.py does the recolouring.
    readonly property var cursorColors: [
        { id: "palette", label: Tr.t("Palette"), swatch: Theme.accent, palette: true }
    ].concat(Theme.fixedColours.map(entry =>
        ({ id: entry.id, label: Tr.t(entry.label), swatch: entry.id })))

    readonly property string switchOption:
        CompositorService.value("input:kb_options", "")

    readonly property int layoutCount:
        CompositorService.value("input:kb_layout", "us")
            .split(",").filter(entry => entry.trim() !== "").length


    // ── KEYBOARD ────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "keyboard"
        spacing: root.spacing

        SettingGroup {
            title: Tr.t("Keyboard layouts")
            note: Tr.t("Loaded in order; the first layout is active at login.")

            LayoutPicker {
                current: CompositorService.value("input:kb_layout", "us")
                onChanged: value => CompositorService.remember("input:kb_layout", value)
            }

            // Locked rather than hidden while only one layout is loaded.
            SettingRow {
                label: Tr.t("Switch shortcut")
                locked: root.layoutCount <= 1
                reason: Tr.t("Only one layout is configured")

                SegmentedControl {
                    options: CompositorService.layoutSwitches.map(
                        entry => ({ id: entry.id, label: Tr.t(entry.label) }))
                    current: root.switchOption
                    onSelected: id => CompositorService.remember("input:kb_options", id)
                }
            }
        }

        SettingGroup {
            title: Tr.t("Typing")
            note: Tr.t("Repeat rate when holding down a key.")

            SettingSlider {
                label: Tr.t("Key repeat rate")
                value: CompositorService.value("input:repeat_rate", 25)
                from: 10
                to: 60
                unit: "/s"
                onMoved: value => CompositorService.remember("input:repeat_rate", Math.round(value))
            }
        }

        SettingGroup {
            title: Tr.t("On-screen keyboard")
            note: Tr.t("Touch keyboard along the bottom edge of the screen.")
            hint: Tr.t("Toggle using its shortcut in Settings › Shortcuts. Uses the first keyboard layout above.")

            SettingRow {
                label: Tr.t("On-screen keyboard")
                reading: SettingsService.osk ? Tr.t("Enabled") : Tr.t("Disabled")

                ToggleSwitch {
                    checked: SettingsService.osk
                    onToggled: checked => SettingsService.set("osk", checked)
                }
            }
        }
    }


    // ── POINTER ─────────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "pointer"
        spacing: root.spacing

        SettingGroup {
            title: Tr.t("Pointer")
            note: Tr.t("0 is native speed; negative slows down, positive speeds up.")

            SettingSlider {
                label: Tr.t("Sensitivity")
                value: CompositorService.value("input:sensitivity", 0)
                from: -1
                to: 1
                stepSize: 0.05
                decimals: 2
                onMoved: value => CompositorService.remember("input:sensitivity", value.toFixed(2))
            }
        }

        SettingGroup {
            title: Tr.t("Cursor")
            note: Tr.t("Vector cursor theme — Palette follows your wallpaper accent color.")
            hint: Tr.t("Color and size update immediately via hyprctl setcursor.")

            // Swatches, wrapping, rather than tiles; the chosen one is ringed.
            SettingTiles {
                label: Tr.t("Cursor color")

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.cursorColors

                        Rectangle {
                            id: colourChip

                            required property var modelData

                            readonly property bool taken:
                                SettingsService.cursorColor === colourChip.modelData.id

                            width: chipRow.implicitWidth + 24
                            height: 30
                            radius: height / 2
                            color: chipMouse.containsMouse
                                ? Theme.islandSurfaceHover : Theme.island
                            border.color: colourChip.taken ? Theme.accent : Theme.islandBorder
                            border.width: 1

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                            Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                            Row {
                                id: chipRow

                                anchors.centerIn: parent
                                spacing: 7

                                // The Palette swatch gets a thicker ring to
                                // mark it as the live accent.
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 14
                                    radius: width / 2
                                    color: colourChip.modelData.swatch
                                    border.color: colourChip.modelData.palette
                                        ? Theme.accentText : Theme.hairline
                                    border.width: colourChip.modelData.palette ? 2 : 1
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: colourChip.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeLabel
                                    color: colourChip.taken ? Theme.accent : Theme.text
                                }
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: SettingsService.set(
                                    "cursorColor", colourChip.modelData.id)
                            }
                        }
                    }
                }
            }

            SettingSlider {
                label: Tr.t("Cursor size")
                value: SettingsService.cursorSize
                from: 16
                to: 48
                unit: " px"
                reading: SettingsService.cursorSize === 24
                    ? Tr.t("24 px — the default")
                    : `${SettingsService.cursorSize} px`
                onMoved: value => SettingsService.set("cursorSize", Math.round(value))
            }
        }
    }
}
