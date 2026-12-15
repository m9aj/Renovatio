// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B O A R D   W I N D O W                                                │
// │   task board in a floating window of its own                             │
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

// The task board as a larger floating window, beside the island's `BoardPanel`.
// Escape backs out of an open task, then closes the window; `windowrules.lua`
// floats, centres and sizes it, matched on the title.
FloatingWindow {
    id: root

    CornerGuard {}

    // Kept in sync with `visible` both ways, so closing the window from the
    // compositor resets it and it can be opened again.
    property bool shown: false

    function toggle(): void { root.shown = !root.shown }

    // Matched by the window rule in `windowrules.lua`.
    title: "Task board"

    implicitWidth: 1200
    implicitHeight: 780

    color: Theme.island
    visible: root.shown

    onVisibleChanged: {
        if (root.visible) {
            board.forceActiveFocus()
        } else if (root.shown) {
            root.shown = false
        }
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (TasksService.opened === "")
                root.shown = false
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.panelPadding + Theme.radiusSmall
            spacing: 16

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Text {
                    text: Tr.t("Task board")
                    font.family: Theme.fontDisplay
                    font.pixelSize: Theme.fontSizeWidget
                    font.weight: Font.DemiBold
                    color: Theme.text
                }

                Item { Layout.fillWidth: true }

                IconButton {
                    icon: "󰅖"
                    iconSize: 13
                    onClicked: root.shown = false
                }
            }

            BoardPanel {
                id: board

                Layout.fillWidth: true
                Layout.fillHeight: true
                canPopOut: false
                roomWidth: width
                roomHeight: height
                onClosed: root.shown = false
            }
        }
    }
}
