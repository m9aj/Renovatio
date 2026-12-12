// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M O D U L E S   S E C T I O N                                          │
// │   modules · what they know, wherever they are shown                      │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"
import "../services"
import "../components"
import "../desktop"

// The modules' own settings: read by a chip on the bar, a widget on the
// desktop and a panel alike, so they belong to none of those pages.
SettingsSection {
    id: root

    // Unused: this page has no parts, but `SettingsPanel` sets it on all pages.
    property string tab: ""

    // The calendar links' rows say how each read, so the page reads them.
    Component.onCompleted: AgendaService.subscribe()
    Component.onDestruction: AgendaService.release()

    SettingGroup {
        title: Tr.t("Weather")
        note: Tr.t("City, postal code, or airport code.")
        hint: Tr.t("If left blank, wttr.in estimates your location from your IP address, which can be inaccurate. Setting a city, postal code, or airport code is more reliable.")

        // wttr.in answers an unknown place with prose and the widget
        // keeps its last reading, so the error is shown here.
        SettingField {
            label: Tr.t("Location")
            reading: WeatherService.placeUnknown
                ? Tr.t("Location not found — showing last known reading") : ""
            alarm: WeatherService.placeUnknown
            placeholder: Tr.t("Auto-detect from IP")
            value: SettingsService.weatherPlace
            onEdited: value => SettingsService.set("weatherPlace", value.trim())
        }

        SettingRow {
            label: Tr.t("Units")

            SegmentedControl {
                options: [
                    { id: "m", label: "°C" },
                    { id: "u", label: "°F" }
                ]
                current: SettingsService.weatherUnits
                onSelected: id => SettingsService.set("weatherUnits", id)
            }
        }
    }

    // The calendars the calendar card reads, by their iCalendar link or CalDAV.
    SettingGroup {
        title: Tr.t("Calendar")
        note: Tr.t("External calendars shown via iCalendar (.ics) URLs or CalDAV.")
        hint: Tr.t("Google: Settings › your calendar › Secret address in iCal format. Outlook: Settings › Calendar › Shared calendars › Publish a calendar (ICS link). For Radicale, Nextcloud, or other CalDAV servers, enter the server URL, username, and password below (stored in the system keyring and synced every 10 minutes).")

        Repeater {
            model: ScriptModel {
                values: SettingsService.calendarLinks ?? []
                objectProp: "url"
            }

            SettingRow {
                id: linkRow

                required property var modelData
                readonly property var report: AgendaService.links[linkRow.modelData.url] ?? null

                label: linkRow.modelData.name || Tr.t("Calendar")
                reading: !linkRow.report ? Tr.t("Loading…")
                    : linkRow.report.ok ? Tr.t("%1 upcoming events").arg(linkRow.report.count)
                    : `${Tr.t("Failed to load")} · ${linkRow.report.error}`
                alarm: linkRow.report !== null && !linkRow.report.ok

                IconButton {
                    icon: "󰆴"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    onClicked: AgendaService.removeLink(linkRow.modelData.url)
                }
            }
        }

        SettingBlock {
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                LinkField {
                    id: linkName

                    Layout.preferredWidth: 140
                    placeholder: Tr.t("Name")
                }

                LinkField {
                    id: linkUrl

                    Layout.fillWidth: true
                    placeholder: Tr.t("https://… .ics")
                    onAccepted: linkAdd.add()
                }

                PillButton {
                    id: linkAdd

                    function add(): void {
                        const url = linkUrl.text.trim()
                        if (!/^(https?|webcal):\/\//.test(url))
                            return
                        AgendaService.addLink(linkName.text.trim() || Tr.t("Calendar"), url)
                        linkName.text = ""
                        linkUrl.text = ""
                    }

                    text: Tr.t("Add")
                    icon: "󰐕"
                    enabled: /^(https?|webcal):\/\//.test(linkUrl.text.trim())
                    onClicked: linkAdd.add()
                }
            }
        }

        SettingDivider {}

        SettingRow {
            label: Tr.t("CalDAV")
            reading: !AgendaService.caldavAvailable
                ? Tr.t("Not installed · %1").arg((AgendaService.caldavMissing ?? []).join(", "))
                : AgendaService.caldavBusy ? Tr.t("Syncing…")
                : AgendaService.caldavError !== "" ? `${Tr.t("Failed")} · ${AgendaService.caldavError}`
                : AgendaService.caldavConfigured
                    ? Tr.t("Connected · %1 (%2)").arg(AgendaService.caldavUrl).arg(AgendaService.caldavUsername)
                : Tr.t("Not connected")
            alarm: AgendaService.caldavError !== ""

            RowLayout {
                visible: AgendaService.caldavAvailable && AgendaService.caldavConfigured
                spacing: 6

                IconButton {
                    icon: "󰑓"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    enabled: !AgendaService.caldavBusy
                    onClicked: AgendaService.syncCaldav()
                }

                IconButton {
                    icon: "󰆴"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    enabled: !AgendaService.caldavBusy
                    onClicked: {
                        AgendaService.removeCaldav()
                        caldavPass.text = ""
                    }
                }
            }
        }

        SettingBlock {
            visible: AgendaService.caldavAvailable

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                LinkField {
                    id: caldavUrl

                    Layout.fillWidth: true
                    placeholder: Tr.t("https://cal.example.com/caldav/")
                    text: AgendaService.caldavUrl
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    LinkField {
                        id: caldavUser

                        Layout.preferredWidth: 140
                        placeholder: Tr.t("Username")
                        text: AgendaService.caldavUsername
                    }

                    LinkField {
                        id: caldavPass

                        Layout.fillWidth: true
                        secret: true
                        placeholder: AgendaService.caldavHasPassword
                            ? Tr.t("Password (saved)")
                            : Tr.t("Password")
                        onAccepted: caldavSave.save()
                    }

                    PillButton {
                        id: caldavSave

                        function save(): void {
                            const url = caldavUrl.text.trim()
                            const user = caldavUser.text.trim()
                            if (!/^https?:\/\//.test(url) || user === "")
                                return
                            if (caldavPass.text === "" && !AgendaService.caldavHasPassword)
                                return
                            AgendaService.configureCaldav(url, user, caldavPass.text)
                            caldavPass.text = ""
                        }

                        text: AgendaService.caldavConfigured ? Tr.t("Update") : Tr.t("Connect")
                        icon: "󰄬"
                        enabled: !AgendaService.caldavBusy
                            && /^https?:\/\//.test(caldavUrl.text.trim())
                            && caldavUser.text.trim() !== ""
                            && (caldavPass.text !== "" || AgendaService.caldavHasPassword)
                        onClicked: caldavSave.save()
                    }
                }
            }
        }
    }

    SettingGroup {
        title: Tr.t("Tasks (Tududi)")
        note: Tr.t("Two-way sync between the Task Board, Calendar due dates, and a Tududi server.")
        hint: Tr.t("Generate an API key in Tududi › Settings › API Keys. The key is stored in the system keyring and synced every 5 minutes.")

        SettingRow {
            label: Tr.t("Tududi")
            reading: !TasksService.tududiAvailable
                ? Tr.t("Not available · install libsecret")
                : TasksService.tududiBusy ? Tr.t("Syncing…")
                : TasksService.tududiError !== "" ? `${Tr.t("Failed")} · ${TasksService.tududiError}`
                : TasksService.tududiConfigured
                    ? Tr.t("Connected · %1").arg(TasksService.tududiUrl)
                : Tr.t("Not connected")
            alarm: TasksService.tududiError !== ""

            RowLayout {
                visible: TasksService.tududiAvailable && TasksService.tududiConfigured
                spacing: 6

                IconButton {
                    icon: "󰑓"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    enabled: !TasksService.tududiBusy
                    onClicked: TasksService.syncTududi()
                }

                IconButton {
                    icon: "󰆴"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    enabled: !TasksService.tududiBusy
                    onClicked: {
                        TasksService.removeTududi()
                        tududiToken.text = ""
                    }
                }
            }
        }

        SettingBlock {
            visible: TasksService.tududiAvailable

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                LinkField {
                    id: tududiUrl

                    Layout.fillWidth: true
                    placeholder: Tr.t("https://tududi.example.com")
                    text: TasksService.tududiUrl
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    LinkField {
                        id: tududiToken

                        Layout.fillWidth: true
                        secret: true
                        placeholder: TasksService.tududiHasToken
                            ? Tr.t("API key (saved)")
                            : Tr.t("API key")
                        onAccepted: tududiSave.save()
                    }

                    PillButton {
                        id: tududiSave

                        function save(): void {
                            const url = tududiUrl.text.trim()
                            const token = tududiToken.text.trim()
                            if (!/^https?:\/\//.test(url))
                                return
                            if (token === "" && !TasksService.tududiHasToken)
                                return
                            TasksService.configureTududi(url, token)
                            tududiToken.text = ""
                        }

                        text: TasksService.tududiConfigured ? Tr.t("Update") : Tr.t("Connect")
                        icon: "󰄬"
                        enabled: !TasksService.tududiBusy
                            && /^https?:\/\//.test(tududiUrl.text.trim())
                            && (tududiToken.text.trim() !== "" || TasksService.tududiHasToken)
                        onClicked: tududiSave.save()
                    }
                }
            }
        }
    }

    SettingGroup {
        title: Tr.t("Lyrics")
        note: Tr.t("Synchronized lyrics for the currently playing track.")
        hint: Tr.t("Fetched from lrclib.net by track title and artist (no account required). Shown in the island summary, media card, desktop lyrics widget, and lock screen.")

        SettingRow {
            label: Tr.t("Fetch lyrics")
            reading: SettingsService.lyrics
                ? Tr.t("Look up lyrics on lrclib.net")
                : Tr.t("Disabled")

            ToggleSwitch {
                checked: SettingsService.lyrics
                onToggled: checked => SettingsService.set("lyrics", checked)
            }
        }
    }

    SettingGroup {
        title: Tr.t("Album art")
        note: Tr.t("Cover art shape across Control Center, island, media card, and lyrics.")

        SettingRow {
            label: Tr.t("Shape")
            reading: SettingsService.mediaCover === "circle"
                ? Tr.t("Circular") : Tr.t("Rounded rectangle")

            SegmentedControl {
                options: [
                    { id: "rectangle", label: Tr.t("Rectangle") },
                    { id: "circle", label: Tr.t("Circle") }
                ]
                current: SettingsService.mediaCover
                onSelected: id => SettingsService.set("mediaCover", id)
            }
        }
    }

    SettingGroup {
        title: Tr.t("World Clock")
        note: Tr.t("Cities displayed in the Control Center World Clock block.")
        hint: Tr.t("Use standard IANA timezone names (e.g. America/New_York, Europe/London, Asia/Kolkata, Asia/Tokyo).")

        Repeater {
            model: ScriptModel {
                values: Array.from(SettingsService.worldClocks ?? [])
            }

            SettingRow {
                id: clockRow

                required property var modelData
                required property int index

                label: clockRow.modelData.label || clockRow.modelData.zone || ""
                reading: clockRow.modelData.zone ?? ""

                IconButton {
                    icon: "󰆴"
                    iconSize: 14
                    implicitWidth: 30
                    implicitHeight: 28
                    onClicked: {
                        const list = Array.from(SettingsService.worldClocks ?? [])
                        SettingsService.set("worldClocks", list.filter((item, at) => at !== clockRow.index))
                    }
                }
            }
        }

        SettingBlock {
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                LinkField {
                    id: cityName

                    Layout.preferredWidth: 140
                    placeholder: Tr.t("City")
                }

                LinkField {
                    id: cityZone

                    Layout.fillWidth: true
                    placeholder: Tr.t("e.g. Asia/Kolkata")
                    onAccepted: cityAdd.add()
                }

                PillButton {
                    id: cityAdd

                    function add(): void {
                        const zone = cityZone.text.trim()
                        if (zone === "")
                            return
                        const label = cityName.text.trim() || zone.split("/").pop().replace(/_/g, " ")
                        const next = Array.from(SettingsService.worldClocks ?? [])
                            .map(item => Object.assign({}, item))
                        next.push({ label: label, zone: zone })
                        SettingsService.set("worldClocks", next)
                        cityName.text = ""
                        cityZone.text = ""
                    }

                    text: Tr.t("Add")
                    icon: "󰐕"
                    enabled: cityZone.text.trim() !== ""
                    onClicked: cityAdd.add()
                }
            }
        }
    }
}
