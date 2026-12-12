// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G E M I N I   B L O C K                                                │
// │   Control Center block · Gemini Models 5h & weekly quota remaining       │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../../theme"
import "../../../services"
import "../../../components"

Card {
    id: root

    property int cols: 2
    property int rows: 2

    readonly property bool compactRow: root.rows <= 1

    Component.onCompleted: GeminiUsageService.subscribe()
    Component.onDestruction: GeminiUsageService.release()

    // Compact 2x1 / 3x1 / 4x1 bar
    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.blockPadding
        spacing: 10
        visible: root.compactRow

        Text {
            text: "✦"
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(Theme.fontSizeBody * 1.35)
            color: GeminiUsageService.tint
        }

        Text {
            text: Tr.t("Gemini")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            color: Theme.text
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            text: GeminiUsageService.ok
                ? `5h ${GeminiUsageService.fiveHourPercent}%`
                : "5h —"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.text
        }

        Text {
            text: GeminiUsageService.ok
                ? `Wk ${GeminiUsageService.weeklyPercent}%`
                : "Wk —"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: Theme.textMuted
        }
    }

    // Standard 2x2+ card
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.blockPadding
        spacing: 10
        visible: !root.compactRow

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "✦"
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Theme.fontSizeBody * 1.35)
                color: GeminiUsageService.tint
            }

            Text {
                text: Tr.t("Gemini")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: Theme.text
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            IconButton {
                icon: "󰑓"
                iconSize: 13
                implicitWidth: 24
                implicitHeight: 24
                enabled: !GeminiUsageService.loading
                onClicked: GeminiUsageService.refresh()
            }
        }

        Item { Layout.fillHeight: true }

        // 5-hour limit
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: Tr.t("5-hour")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.textMuted
                    Layout.fillWidth: true
                }

                Text {
                    text: GeminiUsageService.ok
                        ? (GeminiUsageService.fiveHourReset !== ""
                            ? `${GeminiUsageService.fiveHourPercent}% · ${GeminiUsageService.fiveHourReset}`
                            : `${GeminiUsageService.fiveHourPercent}%`)
                        : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.weight: Font.Medium
                    color: Theme.text
                }
            }

            UsageBar {
                Layout.fillWidth: true
                progress: GeminiUsageService.fiveHourFraction
                fillColor: GeminiUsageService.fiveHourPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.fiveHourPercent <= 35 ? Theme.indicatorWarn
                    : Theme.accent
            }
        }

        // Weekly limit
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: Tr.t("Weekly")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: Theme.textMuted
                    Layout.fillWidth: true
                }

                Text {
                    text: GeminiUsageService.ok
                        ? (GeminiUsageService.weeklyReset !== ""
                            ? `${GeminiUsageService.weeklyPercent}% · ${GeminiUsageService.weeklyReset}`
                            : `${GeminiUsageService.weeklyPercent}%`)
                        : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.weight: Font.Medium
                    color: Theme.text
                }
            }

            UsageBar {
                Layout.fillWidth: true
                progress: GeminiUsageService.weeklyFraction
                fillColor: GeminiUsageService.weeklyPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.weeklyPercent <= 35 ? Theme.indicatorWarn
                    : Theme.accent
            }
        }
    }
}
