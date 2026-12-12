// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G E M I N I   F A C E                                                  │
// │   Desktop widget · Gemini Models 5h and weekly quota remaining           │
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

    property string family: "4x2"
    property var ink: DesktopService.inkFor(null)

    Component.onCompleted: GeminiUsageService.subscribe()
    Component.onDestruction: GeminiUsageService.release()

    // 2x2 square layout: stacked bars
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8
        visible: root.family === "2x2"

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: "✦"
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Theme.fontSizeBody * 1.35)
                color: root.ink.text
            }

            Text {
                text: Tr.t("Gemini")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                color: root.ink.text
                Layout.fillWidth: true
            }
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "5h"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.ink.muted
                    Layout.fillWidth: true
                }
                Text {
                    text: GeminiUsageService.ok ? `${GeminiUsageService.fiveHourPercent}%` : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 5
                radius: 3
                color: root.ink.dim

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, GeminiUsageService.fiveHourFraction))
                    height: parent.height
                    radius: 3
                    color: GeminiUsageService.fiveHourPercent <= 15 ? Theme.indicatorBad
                        : GeminiUsageService.fiveHourPercent <= 35 ? Theme.indicatorWarn
                        : root.ink.text
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: Tr.t("Weekly")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    color: root.ink.muted
                    Layout.fillWidth: true
                }
                Text {
                    text: GeminiUsageService.ok ? `${GeminiUsageService.weeklyPercent}%` : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLabel
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 5
                radius: 3
                color: root.ink.dim

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, GeminiUsageService.weeklyFraction))
                    height: parent.height
                    radius: 3
                    color: GeminiUsageService.weeklyPercent <= 15 ? Theme.indicatorBad
                        : GeminiUsageService.weeklyPercent <= 35 ? Theme.indicatorWarn
                        : root.ink.text
                }
            }
        }
    }

    // 4x2 wide layout: two RingIndicator gauges side by side
    Row {
        anchors.centerIn: parent
        spacing: 28
        visible: root.family !== "2x2"

        Column {
            spacing: 6

            RingIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 64
                height: 64
                thickness: 5
                progress: GeminiUsageService.fiveHourFraction
                trackColor: root.ink.dim
                fillColor: GeminiUsageService.fiveHourPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.fiveHourPercent <= 35 ? Theme.indicatorWarn
                    : root.ink.text

                Text {
                    anchors.centerIn: parent
                    text: GeminiUsageService.ok ? `${GeminiUsageService.fiveHourPercent}%` : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: GeminiUsageService.fiveHourReset !== ""
                    ? `✦ 5h · ${GeminiUsageService.fiveHourReset}`
                    : "✦ 5-hour"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: root.ink.muted
            }
        }

        Column {
            spacing: 6

            RingIndicator {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 64
                height: 64
                thickness: 5
                progress: GeminiUsageService.weeklyFraction
                trackColor: root.ink.dim
                fillColor: GeminiUsageService.weeklyPercent <= 15 ? Theme.indicatorBad
                    : GeminiUsageService.weeklyPercent <= 35 ? Theme.indicatorWarn
                    : root.ink.text

                Text {
                    anchors.centerIn: parent
                    text: GeminiUsageService.ok ? `${GeminiUsageService.weeklyPercent}%` : "—"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: root.ink.text
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 96
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: GeminiUsageService.weeklyReset !== ""
                    ? `${Tr.t("Weekly")} · ${GeminiUsageService.weeklyReset}`
                    : Tr.t("Weekly")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLabel
                color: root.ink.muted
            }
        }
    }
}
