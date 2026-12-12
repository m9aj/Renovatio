// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E S S I O N   S E C T I O N                                          │
// │   session · account, lock screen and idle                                │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

import "../theme"
import "../services"
import "../components"
import "../lock"

// The lock screen and the idle policy, a part each. The shell locks through
// ext-session-lock and shows the blurred desktop behind the lock. The blur
// slider previews over the wallpaper, since the lock's own capture of the
// screen only exists once locked.
SettingsSection {
    id: root

    // The visible part; set by `SettingsPanel`.
    property string tab: ""

    FileDialog {
        id: picker

        title: Tr.t("Choose a picture")
        nameFilters: [`${Tr.t("Images")} (*.png *.jpg *.jpeg *.webp *.bmp)`]
        onAccepted: {
            const url = String(picker.selectedFile)
            AccountService.setPicture(url.startsWith("file://") ? url.slice(7) : url)
        }
    }


    // ── LOCK SCREEN ─────────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "lock"
        spacing: root.spacing

        SettingGroup {
            title: Tr.t("Profile")
            note: Tr.t("Your display name and avatar on the lock and login screens.")
            hint: Tr.t("Uses your account's full name and square avatar. Click the avatar or drop an image onto this card to change it.")

            // Click the picture to choose a file, or drop an image on the row.
            Item {
                Layout.fillWidth: true
                implicitHeight: 72

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theme.radiusMedium
                    color: Theme.islandSurfaceHover
                    border.color: Theme.accent
                    border.width: 1
                    visible: drop.containsDrag
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 16

                    Item {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        Layout.alignment: Qt.AlignVCenter

                        Avatar {
                            anchors.fill: parent
                            source: AccountService.avatar
                            initials: AccountService.initials
                        }

                        // Camera overlay on hover.
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: Theme.scrim
                            opacity: faceMouse.containsMouse ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation { duration: Theme.durationFast }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰄄"
                                font.family: Theme.fontMono
                                font.pixelSize: 16
                                color: Theme.scrimText
                            }
                        }

                        MouseArea {
                            id: faceMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.open()
                        }
                    }

                    // The chosen path, the account's avatar, or a prompt.
                    SettingLabel {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        label: Tr.t("Avatar")
                        reading: {
                            if (AccountService.busy === "picture")
                                return Tr.t("Saving…")
                            if (AccountService.failedKind === "picture")
                                return Tr.t("Failed to update avatar")
                            if (AccountService.avatar === "")
                                return Tr.t("Click or drop an image here")
                            if (SettingsService.userAvatar !== "" || !AccountService.shared)
                                return Tr.t("Lock screen only (run ./setup system to sync login screen)")
                            return Tr.t("Shown on lock and login screens")
                        }
                        alarm: AccountService.failedKind === "picture"
                    }

                    PillButton {
                        Layout.alignment: Qt.AlignVCenter
                        text: Tr.t("Clear")
                        icon: "󰜉"
                        implicitWidth: 92
                        implicitHeight: 30
                        visible: SettingsService.userAvatar !== ""
                            || (AccountService.shared && AccountService.systemAvatar !== "")
                        enabled: AccountService.busy === ""
                        onClicked: AccountService.clearPicture()
                    }
                }

                DropArea {
                    id: drop

                    anchors.fill: parent
                    // Stored as a path, not a file:// URL.
                    onDropped: event => {
                        if (event.urls.length === 0)
                            return
                        const url = String(event.urls[0])
                        AccountService.setPicture(url.startsWith("file://") ? url.slice(7) : url)
                    }
                }
            }

            // The account's full name where AccountsService can change it;
            // otherwise a name for the lock screen alone, as before.
            SettingField {
                label: Tr.t("Name")
                placeholder: AccountService.user
                // While it is written, what was typed, so the field never
                // jumps back to the old name under the hand.
                value: AccountService.busy === "name" || AccountService.namePause.running
                    ? AccountService.pendingName
                    : SettingsService.userName !== "" || !AccountService.accounts
                    ? SettingsService.userName : AccountService.fullName
                onEdited: text => AccountService.setName(text)
            }
        }

        // Each tile is the lock's own clock, drawn small over the wallpaper.
        SettingGroup {
            title: Tr.t("Lock screen clock")
            note: Tr.t("The login screen always uses the stacked style.")
            hint: Tr.t("The login screen runs before sign-in and cannot read per-user settings.")

            SettingTiles {
                label: Tr.t("Style")

                Repeater {
                    model: [
                        { id: "stacked", label: "Stacked" },
                        { id: "inline", label: "Inline" },
                        { id: "flip", label: "Flip" }
                    ]

                    PreviewTile {
                        id: clockTile

                        required property var modelData

                        stageHeight: 120
                        caption: Tr.t(clockTile.modelData.label)
                        selected: SettingsService.lockClock === clockTile.modelData.id
                        onPicked: SettingsService.set("lockClock", clockTile.modelData.id)

                        Image {
                            id: clockGround

                            anchors.fill: parent
                            source: WallpaperService.currentWallpaper
                                ? `file://${WallpaperService.currentWallpaper}` : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                            asynchronous: true
                            sourceSize.width: 320
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: clockGround
                            visible: clockGround.status === Image.Ready
                            blurEnabled: true
                            blur: 1
                            blurMax: 16
                        }

                        LockClock {
                            anchors.centerIn: parent
                            style: clockTile.modelData.id
                            at: new Date(2026, 0, 1, 9, 41)
                            scale: clockTile.modelData.id === "stacked" ? 0.17
                                : clockTile.modelData.id === "flip" ? 0.16 : 0.2
                        }
                    }
                }
            }
        }

        // What is playing, on the lock. Each tile is the lock drawn small:
        // the clock, and under it nothing, the cover, or the cover and lines.
        SettingGroup {
            title: Tr.t("Now playing")
            note: Tr.t("Shown on the lock screen while media is playing.")
            hint: Tr.t("Lyrics follow the Lyrics setting under Modules and are fetched from lrclib.net.")

            SettingTiles {
                label: Tr.t("Display")

                Repeater {
                    model: [
                        { id: "off", label: "Off" },
                        { id: "player", label: "Player only" },
                        { id: "lyrics", label: "Player & lyrics" }
                    ]

                    PreviewTile {
                        id: musicTile

                        required property var modelData

                        stageHeight: 120
                        caption: Tr.t(musicTile.modelData.label)
                        selected: SettingsService.lockMusic === musicTile.modelData.id
                        onPicked: SettingsService.set("lockMusic", musicTile.modelData.id)

                        Image {
                            id: musicGround

                            anchors.fill: parent
                            source: WallpaperService.currentWallpaper
                                ? `file://${WallpaperService.currentWallpaper}` : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                            asynchronous: true
                            sourceSize.width: 320
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: musicGround
                            visible: musicGround.status === Image.Ready
                            blurEnabled: true
                            blur: 1
                            blurMax: 16
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: musicTile.modelData.id === "off" ? 38 : 10
                            text: "9:41"
                            font.family: Theme.fontDisplay
                            font.pixelSize: musicTile.modelData.id === "off" ? 30 : 16
                            font.weight: Font.Bold
                            color: Theme.text
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 44
                            visible: musicTile.modelData.id !== "off"
                            spacing: 10

                            Rectangle {
                                width: 44
                                height: 44
                                radius: 8
                                color: Theme.accent
                            }

                            Column {
                                visible: musicTile.modelData.id === "lyrics"
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5

                                Repeater {
                                    model: [0.35, 1, 0.35]

                                    Rectangle {
                                        required property real modelData
                                        required property int index

                                        width: index === 1 ? 52 : 40
                                        height: 4
                                        radius: 2
                                        color: Theme.text
                                        opacity: modelData
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        SettingGroup {
            title: Tr.t("Background")
            note: Tr.t("Just enough to make the text underneath unreadable.")
            hint: Tr.t("The preview uses the wallpaper, since the lock screen's own capture is taken when it locks. It applies the same blur with the capsule on top, so you can judge how it reads.")

            // The lock drawn small three ways: the cover playing now as a wash
            // (a stand-in wash when nothing plays), the desktop with its
            // windows, and the bare wallpaper.
            SettingTiles {
                label: Tr.t("Behind it")
                reading: SettingsService.lockMusicGround === "wallpaper"
                    ? Tr.t("Nothing that was open shows")
                    : SettingsService.lockMusicGround === "cover"
                    ? Tr.t("The cover while music plays, otherwise the desktop")
                    : Tr.t("The screen as it was, blurred")

                Repeater {
                    model: [
                        { id: "cover", label: "The cover" },
                        { id: "desktop", label: "The desktop" },
                        { id: "wallpaper", label: "The wallpaper" }
                    ]

                    PreviewTile {
                        id: groundTile

                        required property var modelData

                        readonly property bool onCover: groundTile.modelData.id === "cover"
                        readonly property bool withWindows: groundTile.modelData.id === "desktop"

                        stageHeight: 120
                        caption: Tr.t(groundTile.modelData.label)
                        selected: SettingsService.lockMusicGround === groundTile.modelData.id
                        onPicked: SettingsService.set("lockMusicGround", groundTile.modelData.id)

                        // What the lock blurs: the wallpaper, with two windows
                        // on it for the desktop; the cover for the cover.
                        Item {
                            id: scene

                            anchors.fill: parent
                            visible: false
                            layer.enabled: true

                            Image {
                                id: behind

                                anchors.fill: parent
                                visible: !groundTile.onCover
                                source: WallpaperService.currentWallpaper
                                    ? `file://${WallpaperService.currentWallpaper}` : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 320
                            }

                            Repeater {
                                model: groundTile.withWindows
                                    ? [Qt.rect(0.08, 0.14, 0.5, 0.62), Qt.rect(0.46, 0.3, 0.46, 0.56)] : []

                                Rectangle {
                                    required property rect modelData

                                    x: modelData.x * scene.width
                                    y: modelData.y * scene.height
                                    width: modelData.width * scene.width
                                    height: modelData.height * scene.height
                                    radius: Theme.radiusSmall
                                    color: Theme.surface
                                    border.color: Theme.border
                                    border.width: 1
                                }
                            }

                            // With nothing playing, the accent stands in for
                            // the cover's colours.
                            Rectangle {
                                anchors.fill: parent
                                visible: groundTile.onCover
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: Theme.red }
                                    GradientStop { position: 0.5; color: Theme.accent }
                                    GradientStop { position: 1; color: Theme.yellow }
                                }
                            }

                            Image {
                                anchors.fill: parent
                                visible: groundTile.onCover && status === Image.Ready
                                source: groundTile.onCover ? MediaService.artUrl : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 48
                            }
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: scene
                            blurEnabled: true
                            blur: 1
                            blurMax: groundTile.onCover ? 32 : 16
                            brightness: groundTile.onCover ? -0.28 : -0.05
                            saturation: groundTile.onCover ? 0.25 : 0
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 44
                            height: 44
                            radius: 8
                            color: groundTile.onCover ? Theme.accent : Theme.island

                            Text {
                                anchors.centerIn: parent
                                text: groundTile.onCover ? "󰎈" : "󰌾"
                                font.family: Theme.fontMono
                                font.pixelSize: 18
                                color: groundTile.onCover ? Theme.accentText : Theme.text
                            }
                        }
                    }
                }
            }

            SettingSlider {
                label: Tr.t("Blur")
                value: SettingsService.lockBlur
                from: 8
                to: 64
                unit: " px"
                onMoved: value => SettingsService.set("lockBlur", Math.round(value))
            }

            SettingBlock {
                ClippingRectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    radius: Theme.radiusSmall
                    color: Theme.island
                    border.color: Theme.islandBorder
                    border.width: 1
                    contentUnderBorder: true

                    Image {
                        id: sample

                        anchors.fill: parent
                        source: WallpaperService.currentWallpaper
                            ? `file://${WallpaperService.currentWallpaper}` : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        asynchronous: true
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: sample
                        visible: sample.status === Image.Ready
                        blurEnabled: true
                        blur: 1
                        blurMax: SettingsService.lockBlur
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: sample.status !== Image.Ready
                        text: Tr.t("No wallpaper to show")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.textMuted
                    }

                    // A capsule on top, to judge legibility at this blur.
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        width: 196
                        height: 38
                        radius: height / 2
                        color: Theme.island

                        Text {
                            anchors.centerIn: parent
                            text: Tr.t("Type to unlock")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textMuted
                        }
                    }
                }
            }
        }

    }

    // ── WHEN YOU LEAVE ──────────────────────────────────────────────────────

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.tab === "idle"
        spacing: root.spacing

        SettingGroup {
            title: Tr.t("Idle & power")
            note: Tr.t("All timeouts are disabled by default.")
            hint: Tr.t("Media playback and apps that inhibit idle prevent all three timers. Set 'Turn off screen after' to a longer delay than 'Lock after' so the lock screen can capture the desktop before the display sleeps.")

            SettingSlider {
                label: Tr.t("Lock after")
                value: SettingsService.idleLock
                from: 0
                to: 60
                unit: " min"
                reading: SettingsService.idleLock === 0
                    ? Tr.t("Never") : `${SettingsService.idleLock} min`
                onMoved: value => SettingsService.set("idleLock", Math.round(value))
            }

            // Warns when the screen would turn off before the lock: the lock
            // captures the desktop as it goes up and cannot capture a screen that
            // is already off.
            SettingSlider {
                label: Tr.t("Turn off screen after")
                value: SettingsService.idleScreen
                from: 0
                to: 60
                unit: " min"
                reading: {
                    if (SettingsService.idleScreen === 0)
                        return Tr.t("Never")
                    if (SettingsService.idleLock === 0
                            || SettingsService.idleScreen >= SettingsService.idleLock)
                        return `${SettingsService.idleScreen} min`
                    return `${SettingsService.idleScreen} min · ${Tr.t("before lock")}`
                }
                onMoved: value => SettingsService.set("idleScreen", Math.round(value))
            }

            SettingSlider {
                label: Tr.t("Suspend after")
                value: SettingsService.idleSuspend
                from: 0
                to: 60
                unit: " min"
                reading: SettingsService.idleSuspend === 0
                    ? Tr.t("Never") : `${SettingsService.idleSuspend} min`
                onMoved: value => SettingsService.set("idleSuspend", Math.round(value))
            }
        }

        SettingGroup {
            title: Tr.t("Screensaver")
            note: Tr.t("Fullscreen overlay shown across all displays when idle.")
            hint: Tr.t("Dismisses on any key press or pointer movement, and pauses automatically during media playback or when Caffeine is active.")

            SettingSlider {
                label: Tr.t("Start after")
                value: SettingsService.screensaverTimeout
                from: 0
                to: 30
                unit: " min"
                reading: SettingsService.screensaverTimeout === 0
                    ? Tr.t("Never") : `${SettingsService.screensaverTimeout} min`
                onMoved: value => SettingsService.set("screensaverTimeout", Math.round(value))
            }

            SettingRow {
                label: Tr.t("Style")
                reading: SettingsService.screensaverStyle === "ascii"
                    ? Tr.t("Animated RENOVATIO ASCII wordmark")
                    : SettingsService.screensaverStyle === "clock"
                        ? Tr.t("Minimal drifting clock")
                        : Tr.t("Current wallpaper with clock")

                SegmentedControl {
                    options: [
                        { id: "ascii",     label: Tr.t("ASCII") },
                        { id: "clock",     label: Tr.t("Clock") },
                        { id: "wallpaper", label: Tr.t("Wallpaper") }
                    ]
                    current: SettingsService.screensaverStyle
                    onSelected: id => SettingsService.set("screensaverStyle", id)
                }
            }

            SettingRow {
                label: Tr.t("Preview")
                reading: Tr.t("Test the screensaver immediately")

                PillButton {
                    text: Tr.t("Preview")
                    icon: "󰐊"
                    onClicked: IdleService.startScreensaver()
                }
            }
        }
    }
}
