// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   I D L E   S E R V I C E                                                │
// │   idle actions · lock, screen off and suspend timeouts                   │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Idle lock, screen off and suspend, in place of hypridle.
//
// Quickshell's `IdleMonitor` speaks `ext-idle-notify` directly, so timeouts
// follow the settings live with no daemon to restart. A timeout of zero means
// never. `respectInhibitors` lets video players hold all three off.
Singleton {
    id: root

    // Minutes; `IdleMonitor` takes seconds.
    readonly property int screensaverAfter: SettingsService.screensaverTimeout
    readonly property int lockAfter: SettingsService.idleLock
    readonly property int screenAfter: SettingsService.idleScreen
    readonly property int suspendAfter: SettingsService.idleSuspend

    property bool screensaverActive: false

    function startScreensaver(): void {
        if (!LockService.locked)
            root.screensaverActive = true
    }

    function stopScreensaver(): void {
        root.screensaverActive = false
    }

    function toggleScreensaver(): void {
        if (root.screensaverActive)
            root.stopScreensaver()
        else
            root.startScreensaver()
    }

    // Keeps the screen on: while set, none of the three acts. Not stored, so
    // a new session starts as the settings say.
    property bool keepAwake: false
    readonly property bool caffeine: root.keepAwake

    function toggleCaffeine(): void {
        root.keepAwake = !root.keepAwake
        OsdService.requested(root.keepAwake ? "󰅶" : "󰾪",
                             root.keepAwake ? "Caffeine Active" : "Caffeine Inactive",
                             -1)
    }

    // A screen already turned off by idle comes back on when keeping awake
    // starts: nothing but this and SUPER + SHIFT + D wakes it.
    onKeepAwakeChanged: {
        if (root.keepAwake)
            root.screen(true)
    }

    // Instantiate each IdleMonitor inside a Loader only once its timeout > 0
    // (after SettingsService loads settings.json) and recreate it if the timeout
    // changes. This avoids the Quickshell bug where mutating `IdleMonitor.timeout`
    // from 0 -> N after construction disconnects `onIsIdleChanged`.
    Component {
        id: screensaverComp
        IdleMonitor {
            timeout: root.screensaverAfter * 60
            respectInhibitors: true

            onIsIdleChanged: {
                if (isIdle)
                    root.startScreensaver()
                else
                    root.stopScreensaver()
            }
        }
    }

    Component {
        id: lockComp
        IdleMonitor {
            timeout: root.lockAfter * 60
            respectInhibitors: true

            // `lock()` is a no-op when already locked.
            onIsIdleChanged: {
                if (isIdle)
                    LockService.lock()
            }
        }
    }

    Component {
        id: screenComp
        IdleMonitor {
            timeout: root.screenAfter * 60
            respectInhibitors: true
            onIsIdleChanged: root.screen(!isIdle)
        }
    }

    Component {
        id: sleepComp
        IdleMonitor {
            timeout: root.suspendAfter * 60
            respectInhibitors: true

            // The session action locks and waits for the compositor to confirm
            // before suspending.
            onIsIdleChanged: {
                if (isIdle)
                    SessionService.run("suspend")
            }
        }
    }

    readonly property Loader screensaverLoader: Loader {
        active: !root.keepAwake && root.screensaverAfter > 0
        sourceComponent: screensaverComp
    }

    readonly property Loader lockLoader: Loader {
        active: !root.keepAwake && root.lockAfter > 0
        sourceComponent: lockComp
    }

    readonly property Loader screenLoader: Loader {
        active: !root.keepAwake && root.screenAfter > 0
        sourceComponent: screenComp
    }

    readonly property Loader sleepLoader: Loader {
        active: !root.keepAwake && root.suspendAfter > 0
        sourceComponent: sleepComp
    }

    readonly property var screenWatch: screenLoader.item ?? ({ enabled: false, isIdle: false })

    onScreensaverAfterChanged: {
        if (screensaverLoader.active) {
            screensaverLoader.active = false
            screensaverLoader.active = Qt.binding(() => !root.keepAwake && root.screensaverAfter > 0)
        }
    }

    readonly property Connections lockWatch: Connections {
        target: LockService
        function onLockedChanged(): void {
            if (LockService.locked)
                root.stopScreensaver()
        }
    }

    onLockAfterChanged: {
        if (lockLoader.active) {
            lockLoader.active = false
            lockLoader.active = Qt.binding(() => !root.keepAwake && root.lockAfter > 0)
        }
    }

    onScreenAfterChanged: {
        if (screenLoader.active) {
            screenLoader.active = false
            screenLoader.active = Qt.binding(() => !root.keepAwake && root.screenAfter > 0)
        }
    }

    onSuspendAfterChanged: {
        if (sleepLoader.active) {
            sleepLoader.active = false
            sleepLoader.active = Qt.binding(() => !root.keepAwake && root.suspendAfter > 0)
        }
    }

    // The dpms dispatcher toggles and ignores the state it is given, so this
    // sends a Lua chunk that reads the monitor and toggles only on mismatch,
    // making both directions idempotent.
    //
    // Waking matters: `key_press_enables_dpms` and `mouse_move_enables_dpms`
    // are off, so only this and `SUPER + SHIFT + D` turn the panel back on.
    // Only the first monitor is handled.
    function screen(on: bool): void {
        const disagrees = on ? "not m.dpms_status" : "m.dpms_status"
        Hyprland.dispatch(`function() local m = hl.get_monitors()[1]`
            + ` if m and ${disagrees} then hl.dispatch(hl.dsp.dpms()) end end`)
    }
}
