// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S C R E E N S A V E R                                                  │
// │   fullscreen overlay · Omarchy-style ASCII art, OLED clock & wallpaper   │
// │                                                                          │
// │   renovatio                                                              │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

import "theme"
import "services"

PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "renovatio-screensaver"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    exclusiveZone: -1
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "#000000"

    property bool armed: false
    property real startX: -1
    property real startY: -1

    readonly property string style: SettingsService.screensaverStyle

    Timer {
        interval: 500
        running: true
        onTriggered: root.armed = true
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function dismiss(): void {
        if (root.armed)
            IdleService.stopScreensaver()
    }

    // Fade in smoothly on mount.
    Item {
        id: stage

        anchors.fill: parent
        focus: true
        opacity: 0

        Component.onCompleted: opacity = 1

        Behavior on opacity {
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }

        Keys.onPressed: event => {
            event.accepted = true
            root.dismiss()
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            cursorShape: Qt.BlankCursor
            onPressed: root.dismiss()
            onPositionChanged: mouse => {
                if (!root.armed)
                    return
                if (root.startX < 0) {
                    root.startX = mouse.x
                    root.startY = mouse.y
                    return
                }
                const dx = mouse.x - root.startX
                const dy = mouse.y - root.startY
                if (dx * dx + dy * dy > 144)
                    root.dismiss()
            }
        }

        // ── STYLE 1: OMARCHY-STYLE ASCII WORDMARK ──────────────────────────
        Item {
            anchors.fill: parent
            visible: root.style === "ascii"

            Rectangle {
                anchors.fill: parent
                color: "#06070a"
            }

            Canvas {
                id: asciiCanvas

                anchors.fill: parent
                visible: root.style === "ascii"

                readonly property var lines: [
                    "██████▄   ██████  ██▄  ██   ▄█████▄   ██   ██   ▄█████▄   ████████  ██   ▄█████▄",
                    "██   ██   ██▄▄▄   ██▀█▄██   ██   ██   ██   ██   ██   ██      ██     ██   ██   ██",
                    "██████▀   ██▀▀▀   ██ ▀███   ██   ██   ▀██▄██▀   ███████      ██     ██   ██   ██",
                    "██  ▀██   ██████  ██  ▀██   ▀█████▀    ▀███▀    ██   ██      ██     ██   ▀█████▀"
                ]

                property real t: 0
                property int effectIdx: 0
                property real effectTime: 0

                Timer {
                    interval: 33
                    running: root.style === "ascii" && root.visible
                    repeat: true
                    onTriggered: {
                        asciiCanvas.t += 0.033
                        asciiCanvas.effectTime += 0.033
                        if (asciiCanvas.effectTime >= 9.0) {
                            asciiCanvas.effectTime = 0
                            asciiCanvas.effectIdx = (asciiCanvas.effectIdx + 1) % 4
                        }
                        asciiCanvas.requestPaint()
                    }
                }

                onPaint: {
                    const ctx = getContext("2d")
                    const w = width
                    const h = height
                    if (w <= 0 || h <= 0)
                        return
                    ctx.clearRect(0, 0, w, h)

                    const rows = asciiCanvas.lines
                    const cols = rows[0].length
                    const cellW = Math.min(18, Math.max(8, (w * 0.78) / cols))
                    const cellH = cellW * 1.95
                    const blockW = cols * cellW
                    const blockH = rows.length * cellH

                    // Gentle burn-in-safe drift
                    const driftX = Math.sin(asciiCanvas.t * 0.19) * Math.min(40, w * 0.03)
                    const driftY = Math.cos(asciiCanvas.t * 0.13) * Math.min(24, h * 0.025)
                    const originX = (w - blockW) * 0.5 + driftX
                    const originY = (h - blockH) * 0.45 + driftY

                    ctx.font = `bold ${Math.round(cellH * 0.92)}px "${Theme.fontMono}", monospace`
                    ctx.textBaseline = "top"

                    const acc = Theme.accent
                    const acR = Math.round(acc.r * 255)
                    const acG = Math.round(acc.g * 255)
                    const acB = Math.round(acc.b * 255)
                    const eff = asciiCanvas.effectIdx
                    const et = asciiCanvas.effectTime

                    for (let r = 0; r < rows.length; r++) {
                        const row = rows[r]
                        for (let c = 0; c < row.length; c++) {
                            const ch = row[c]
                            if (ch === " ")
                                continue

                            const u = c / cols
                            let alpha = 0.92
                            let yOff = 0
                            let mix = u

                            if (eff === 0) {
                                // Beam sweep reveal
                                const front = Math.min(1.3, et * 0.55)
                                const dist = u - front
                                if (dist > 0)
                                    alpha = Math.max(0.08, 1.0 - dist * 5.0)
                                const pulse = Math.exp(-Math.pow((u - ((et * 0.45) % 1.4 - 0.2)) * 10, 2))
                                mix = Math.min(1, u * 0.6 + pulse * 0.6)
                            } else if (eff === 1) {
                                // Column drop-in rain
                                const delay = ((c * 17 + r * 31) % 23) * 0.055
                                const p = Math.max(0, Math.min(1, (et - delay) / 1.1))
                                const ease = 1 - Math.pow(1 - p, 3)
                                yOff = (1 - ease) * -cellH * 3.5
                                alpha = 0.15 + 0.85 * ease
                            } else if (eff === 2) {
                                // Wave shimmer
                                yOff = Math.sin(u * 10.0 - asciiCanvas.t * 3.6 + r * 0.5) * (cellH * 0.14)
                                const wave = 0.5 + 0.5 * Math.sin(u * 8.0 - asciiCanvas.t * 3.0)
                                alpha = 0.68 + 0.32 * wave
                                mix = wave
                            } else {
                                // Breathing accent gradient
                                const breath = 0.5 + 0.5 * Math.sin(asciiCanvas.t * 1.8 - u * 3.5)
                                alpha = 0.65 + 0.35 * breath
                                mix = 0.35 + 0.65 * breath
                            }

                            const cr = Math.round(acR * (1 - mix * 0.35) + 240 * (mix * 0.35))
                            const cg = Math.round(acG * (1 - mix * 0.35) + 185 * (mix * 0.35))
                            const cb = Math.round(acB * (1 - mix * 0.35) + 95 * (mix * 0.35))
                            ctx.fillStyle = `rgba(${cr},${cg},${cb},${alpha.toFixed(3)})`
                            ctx.fillText(ch, originX + c * cellW, originY + r * cellH + yOff)
                        }
                    }

                    // Subtle clock & date below the wordmark
                    const timeStr = Tr.date(clock.date, SettingsService.clockFormat)
                    const dateStr = Tr.date(clock.date, "dddd · d MMMM")
                    ctx.font = `500 ${Math.round(Theme.fontSizeLarge)}px "${Theme.fontFamily}", sans-serif`
                    ctx.fillStyle = "rgba(235, 238, 245, 0.72)"
                    ctx.textAlign = "center"
                    ctx.fillText(`${timeStr}   ·   ${dateStr}`, w * 0.5 + driftX, originY + blockH + 34)
                    ctx.textAlign = "left"
                }
            }
        }

        // ── STYLE 2: DRIFTING OLED CLOCK ───────────────────────────────────
        Item {
            anchors.fill: parent
            visible: root.style === "clock"

            property real phase: 0

            Timer {
                interval: 50
                running: root.style === "clock" && root.visible
                repeat: true
                onTriggered: parent.phase += 0.025
            }

            Column {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: Math.sin(parent.phase * 0.7) * Math.min(90, root.width * 0.07)
                anchors.verticalCenterOffset: Math.cos(parent.phase * 0.5) * Math.min(55, root.height * 0.06)
                spacing: 8

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Tr.date(clock.date, SettingsService.clockFormat)
                    font.family: Theme.fontDisplay
                    font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.13)
                    font.weight: Font.Light
                    color: "#f2f4f8"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Tr.date(clock.date, "dddd · d MMMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    color: Qt.alpha("#f2f4f8", 0.55)
                }
            }
        }

        // ── STYLE 3: AMBIENT WALLPAPER ─────────────────────────────────────
        Item {
            anchors.fill: parent
            visible: root.style === "wallpaper"

            Image {
                id: wpImage

                anchors.fill: parent
                source: WallpaperService.currentWallpaper
                    ? `file://${WallpaperService.currentWallpaper}` : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                scale: 1.04

                SequentialAnimation on scale {
                    running: root.style === "wallpaper" && root.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 1.0; to: 1.08; duration: 24000; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.08; to: 1.0; duration: 24000; easing.type: Easing.InOutSine }
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.35)
            }

            Column {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 48
                anchors.bottomMargin: 44
                spacing: 4

                Text {
                    text: Tr.date(clock.date, SettingsService.clockFormat)
                    font.family: Theme.fontDisplay
                    font.pixelSize: 56
                    font.weight: Font.Light
                    color: "#ffffff"
                }

                Text {
                    text: Tr.date(clock.date, "dddd · d MMMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    color: Qt.alpha("#ffffff", 0.78)
                }
            }
        }
    }
}
