// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R A T C H P A D S   S E C T I O N                                  │
// │   scratchpads · a special workspace, its key, icon and command           │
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

// A scratchpad is a special workspace with a name: its key shows or hides it,
// and starts its command on it first when it holds no window. They are stored
// in `overviewScratchpads`; `ShortcutService` writes them for Hyprland, and
// the overview shows each as a tile.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    readonly property var pads: Array.from(SettingsService.overviewScratchpads ?? [])

    function edit(index: int, field: string, value: string): void {
        const next = root.pads.map(pad => Object.assign({}, pad))
        next[index][field] = value
        SettingsService.set("overviewScratchpads", next)
    }

    function remove(index: int): void {
        SettingsService.set("overviewScratchpads", root.pads.filter((pad, at) => at !== index))
    }

    function add(): void {
        let number = root.pads.length + 1
        while (root.pads.some(pad => pad.name === `pad${number}`))
            number++
        const next = root.pads.map(pad => Object.assign({}, pad))
        next.push({ name: `pad${number}`, label: `Scratchpad ${number}`, glyph: "󰐕",
                    keys: "", command: "" })
        SettingsService.set("overviewScratchpads", next)
    }

    // The name is what Hyprland calls the workspace (`special:NAME`), so only
    // letters, digits, - and _ are kept, and no two share one.
    function clean(text: string): string {
        return text.replace(/[^A-Za-z0-9_-]/g, "")
    }

    SettingGroup {
        title: Tr.t("Scratchpads")
        note: Tr.t("Special workspaces toggled with a shortcut. Super+Z is the built-in plain scratchpad.")
        hint: Tr.t("Pressing a scratchpad's shortcut toggles it on top of your current workspace. If a command is set and the scratchpad is empty, it launches automatically. Leave Command blank for a general-purpose scratchpad.")
    }

    Repeater {
        model: ScriptModel {
            values: root.pads
        }

        SettingGroup {
            id: card

            required property var modelData
            required property int index

            title: card.modelData.label || card.modelData.name
            note: `special:${card.modelData.name}`

            SettingField {
                label: Tr.t("Icon")
                reading: Tr.t("App icon name (e.g. firefox), image path, or Nerd Font glyph")
                value: card.modelData.glyph ?? ""
                onEdited: value => root.edit(card.index, "glyph", value)

                PadIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 330
                    anchors.verticalCenter: parent.verticalCenter
                    value: card.modelData.glyph ?? ""
                    size: 22
                    color: Theme.text
                }
            }

            SettingField {
                label: Tr.t("Label")
                reading: Tr.t("Shown in the workspace overview and shortcuts list")
                value: card.modelData.label ?? ""
                onEdited: value => root.edit(card.index, "label", value)
            }

            SettingField {
                label: Tr.t("Workspace name")
                reading: Tr.t("Letters, digits, - and _; maps to special:name")
                alarm: root.pads.some((pad, at) => at !== card.index && pad.name === card.modelData.name)
                value: card.modelData.name ?? ""
                onEdited: value => {
                    const cleaned = root.clean(value)
                    if (cleaned !== "")
                        root.edit(card.index, "name", cleaned)
                }
            }

            SettingField {
                id: keysField

                readonly property string clashWith: ShortcutService.spell(card.modelData.keys) === ""
                    ? "" : ShortcutService.clash(ShortcutService.spell(card.modelData.keys),
                                                  `Workspaces · Scratchpad ${card.modelData.label || card.modelData.name}`)

                label: Tr.t("Shortcut")
                reading: keysField.clashWith !== ""
                    ? Tr.t("Replaces %1").arg(keysField.clashWith)
                    : Tr.t("e.g. Super+Ctrl+M (leave blank for none)")
                alarm: false
                value: card.modelData.keys ?? ""
                onEdited: value => root.edit(card.index, "keys", value)
            }

            SettingField {
                label: Tr.t("Command")
                reading: Tr.t("App or script command to launch (leave blank for none)")
                value: card.modelData.command ?? ""
                onEdited: value => root.edit(card.index, "command", value)
            }

            SettingRow {
                label: Tr.t("Test scratchpad")

                PillButton {
                    text: Tr.t("Toggle")
                    icon: "󰖲"
                    implicitWidth: 100
                    implicitHeight: 30
                    onClicked: HyprlandService.toggleScratchpad(card.modelData.name,
                                                                card.modelData.command ?? "")
                }
            }

            SettingRow {
                label: Tr.t("Remove")

                PillButton {
                    text: Tr.t("Remove")
                    icon: "󰆴"
                    implicitWidth: 100
                    implicitHeight: 30
                    onClicked: root.remove(card.index)
                }
            }
        }
    }

    SettingGroup {
        title: Tr.t("Add scratchpad")

        SettingRow {
            label: Tr.t("Create a new scratchpad")
            reading: Tr.t("Configure its name, shortcut, and command")

            PillButton {
                text: Tr.t("Add")
                icon: "󰐕"
                implicitWidth: 100
                implicitHeight: 30
                onClicked: root.add()
            }
        }
    }
}
