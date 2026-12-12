// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D A Y   N I G H T   S E R V I C E                                      │
// │   day/night switcher · scheduled & manual theme + wallpaper + GTK sync   │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell

import "../theme"

// Switches between configured Day and Night theme + wallpaper presets either
// manually (from Control Center / Settings) or on a configurable schedule, and
// syncs GTK's `color-scheme` preference.
QtObject {
    id: root

    readonly property bool isDay: SettingsService.dayNightMode === "day"
    property string lastScheduledPeriod: ""

    readonly property SystemClock clock: SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: root.checkSchedule(false)
    }

    readonly property Connections settingsWatch: Connections {
        target: SettingsService
        function onArrivedChanged(): void {
            if (SettingsService.arrived)
                root.checkSchedule(true)
        }
        function onDayNightEnabledChanged(): void {
            if (SettingsService.dayNightEnabled)
                root.checkSchedule(true)
            else
                root.lastScheduledPeriod = ""
        }
        function onDayStartChanged(): void {
            root.checkSchedule(true)
        }
        function onNightStartChanged(): void {
            root.checkSchedule(true)
        }
    }

    function parseMinutes(hhmm: string): int {
        const match = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec((hhmm ?? "").trim())
        if (!match)
            return -1
        return Number(match[1]) * 60 + Number(match[2])
    }

    function scheduledPeriodFor(date: var): string {
        const dayMin = root.parseMinutes(SettingsService.dayStart)
        const nightMin = root.parseMinutes(SettingsService.nightStart)
        const startDay = dayMin >= 0 ? dayMin : 7 * 60
        const startNight = nightMin >= 0 ? nightMin : 19 * 60
        const nowMin = date.getHours() * 60 + date.getMinutes()

        if (startDay < startNight)
            return (nowMin >= startDay && nowMin < startNight) ? "day" : "night"
        if (startDay > startNight)
            return (nowMin >= startNight && nowMin < startDay) ? "night" : "day"
        return "day"
    }

    function applyMode(mode: string): void {
        const target = mode === "day" ? "day" : "night"
        SettingsService.set("dayNightMode", target)

        const themeId = target === "day"
            ? (SettingsService.dayTheme || "catppuccin_latte")
            : (SettingsService.nightTheme || "catppuccin_mocha")
        const wall = target === "day"
            ? (SettingsService.dayWallpaper ?? "")
            : (SettingsService.nightWallpaper ?? "")

        if (wall !== "" && wall !== WallpaperService.currentWallpaper)
            WallpaperService.apply(wall)

        ThemeService.setTheme(themeId, true)

        Quickshell.execDetached([
            "gsettings", "set", "org.gnome.desktop.interface",
            "color-scheme", target === "day" ? "prefer-light" : "prefer-dark"
        ])
    }

    function toggle(): void {
        root.applyMode(root.isDay ? "night" : "day")
    }

    function captureCurrentAs(mode: string): void {
        const target = mode === "day" ? "day" : "night"
        SettingsService.set(target === "day" ? "dayTheme" : "nightTheme", ThemeService.activeId)
        SettingsService.set(
            target === "day" ? "dayWallpaper" : "nightWallpaper",
            WallpaperService.currentWallpaper ?? ""
        )
    }

    function themeLabel(themeId: string): string {
        if (!themeId || themeId === "adaptive")
            return Tr.t("Adaptive (Wallpaper)")
        return Palettes.byId(themeId)?.name ?? themeId
    }

    function checkSchedule(initial: bool): void {
        if (!SettingsService.arrived || !SettingsService.dayNightEnabled)
            return
        const period = root.scheduledPeriodFor(clock.date)
        if (initial) {
            root.lastScheduledPeriod = period
            if (period !== SettingsService.dayNightMode)
                root.applyMode(period)
        } else if (period !== root.lastScheduledPeriod) {
            root.lastScheduledPeriod = period
            root.applyMode(period)
        }
    }
}
