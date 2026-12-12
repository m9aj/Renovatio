// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G E M I N I   M O D U L E                                              │
// │   Gemini Models quota · ring chip on bar, 5h & weekly card on hover      │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"
import "../../services"
import "../../components"

Item {
    id: root

    property bool compact: false

    implicitWidth: holder.implicitWidth
    implicitHeight: holder.implicitHeight

    Loader {
        id: holder
        anchors.fill: parent
        sourceComponent: root.compact ? chip : detail
    }

    Component {
        id: chip

        RingIndicator {
            width: Theme.capsuleHeight
            height: Theme.capsuleHeight
            thickness: 3
            progress: GeminiUsageService.fiveHourFraction
            trackColor: Theme.borderIn(QsWindow.window)
            fillColor: GeminiUsageService.tint

            Text {
                anchors.centerIn: parent
                text: "✦"
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Theme.capsuleHeight * 0.72)
                color: Theme.text
            }
        }
    }

    Component {
        id: detail

        ModuleCard {
            title: Tr.t("Gemini")
            subtitle: GeminiUsageService.loading ? Tr.t("Refreshing…")
                : GeminiUsageService.error !== "" ? GeminiUsageService.error
                : GeminiUsageService.fiveHourReset !== ""
                    ? Tr.t("5h resets in %1").arg(GeminiUsageService.fiveHourReset)
                : Tr.t("Gemini Models quota")
            figure: GeminiUsageService.ok ? `${GeminiUsageService.fiveHourPercent}%` : "—"
            figureColor: GeminiUsageService.tint

            mark: RingIndicator {
                anchors.fill: parent
                thickness: 4
                progress: GeminiUsageService.fiveHourFraction
                trackColor: Theme.borderIn(QsWindow.window)
                fillColor: GeminiUsageService.tint

                Text {
                    anchors.centerIn: parent
                    text: "✦"
                    font.family: Theme.fontFamily
                    font.pixelSize: 26
                    color: Theme.text
                }
            }

            CardLimit {
                name: Tr.t("5-hour")
                known: GeminiUsageService.ok
                fraction: GeminiUsageService.fiveHourFraction
                tint: GeminiUsageService.fiveHourPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.fiveHourPercent <= 35 ? Theme.indicatorWarn
                    : Theme.accent
                note: GeminiUsageService.fiveHourReset
            }

            CardLimit {
                name: Tr.t("Weekly")
                known: GeminiUsageService.ok
                fraction: GeminiUsageService.weeklyFraction
                tint: GeminiUsageService.weeklyPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.weeklyPercent <= 35 ? Theme.indicatorWarn
                    : Theme.accent
                note: GeminiUsageService.weeklyReset
            }

            PillButton {
                Layout.fillWidth: true
                text: GeminiUsageService.loading ? Tr.t("Refreshing…") : Tr.t("Refresh")
                icon: "󰑓"
                enabled: !GeminiUsageService.loading
                onClicked: GeminiUsageService.refresh()
            }
        }
    }
}
