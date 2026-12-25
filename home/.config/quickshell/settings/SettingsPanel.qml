// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G S   P A N E L                                            │
// │   sections on the left, one page at a time on the right                  │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../theme"
import "../services"
import "../components"

// Sidebar and page. `SettingsWindow` owns the window; this owns the sections.
//
// Settings are filed by what they change, not by how they are applied, so the
// window rounding is under Appearance rather than on a compositor page. The
// sidebar is grouped into categories and a long section is split into parts
// (`TabStrip`): two levels of navigation, no more.
//
// Where an option is a shape, the control is a live miniature built from the
// real components (`PreviewTile`), so it follows the palette and cannot go
// stale the way a screenshot would.
Item {
    id: root

    signal closed()
    signal panelRequested(string panel)

    readonly property int gap: 12

    // ── THE GROUPS ──────────────────────────────────────────────────────────

    readonly property var categories: [
        { id: "shell",   label: Tr.t("SHELL") },
        { id: "desk",    label: Tr.t("DESKTOP") },
        { id: "session", label: Tr.t("SYSTEM") }
    ]

    // ── THE SECTIONS ────────────────────────────────────────────────────────
    //
    // One row per page. `keywords` are extra search terms beyond the label.
    readonly property var sections: [
        { id: "bar", category: "shell", icon: "󰧨", label: Tr.t("Bar"),
          blurb: Tr.t("Top bar appearance, module layout, workspaces, and notifications."),
          tabs: [{ id: "style", label: Tr.t("Style") },
                 { id: "layout", label: Tr.t("Layout") },
                 { id: "workspaces", label: Tr.t("Workspaces") },
                 { id: "notifications", label: Tr.t("Notifications") }],
          keywords: "bar style grouped centered edge-aligned spread one island capsule bezel frame sides capsules wallpaper every screen monitors height margin scale ground glass classic liquid shadow notch floating rounded corners layout left right split drag catalogue chip icon ring figure hover shape modules battery timer volume brightness network wifi speed download upload traffic bluetooth weather stats cpu updates capture record screenshot buttons glance clock time date seconds format beside running activities privacy microphone camera recording workspace workspaces strip dots bars rings numbers roman kanji greek apps icons shown available shared per screen startup autostart notification notifications toast do not disturb silence timeout history clear",
          page: barPage },

        { id: "controls", category: "shell", icon: "󰕰", label: Tr.t("Control Center"),
          blurb: Tr.t("Panel opened by clicking the top island."),
          tabs: [],
          keywords: "controls control centre center panel doors buttons row board tasks kanban stats blocks grid toggles tiles arrange edit tray wifi bluetooth airplane microphone focus keep awake caffeine clock time",
          page: controlsPage },

        { id: "launcher", category: "shell", icon: "󰍉", label: Tr.t("Launcher"),
          blurb: Tr.t("App search, prefixes, and clipboard history."),
          tabs: [{ id: "results", label: Tr.t("Results") },
                 { id: "sigils", label: Tr.t("Prefixes") },
                 { id: "clipboard", label: Tr.t("Clipboard") }],
          keywords: "launcher search apps results fallback fallbacks web address url browser terminal command calculate run window timer note task board prefix sigil order recent frequency clipboard history copy paste images wipe lock",
          page: launcherPage },

        { id: "dock", category: "shell", icon: "󱂩", label: Tr.t("Dock"),
          blurb: Tr.t("Dock behavior and pinned applications."),
          tabs: [],
          keywords: "dock apps applications launcher pinned kept favourite favorite running edge bottom left right align icon size magnify ground glass classic liquid background opacity shadow autohide taskbar menu windows close every screen monitors",
          page: dockPage },

        { id: "widgets", category: "shell", icon: "󰕮", label: Tr.t("Desktop"),
          blurb: Tr.t("Widgets displayed on the wallpaper beneath windows."),
          tabs: [],
          keywords: "widgets desktop wallpaper widget place drag size shape arrange edit tray face theme analogue analog modern sticker ground glass classic liquid background opacity shadow spectrum empty workspace",
          page: widgetsPage },

        { id: "modules", category: "shell", icon: "󰆧", label: Tr.t("Modules"),
          blurb: Tr.t("Shared settings for bar, desktop, and panel modules."),
          tabs: [],
          keywords: "modules weather location place city lyrics lrclib song music media card cover shape round circle calendar events google outlook icloud ics ical link agenda khal caldav radicale vdirsyncer taskmaster tasks todo board world clock timezone cities",
          page: modulesPage },

        { id: "appearance", category: "desk", icon: "󰏘", label: Tr.t("Appearance"),
          blurb: Tr.t("Wallpaper, terminal styling, fonts, and shell animations."),
          tabs: [{ id: "wallpaper", label: Tr.t("Wallpaper") },
                 { id: "terminal", label: Tr.t("Terminal") },
                 { id: "type", label: Tr.t("Fonts") },
                 { id: "motion", label: Tr.t("Animations") }],
          keywords: "appearance theme colour color palette wallpaper transition fade wipe wave circle random day night light dark schedule auto terminal kitty ground glass font family sans mono nerd icons typeface animation speed pace curve easing motion game mode performance",
          page: appearancePage },

        { id: "windows", category: "desk", icon: "󰖯", label: Tr.t("Windows"),
          blurb: Tr.t("Hyprland window layout, borders, effects, and animations."),
          tabs: [],
          keywords: "windows layout dwindle master scrolling rounding border gaps inner outer opacity inactive blur refraction glass hyprglass shadow animation preset hyprland",
          page: windowsPage },

        { id: "scratchpads", category: "desk", icon: "󰖲", label: Tr.t("Scratchpads"),
          blurb: Tr.t("Toggleable special workspaces with custom shortcuts and commands."),
          tabs: [],
          keywords: "scratchpad scratchpads special workspace named toggle key shortcut command script terminal app launch icon glyph",
          page: scratchpadsPage },

        { id: "monitors", category: "desk", icon: "󰍹", label: Tr.t("Displays"),
          blurb: Tr.t("Display arrangement, resolution, brightness, and lid behavior."),
          tabs: [{ id: "arrangement", label: Tr.t("Arrangement") },
                 { id: "screen", label: Tr.t("Display") },
                 { id: "lid", label: Tr.t("Laptop Lid") }],
          keywords: "displays monitor screen resolution refresh scale rotate transform vrr mirror extend primary lid clamshell laptop close brightness dim darker below backlight floor",
          page: monitorsPage },

        { id: "input", category: "desk", icon: "󰍽", label: Tr.t("Input"),
          blurb: Tr.t("Keyboard layouts, pointer speed, and cursor appearance."),
          tabs: [{ id: "keyboard", label: Tr.t("Keyboard") },
                 { id: "pointer", label: Tr.t("Pointer") }],
          keywords: "input keyboard layout repeat mouse sensitivity pointer cursor size colour color",
          page: inputPage },

        { id: "keys", category: "desk", icon: "󰌌", label: Tr.t("Shortcuts"),
          blurb: Tr.t("Keyboard shortcuts for the shell and Hyprland."),
          tabs: [{ id: "shell", label: Tr.t("Shell") },
                 { id: "compositor", label: Tr.t("Hyprland") }],
          keywords: "keys shortcut shortcuts binding hotkey super rebind zen hide widgets",
          page: keysPage },

        { id: "session", category: "session", icon: "󰌾", label: Tr.t("Session"),
          blurb: Tr.t("User profile, lock screen, and idle power settings."),
          tabs: [{ id: "lock", label: Tr.t("Lock Screen") },
                 { id: "idle", label: Tr.t("Idle & Power") }],
          keywords: "session lock blur password suspend security idle timeout sleep screen off dpms away never lock after screensaver ascii avatar picture name account clock stacked inline flip music song lyrics cover now playing",
          page: sessionPage },

        { id: "system", category: "session", icon: "󰍛", label: Tr.t("System"),
          blurb: Tr.t("Profiles, updates, and hardware details."),
          tabs: [{ id: "profiles", label: Tr.t("Profiles") },
                 { id: "updates", label: Tr.t("Updates") },
                 { id: "machine", label: Tr.t("About") }],
          keywords: "system about version update updates upgrade changelog commits cpu memory uptime reset defaults profile profiles switch rename duplicate delete import export backup file json changed files edited deleted restore wallpapers .new config dotfiles keep mine",
          page: systemPage }
    ]

    // ── NAVIGATION ──────────────────────────────────────────────────────────
    //
    // A history rather than a single id, so a page that links to another can
    // be left with the back button.
    property var trail: [{ section: "bar", tab: "style" }]
    property int cursor: 0

    readonly property string section: root.trail[root.cursor].section
    readonly property string tab: root.trail[root.cursor].tab

    readonly property var current:
        root.sections.find(entry => entry.id === root.section) ?? root.sections[0]

    function firstTab(id: string): string {
        const entry = root.sections.find(other => other.id === id)
        return entry && entry.tabs.length > 0 ? entry.tabs[0].id : ""
    }

    // The part each section was last left on.
    property var visited: ({})

    function go(id: string, wanted: string): void {
        const part = wanted !== undefined && wanted !== ""
            ? wanted : (root.visited[id] ?? root.firstTab(id))
        if (id === root.section && part === root.tab)
            return
        const path = root.trail.slice(0, root.cursor + 1)
        path.push({ section: id, tab: part })
        root.trail = path
        root.cursor = path.length - 1
        page.contentY = 0
    }

    function show(part: string): void {
        if (part === root.tab)
            return
        const kept = Object.assign({}, root.visited)
        kept[root.section] = part
        root.visited = kept
        const path = root.trail.slice()
        path[root.cursor] = { section: root.section, tab: part }
        root.trail = path
        page.contentY = 0
    }

    function back(): void {
        if (root.cursor > 0) {
            root.cursor--
            page.contentY = 0
        }
    }

    function forward(): void {
        if (root.cursor < root.trail.length - 1) {
            root.cursor++
            page.contentY = 0
        }
    }

    property string filter: ""

    function matches(entry: var): bool {
        const term = root.filter.trim().toLowerCase()
        if (term === "")
            return true
        // Labels are translated; keywords are English, so both languages match.
        const parts = entry.tabs.map(part => part.label).join(" ").toLowerCase()
        return entry.label.toLowerCase().includes(term)
            || entry.keywords.includes(term)
            || entry.blurb.toLowerCase().includes(term)
            || parts.includes(term)
    }

    readonly property var shown: root.sections.filter(entry => root.matches(entry))

    // Flattened: a heading per non-empty group followed by its sections, so a
    // single ListView and scroll position covers the whole sidebar.
    readonly property var sidebar: {
        const rows = []
        for (const group of root.categories) {
            const members = root.shown.filter(entry => entry.category === group.id)
            if (members.length === 0)
                continue
            rows.push({ heading: true, label: group.label, id: `head:${group.id}` })
            for (const entry of members)
                rows.push({ heading: false, label: entry.label,
                            icon: entry.icon, id: entry.id })
        }
        return rows
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: root.gap

        // ── SIDEBAR ─────────────────────────────────────────────────────────

        Rectangle {
            Layout.preferredWidth: 206
            Layout.maximumWidth: 206
            Layout.fillWidth: false
            Layout.fillHeight: true
            radius: Theme.radiusLarge
            color: Theme.islandSurface
            border.color: Theme.islandBorder
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 8

                // ── SIGNATURE ───────────────────────────────────────────────
                //
                // The name in the script face, beside the palette board painted
                // in the active palette.
                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    implicitHeight: 38

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        PaletteBoard {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 34
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "renovatio"
                            font.family: Theme.fontSignature
                            font.pixelSize: 28
                            color: Theme.text
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    radius: Theme.radiusSmall
                    color: Theme.island
                    border.color: search.activeFocus ? Theme.accent : Theme.islandBorder
                    border.width: 1

                    Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            color: Theme.textMuted
                        }

                        TextInput {
                            id: search

                            Layout.fillWidth: true
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.text
                            selectByMouse: true
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.accentText
                            clip: true
                            focus: true

                            onTextEdited: root.filter = text

                            // Escape clears the field first, and closes the
                            // window only once it is empty.
                            Keys.onEscapePressed: event => {
                                if (search.text === "") {
                                    event.accepted = false
                                    return
                                }
                                search.text = ""
                                root.filter = ""
                            }

                            // Enter opens the first match.
                            Keys.onReturnPressed: {
                                if (root.shown.length > 0)
                                    root.go(root.shown[0].id, "")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: search.text === ""
                                text: Tr.t("Search settings")
                                font: search.font
                                color: Theme.textMuted
                            }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 1
                    model: root.sidebar
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: entry

                        required property var modelData

                        readonly property bool active:
                            !entry.modelData.heading
                            && entry.modelData.id === root.section

                        width: ListView.view.width
                        height: entry.modelData.heading ? 24 : 30

                        // Group heading; not clickable.
                        Text {
                            visible: entry.modelData.heading
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            text: entry.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLabel
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                            color: Theme.textMuted
                            opacity: 0.7
                        }

                        Rectangle {
                            visible: !entry.modelData.heading
                            anchors.fill: parent
                            radius: Theme.radiusSmall
                            color: entry.active ? Theme.islandSurfaceHover
                                : (entryMouse.containsMouse ? Theme.island : Qt.alpha(Theme.island, 0))
                            border.color: entry.active ? Theme.accent : "transparent"
                            border.width: 1

                            Behavior on color { ColorAnimation { duration: Theme.durationFast } }
                            Behavior on border.color { ColorAnimation { duration: Theme.durationFast } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 11

                                Text {
                                    text: entry.modelData.icon ?? ""
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
                                    color: entry.active ? Theme.accent : Theme.textMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: entry.modelData.label
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: entry.active ? Font.DemiBold : Font.Normal
                                    color: entry.active ? Theme.accent : Theme.text
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.go(entry.modelData.id, "")
                            }
                        }
                    }
                }
            }
        }

        // ── PAGE ────────────────────────────────────────────────────────────

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.gap

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                IconButton {
                    icon: "󰅁"
                    iconSize: 13
                    opacity: root.cursor > 0 ? 1 : 0.3
                    onClicked: root.back()
                }

                IconButton {
                    icon: "󰅂"
                    iconSize: 13
                    opacity: root.cursor < root.trail.length - 1 ? 1 : 0.3
                    onClicked: root.forward()
                }

                Item { Layout.fillWidth: true }

                IconButton {
                    icon: "󰅖"
                    iconSize: 13
                    onClicked: root.closed()
                }
            }

            // One scroll area for the whole page, hero and strip included;
            // sections never scroll on their own.
            Flickable {
                id: page

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: body.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: body

                    width: page.width
                    spacing: root.gap

                    SettingsHero {
                        Layout.fillWidth: true
                        icon: root.current.icon
                        title: root.current.label
                    }

                    TabStrip {
                        Layout.fillWidth: true
                        tabs: root.current.tabs
                        current: root.tab
                        onPicked: id => root.show(id)
                    }

                    Loader {
                        id: pageLoader

                        Layout.fillWidth: true
                        sourceComponent: root.current.page

                        onLoaded: pageLoader.item.tab = Qt.binding(() => root.tab)

                        onSourceComponentChanged: pageFade.restart()

                        NumberAnimation {
                            id: pageFade
                            target: pageLoader
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Theme.durationFast
                            easing.type: Theme.easing
                        }
                    }
                }
            }
        }
    }

    Component { id: barPage;        BarSection {} }
    // Widgets are arranged on the desktop itself, behind this window.
    Component { id: widgetsPage;    WidgetsSection {
        onArranging: root.closed() } }
    Component { id: modulesPage;    ModulesSection {} }
    // Open the control centre before closing, while this panel still exists
    // to emit the request.
    Component { id: controlsPage;   ControlsSection {
        onArranging: {
            root.panelRequested("controls")
            root.closed()
        } } }
    Component { id: dockPage;       DockSection {} }
    Component { id: launcherPage;   LauncherSection {} }
    Component { id: appearancePage; AppearanceSection {
        onPanelRequested: name => root.panelRequested(name) } }
    Component { id: windowsPage;    WindowsSection {} }
    Component { id: inputPage;      InputSection {} }
    Component { id: monitorsPage;   MonitorsSection {} }
    Component { id: scratchpadsPage; ScratchpadsSection {} }
    Component { id: keysPage;       KeysSection {} }
    Component { id: sessionPage;    SessionSection {} }
    Component { id: systemPage;     SystemSection {} }
}
