// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   L A U N C H E R   S E C T I O N                                        │
// │   launcher · results, prefixes and clipboard                             │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// Launcher modes are chosen by the first character typed; the sigils are
// listed and changed here.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    // Letters, digits and spaces start an application search, so none of them
    // can be a sigil, and neither can one another mode already uses.
    function accepts(mode: string, sigil: string): bool {
        if (sigil.length !== 1 || /[A-Za-z0-9 ]/.test(sigil))
            return false
        return !LauncherService.modes.some(other =>
            other.id !== mode && other.prefix === sigil)
    }

    // ── RESULTS ─────────────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "results"
        title: Tr.t("Results")
        note: Tr.t("App sorting, list length, and Super key behavior.")
        hint: Tr.t("Most used ranks apps by launch frequency with recency decay; dock-pinned apps appear first until other apps surpass them. Fit height to results resizes the launcher dynamically up to the maximum rows.")

        SettingRow {
            label: Tr.t("Sort order")

            SegmentedControl {
                options: [
                    { id: "recent", label: Tr.t("Most used") },
                    { id: "alphabetical", label: Tr.t("Alphabetical") }
                ]
                current: SettingsService.launcherOrder
                onSelected: id => SettingsService.set("launcherOrder", id)
            }
        }

        SettingRow {
            label: Tr.t("Tap Super to open")
            reading: SettingsService.superTapLauncher
                ? Tr.t("Press and release Super alone to open the launcher")
                : Tr.t("Super tap does nothing")

            ToggleSwitch {
                checked: SettingsService.superTapLauncher
                onToggled: checked => SettingsService.set("superTapLauncher", checked)
            }
        }

        SettingSlider {
            label: Tr.t("Maximum results")
            value: SettingsService.launcherResults
            from: 4
            to: 14
            reading: `${SettingsService.launcherResults} ${Tr.t("rows")}`
            onMoved: value => SettingsService.set("launcherResults", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Fit height to results")
            reading: SettingsService.launcherFits
                ? Tr.t("Resize dynamically to match results") : Tr.t("Fixed height with scrolling")

            ToggleSwitch {
                checked: SettingsService.launcherFits
                onToggled: checked => SettingsService.set("launcherFits", checked)
            }
        }

        // Skeleton preview of the list at the chosen length.
        SettingBlock {
            Behavior on implicitHeight {
                NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 250
                implicitHeight: rows.implicitHeight + 20
                radius: Theme.radiusMedium
                color: Theme.island
                border.color: Theme.islandBorder
                border.width: 1

                ColumnLayout {
                    id: rows

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 3
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.textMuted
                        }

                        Rectangle {
                            Layout.preferredWidth: 52
                            Layout.preferredHeight: 4
                            radius: 2
                            color: Theme.textMuted
                            opacity: 0.5
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Theme.hairline
                    }

                    Repeater {
                        model: SettingsService.launcherResults

                        Rectangle {
                            required property int index

                            Layout.fillWidth: true
                            implicitHeight: 18
                            radius: Theme.radiusSmall - 2
                            color: index === 0 ? Theme.islandSurfaceHover : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                spacing: 8

                                Rectangle {
                                    Layout.preferredWidth: 9
                                    Layout.preferredHeight: 9
                                    radius: 3
                                    color: Theme.islandSurfaceHover
                                    border.color: Theme.islandBorder
                                    border.width: 1
                                }

                                // Varied widths, so the skeleton reads as
                                // names rather than stripes.
                                Rectangle {
                                    Layout.preferredWidth: 48 + (index * 37) % 76
                                    Layout.preferredHeight: 4
                                    radius: 2
                                    color: Theme.textMuted
                                    opacity: index === 0 ? 0.8 : 0.4
                                }

                                Item { Layout.fillWidth: true }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── FALLBACKS ───────────────────────────────────────────────────────────

    SettingGroup {
        visible: root.tab === "results"
        title: Tr.t("Fallback actions")
        note: Tr.t("Actions shown below app results for your search query.")
        hint: Tr.t("Open a URL, search the web, or run the query as a shell command or in a terminal. Available in plain search mode.")

        SettingRow {
            label: Tr.t("Search engine")

            SegmentedControl {
                options: [
                    { id: "google", label: "Google" },
                    { id: "ddg",    label: "DuckDuckGo" },
                    { id: "custom", label: Tr.t("Custom") }
                ]
                current: {
                    const url = SettingsService.launcherSearchUrl
                    if (url === "" || url === "https://www.google.com/search?q=")
                        return "google"
                    if (url === "https://duckduckgo.com/?q=")
                        return "ddg"
                    return "custom"
                }
                onSelected: id => {
                    if (id === "google")
                        SettingsService.set("launcherSearchUrl", "https://www.google.com/search?q=")
                    else if (id === "ddg")
                        SettingsService.set("launcherSearchUrl", "https://duckduckgo.com/?q=")
                }
            }
        }

        SettingField {
            label: Tr.t("Web search URL")
            reading: Tr.t("URL-encoded query is appended to the end")
            placeholder: LauncherService.defaultSearchUrl
            value: SettingsService.launcherSearchUrl
            onEdited: value => SettingsService.set("launcherSearchUrl", value.trim())
        }
    }

    // ── SIGILS ──────────────────────────────────────────────────────────────
    //
    // Each sigil is edited in place, at the end of its mode's row.

    SettingGroup {
        visible: root.tab === "sigils"
        title: Tr.t("Prefixes")
        note: Tr.t("Type a prefix character to switch launcher modes. Click any prefix to customize it.")

        Repeater {
            model: LauncherService.modes

            SettingRow {
                id: mode

                required property var modelData
                readonly property bool fixed: mode.modelData.id === "apps"

                label: Tr.t(mode.modelData.label)
                reading: Tr.t(mode.modelData.hint)

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 28
                    radius: Theme.radiusSmall
                    color: Theme.island
                    border.color: sigil.activeFocus ? Theme.accent : Theme.islandBorder
                    border.width: 1

                    Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                    Text {
                        anchors.centerIn: parent
                        visible: mode.fixed
                        text: "abc"
                        font.family: Theme.fontMono
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                        color: Theme.accent
                    }

                    TextInput {
                        id: sigil

                        anchors.fill: parent
                        visible: !mode.fixed
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        maximumLength: 1
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.accent
                        selectByMouse: true

                        text: mode.modelData.prefix
                        onTextEdited: {
                            if (root.accepts(mode.modelData.id, sigil.text))
                                SettingsService.setLauncherPrefix(
                                    mode.modelData.id, sigil.text)
                        }
                        // Revert to the stored value, so a rejected
                        // character does not look accepted.
                        onEditingFinished:
                            sigil.text = Qt.binding(() => mode.modelData.prefix)
                    }
                }
            }
        }
    }

    // ── CLIPBOARD ───────────────────────────────────────────────────────────
    //
    // The clipboard history is a launcher mode, so its settings live here.

    SettingGroup {
        visible: root.tab === "clipboard"
        title: Tr.t("Clipboard history")
        note: Tr.t("Recently copied items, searchable from the launcher.")
        hint: Tr.t("Entries from password managers are ignored. Disabling clipboard history stops the background watcher. Clearing on lock is off by default since the lock screen already protects your session.")

        SettingRow {
            label: Tr.t("Save clipboard history")
            reading: SettingsService.clipboardHistory
                ? Tr.t("Enabled") : Tr.t("Disabled")

            ToggleSwitch {
                checked: SettingsService.clipboardHistory
                onToggled: checked => SettingsService.set("clipboardHistory", checked)
            }
        }

        // Locked rather than hidden while the history is off.
        SettingSlider {
            label: Tr.t("History limit")
            value: SettingsService.clipboardKeep
            from: 20
            to: 500
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("Clipboard history is disabled")
            onMoved: value => SettingsService.set("clipboardKeep", Math.round(value))
        }

        SettingRow {
            label: Tr.t("Save images")
            reading: SettingsService.clipboardImages
                ? Tr.t("Text and images") : Tr.t("Text only")
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("Clipboard history is disabled")

            ToggleSwitch {
                checked: SettingsService.clipboardImages
                onToggled: checked => SettingsService.set("clipboardImages", checked)
            }
        }

        SettingRow {
            label: Tr.t("Clear on lock")
            reading: SettingsService.clipboardWipeOnLock
                ? Tr.t("Wipe clipboard history when locking") : Tr.t("Keep across lock sessions")
            locked: !SettingsService.clipboardHistory
            reason: Tr.t("Clipboard history is disabled")

            ToggleSwitch {
                checked: SettingsService.clipboardWipeOnLock
                onToggled: checked => SettingsService.set("clipboardWipeOnLock", checked)
            }
        }
    }
}
