// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D O C K   S E C T I O N                                                │
// │   dock · position, pinned apps and behaviour                             │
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

// Edge, look, behaviour and kept applications. Icon order is changed by
// dragging on the dock itself.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    readonly property var edges: [
        { id: "bottom", label: Tr.t("Bottom") },
        { id: "left", label: Tr.t("Left") },
        { id: "right", label: Tr.t("Right") }
    ]

    readonly property var alignments: [
        { id: "start", label: Tr.t("Start") },
        { id: "center", label: Tr.t("Center") },
        { id: "end", label: Tr.t("End") }
    ]

    // Everything but the main switch is locked while the dock is off.
    readonly property bool off: !SettingsService.dockEnabled

    // The rows about more than one screen are not drawn on a desk with one.
    readonly property int screens: Quickshell.screens.length
    readonly property string offReason: Tr.t("Dock is disabled")

    SettingGroup {
        title: Tr.t("Dock")
        note: Tr.t("Pinned and running applications along a screen edge.")
        hint: Tr.t("The dock hides automatically if empty. Drag icons directly on the dock to reorder them. The top edge is reserved for the bar.")

        SettingRow {
            label: Tr.t("Enable dock")

            ToggleSwitch {
                checked: SettingsService.dockEnabled
                onToggled: checked => SettingsService.set("dockEnabled", checked)
            }
        }

        // Each tile also draws the current alignment.
        SettingTiles {
            label: Tr.t("Edge")
            locked: root.off
            reason: root.offReason

            Repeater {
                model: root.edges

                PreviewTile {
                    id: tile

                    required property var modelData

                    caption: tile.modelData.label
                    selected: SettingsService.dockEdge === tile.modelData.id
                    onPicked: SettingsService.set("dockEdge", tile.modelData.id)

                    // Schematic screen: the bar along the top, the dock on the
                    // offered edge. Not to scale.
                    Rectangle {
                        anchors.centerIn: parent
                        width: 96
                        height: 54
                        radius: Theme.radiusSmall
                        color: Theme.island
                        border.color: Theme.islandBorder
                        border.width: 1

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 4
                            width: 26
                            height: 4
                            radius: Theme.radiusPill
                            color: Theme.islandSurfaceHover
                        }

                        Rectangle {
                            readonly property bool upright: tile.modelData.id !== "bottom"
                            readonly property string alignment: SettingsService.dockAlignment

                            width: upright ? 6 : 40
                            height: upright ? 32 : 6
                            radius: Theme.radiusPill
                            color: Theme.accent

                            x: tile.modelData.id === "left" ? 4
                                : (tile.modelData.id === "right" ? parent.width - width - 4
                                    : (alignment === "start" ? 4
                                        : (alignment === "end" ? parent.width - width - 4
                                            : (parent.width - width) / 2)))

                            y: !upright ? parent.height - height - 4
                                : (alignment === "start" ? 8
                                    : (alignment === "end" ? parent.height - height - 4
                                        : (parent.height - height) / 2))
                        }
                    }
                }
            }
        }

        SettingRow {
            label: Tr.t("Alignment")
            locked: root.off
            reason: root.offReason

            SegmentedControl {
                options: root.alignments
                current: SettingsService.dockAlignment
                onSelected: id => SettingsService.set("dockAlignment", id)
            }
        }

        SettingRow {
            label: Tr.t("Show on all displays")
            reading: SettingsService.dockEverywhere
                ? Tr.t("Displayed on every connected screen")
                : Tr.t("Only on the active display")
            locked: root.off || root.screens < 2
            reason: root.off ? root.offReason : Tr.t("Only one display connected")

            ToggleSwitch {
                checked: SettingsService.dockEverywhere
                onToggled: checked => SettingsService.set("dockEverywhere", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Appearance")
        note: Tr.t("Icon sizing, magnification, and surface material.")
        hint: Tr.t("Classic is solid dark, Glass is tinted frosted blur, and Liquid is a clear frosted pane. Background opacity controls transparency over the wallpaper.")

        SettingSlider {
            label: Tr.t("Icon size")
            value: SettingsService.dockIconSize
            from: 28
            to: 72
            stepSize: 2
            unit: " px"
            locked: root.off
            reason: root.offReason
            onMoved: value => SettingsService.set("dockIconSize", Math.round(value))
        }

        SettingSlider {
            label: Tr.t("Padding")
            value: SettingsService.dockPadding
            from: 2
            to: 18
            stepSize: 1
            unit: " px"
            locked: root.off
            reason: root.offReason
            onMoved: value => SettingsService.set("dockPadding", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Magnify on hover")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockMagnify
                onToggled: checked => SettingsService.set("dockMagnify", checked)
            }
        }

        GroundRow {
            key: "dockGround"
            locked: root.off
            reason: root.offReason
        }

        SettingSlider {
            label: Tr.t("Background opacity")
            value: SettingsService.dockOpacity
            from: 20
            to: 100
            stepSize: 5
            unit: "%"
            locked: root.off
            reason: root.offReason
            onMoved: value => SettingsService.set("dockOpacity", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Drop shadow")
            reading: SettingsService.dockShadow
                ? Tr.t("Elevated above the wallpaper") : Tr.t("Flat")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockShadow
                onToggled: checked => SettingsService.set("dockShadow", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Behavior")
        note: Tr.t("Dock items and auto-hide behavior.")
        hint: Tr.t("Running apps appear after a divider. 'Only over windows' keeps the dock visible on empty workspaces and hides it when a window opens.")

        SettingRow {
            label: Tr.t("Launcher button")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockLauncher
                onToggled: checked => SettingsService.set("dockLauncher", checked)
            }
        }

        SettingRow {
            label: Tr.t("Show running apps")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockRunning
                onToggled: checked => SettingsService.set("dockRunning", checked)
            }
        }

        SettingRow {
            label: Tr.t("Auto-hide")
            locked: root.off
            reason: root.offReason

            ToggleSwitch {
                checked: SettingsService.dockAutohide
                onToggled: checked => SettingsService.set("dockAutohide", checked)
            }
        }

        SettingRow {
            label: Tr.t("Only over windows")
            reading: SettingsService.dockAutohideWindows
                ? Tr.t("Visible on empty workspaces, hides when windows open") : Tr.t("Always auto-hide")
            locked: root.off || !SettingsService.dockAutohide
            reason: root.off ? root.offReason : Tr.t("Auto-hide is disabled")

            ToggleSwitch {
                checked: SettingsService.dockAutohideWindows
                onToggled: checked => SettingsService.set("dockAutohideWindows", checked)
            }
        }
    }

    // Not locked while the dock is off: the launcher uses this list too.
    SettingGroup {
        title: Tr.t("Pinned apps")
        note: Tr.t("Always shown on the dock and prioritized in the launcher.")
        hint: Tr.t("Drag icons on the dock to reorder them, or right-click an app icon to pin or unpin it.")

        KeptApplications {}
    }
}
