// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T R                                                                    │
// │   singleton · English-only string & date helpers                         │
// │                                                                          │
// │   renovatio                                                              │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick

QtObject {
    id: root

    readonly property string language: "en"

    function t(text: string): string {
        return text
    }

    function tIn(room: string, text: string): string {
        return text
    }

    function date(when: var, format: string): string {
        return Qt.formatDateTime(when, format)
    }

    function initial(when: var): string {
        return "M T W T F S S".split(" ")[(when.getDay() + 6) % 7]
    }
}
