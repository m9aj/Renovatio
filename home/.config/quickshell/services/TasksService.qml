// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T A S K S   S E R V I C E                                              │
// │   tasks · due dates and board state                                      │
// │                                                                          │
// │   renovatio                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

// Tasks: a line, a state (to do, doing, done) and an optional due day. The
// board lays them out by state and the calendar marks them by day; both read
// the same list. Unlike notes (`NotesService`), tasks have a state and a date.
//
// Stored in `tasks.json` in the state directory, written after a short
// debounce.
Singleton {
    id: root

    readonly property bool ready: true
    signal windowRequested()

    readonly property string taskmasterScript: Quickshell.shellPath("scripts/taskmaster.py")
    property bool taskmasterAvailable: false
    property bool taskmasterConfigured: false
    property string taskmasterUrl: ""
    property bool taskmasterBusy: false
    property string taskmasterError: ""

    // ── STATES ──────────────────────────────────────────────────────────────
    //
    // In board order. A finished task stays on its calendar day, struck
    // through.
    readonly property var states: [
        { id: "todo",  label: Tr.t("To do"), icon: "󰄰" },
        { id: "doing", label: Tr.t("Doing"), icon: "󰪡" },
        { id: "done",  label: Tr.t("Done"),  icon: "󰄲" }
    ]

    function stateEntry(id: string): var {
        return root.states.find(item => item.id === id) ?? root.states[0]
    }

    function stateAfter(id: string): string {
        const at = root.states.findIndex(item => item.id === id)
        return root.states[Math.min(root.states.length - 1, at + 1)].id
    }

    // ── TODAY ───────────────────────────────────────────────────────────────
    //
    // Days are `yyyy-MM-dd` strings, so they compare as text.
    readonly property SystemClock clock: SystemClock {
        precision: SystemClock.Minutes
    }

    function dayKey(date: var): string {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function dateOf(key: string): var {
        const parts = (key ?? "").split("-")
        if (parts.length !== 3)
            return null
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    }

    readonly property string todayKey: root.dayKey(root.clock.date)

    function shifted(days: int): string {
        const date = new Date(root.clock.date)
        date.setDate(date.getDate() + days)
        return root.dayKey(date)
    }

    // ── COLLECTION ──────────────────────────────────────────────────────────
    //
    //   key       unique id, e.g. "task-m2k9x1"
    //   text      the line
    //   body      optional details, or ""
    //   state     one of `states`
    //   due       a day key, or "" for none
    //   rank      order within its column, lowest first
    //   created   ms since epoch
    //   finished  when it reached `done`, or 0
    property var tasks: []

    function normalise(list: var): var {
        const rows = []
        const length = list && typeof list.length === "number" ? list.length : 0
        for (let index = 0; index < length; index++) {
            const kept = list[index]
            if (!kept || !kept.key)
                continue
            const row = Object.assign({
                text: "", body: "", state: "todo", due: "", rank: index, created: 0, finished: 0
            }, kept)
            if (!root.states.some(item => item.id === row.state))
                row.state = "todo"
            rows.push(row)
        }
        return rows
    }

    function entry(key: string): var {
        return root.tasks.find(task => task.key === key) ?? null
    }

    function byRank(left: var, right: var): int {
        return left.rank !== right.rank ? left.rank - right.rank : left.created - right.created
    }

    // A column of the board, top to bottom.
    function inState(state: string): var {
        return root.tasks.filter(task => task.state === state).sort(root.byRank)
    }

    function countIn(state: string): int {
        return root.tasks.filter(task => task.state === state).length
    }

    readonly property int count: root.tasks.length

    function firstLine(text: string): string {
        if (!text)
            return ""
        const line = String(text).split(/\r?\n/)[0].trim()
        return line
    }

    function ageOf(ms: real): string {
        if (!(ms > 0))
            return "just now"
        const mins = Math.floor((Date.now() - ms) / 60000)
        if (mins < 1)
            return "just now"
        if (mins < 60)
            return `${mins}m`
        const hours = Math.floor(mins / 60)
        if (hours < 24)
            return `${hours}h`
        return `${Math.floor(hours / 24)}d`
    }
    readonly property int pending: root.tasks.filter(task => task.state !== "done").length

    // ── BY DAY ──────────────────────────────────────────────────────────────

    // Due on a day: unfinished first, then in board order.
    function on(day: string): var {
        return root.tasks
            .filter(task => task.due === day)
            .sort((left, right) => {
                const doneLeft = left.state === "done" ? 1 : 0
                const doneRight = right.state === "done" ? 1 : 0
                return doneLeft !== doneRight ? doneLeft - doneRight : root.byRank(left, right)
            })
    }

    function countOn(day: string): int {
        return root.tasks.filter(task => task.due === day).length
    }

    function pendingOn(day: string): int {
        return root.tasks.filter(task => task.due === day && task.state !== "done").length
    }

    function isOverdue(task: var): bool {
        return task && task.due !== "" && task.state !== "done" && task.due < root.todayKey
    }

    readonly property var dated: root.tasks
        .filter(task => task.due !== "")
        .sort((left, right) => left.due < right.due ? -1 : (left.due > right.due ? 1 : root.byRank(left, right)))

    readonly property var overdue: root.dated.filter(task => root.isOverdue(task))

    // Unfinished dated tasks from today on; `next` is shown beside the date
    // on the wide calendar face.
    readonly property var upcoming: root.dated
        .filter(task => task.state !== "done" && task.due >= root.todayKey)

    readonly property var next: root.upcoming[0] ?? null

    // Unfinished tasks: dated ones first by due day (so overdue lead), then
    // undated ones in board order.
    readonly property var queue: root.tasks
        .filter(task => task.state !== "done")
        .sort((left, right) => {
            if (left.due !== "" && right.due !== "")
                return left.due < right.due ? -1 : (left.due > right.due ? 1 : root.byRank(left, right))
            if (left.due !== "")
                return -1
            if (right.due !== "")
                return 1
            return root.byRank(left, right)
        })

    // Overdue, else due today, else the next task, else nothing.
    readonly property string summary: {
        const late = root.overdue.length
        if (late > 0)
            return Tr.t("%1 overdue").arg(late)
        const today = root.pendingOn(root.todayKey)
        if (today > 0)
            return Tr.t("%1 due today").arg(today)
        if (root.next)
            return `${root.next.text} · ${root.dueLabel(root.next.due)}`
        return root.pending > 0 ? Tr.t("nothing dated") : Tr.t("nothing to do")
    }

    // today, tomorrow, yesterday, a weekday within a week, else the date.
    function dueLabel(day: string): string {
        if (!day)
            return ""
        if (day === root.todayKey)
            return Tr.t("today")
        if (day === root.shifted(1))
            return Tr.t("tomorrow")
        if (day === root.shifted(-1))
            return Tr.t("yesterday")
        const date = root.dateOf(day)
        if (!date)
            return day
        const week = root.shifted(6)
        if (day > root.todayKey && day <= week)
            return Tr.date(date, "dddd")
        return Tr.date(date, date.getFullYear() === root.clock.date.getFullYear()
            ? "ddd d MMM" : "d MMM yyyy")
    }

    // ── PARSING DUE DAYS ────────────────────────────────────────────────────
    //
    // Accepted after `@`: today, tomorrow, a weekday (next occurrence, today
    // included), `+3`, `12/9`, `12 sep`, `sep 12` or a day key.
    readonly property var dayNames: [
        ["mon", "monday"],
        ["tue", "tuesday"],
        ["wed", "wednesday"],
        ["thu", "thursday"],
        ["fri", "friday"],
        ["sat", "saturday"],
        ["sun", "sunday"]
    ]

    readonly property var monthNames: [
        ["jan", "january"],
        ["feb", "february"],
        ["mar", "march"],
        ["apr", "april"],
        ["may"],
        ["jun", "june"],
        ["jul", "july"],
        ["aug", "august"],
        ["sep", "sept", "september"],
        ["oct", "october"],
        ["nov", "november"],
        ["dec", "december"]
    ]

    function monthIndex(word: string): int {
        return root.monthNames.findIndex(names => names.indexOf(word) >= 0)
    }

    // A day key for what was typed, or "" when it is not a day.
    function parseDue(text: string): string {
        const word = (text ?? "").trim().toLowerCase()
        if (word === "")
            return ""
        if (/^\d{4}-\d{2}-\d{2}$/.test(word))
            return root.dateOf(word) ? word : ""
        if (["today", "tod"].indexOf(word) >= 0)
            return root.todayKey
        if (["tomorrow", "tom"].indexOf(word) >= 0)
            return root.shifted(1)
        if (["next week", "nextweek"].indexOf(word) >= 0)
            return root.shifted(7)
        const plus = word.match(/^\+(\d{1,3})$/)
        if (plus)
            return root.shifted(Number(plus[1]))

        // A weekday: the next one, today included.
        const weekday = root.dayNames.findIndex(names => names.indexOf(word) >= 0)
        if (weekday >= 0) {
            const now = (root.clock.date.getDay() + 6) % 7
            return root.shifted((weekday - now + 7) % 7)
        }

        const year = root.clock.date.getFullYear()
        const build = (day, month, yearGiven) => {
            let y = yearGiven ?? year
            let date = new Date(y, month, day)
            if (date.getMonth() !== month || date.getDate() !== day)
                return ""
            // A day and a month with no year is the next one of those.
            if (yearGiven === undefined && root.dayKey(date) < root.todayKey)
                date = new Date(y + 1, month, day)
            return root.dayKey(date)
        }

        const slash = word.match(/^(\d{1,2})[\/.](\d{1,2})(?:[\/.](\d{2,4}))?$/)
        if (slash) {
            const y = slash[3] === undefined ? undefined
                : (slash[3].length === 2 ? 2000 + Number(slash[3]) : Number(slash[3]))
            return build(Number(slash[1]), Number(slash[2]) - 1, y)
        }

        const parts = word.split(/\s+/)
        if (parts.length === 2 || parts.length === 3) {
            const y = parts.length === 3 ? Number(parts[2]) : undefined
            if (parts.length === 3 && !Number.isFinite(y))
                return ""
            const a = Number(parts[0])
            const b = Number(parts[1])
            if (Number.isFinite(a) && root.monthIndex(parts[1]) >= 0)
                return build(a, root.monthIndex(parts[1]), y)
            if (Number.isFinite(b) && root.monthIndex(parts[0]) >= 0)
                return build(b, root.monthIndex(parts[0]), y)
        }
        return ""
    }

    // "Pay rent @fri" → text and due day. An `@` that does not parse as a
    // day stays in the text.
    function split(line: string): var {
        const text = (line ?? "").trim()
        const at = text.lastIndexOf("@")
        if (at > 0) {
            const due = root.parseDue(text.slice(at + 1))
            if (due !== "")
                return { text: text.slice(0, at).trim(), due: due }
        }
        return { text: text, due: "" }
    }

    // ── WRITING ─────────────────────────────────────────────────────────────

    signal added(string key)

    function newKey(): string {
        const stamp = Date.now().toString(36)
        let key = `task-${stamp}`
        for (let n = 2; root.entry(key); n++)
            key = `task-${stamp}-${n}`
        return key
    }

    function write(next: var): void {
        root.tasks = next
        root.saver.restart()
    }

    function lastRank(state: string): int {
        const column = root.inState(state)
        return column.length === 0 ? 0 : column[column.length - 1].rank + 1
    }

    function add(text: string, due = "", state = "todo", body = ""): string {
        const line = (text ?? "").trim()
        const key = root.newKey()
        const validState = root.states.some(item => item.id === state) ? state : "todo"
        const entry = {
            key: key,
            text: line,
            body: body ?? "",
            state: validState,
            due: due ?? "",
            rank: root.lastRank(state),
            created: Date.now(),
            finished: 0
        }
        root.write(root.tasks.concat([entry]))
        root.added(key)
        if (root.taskmasterConfigured && line !== "")
            root.enqueueTaskMaster("create", key, entry)
        return key
    }

    // A blank task opened for editing; discarded if left empty (`leave`).
    function create(fromBoard = false): string {
        const key = root.add("", "", "todo", "")
        root.opened = key
        root.direct = !fromBoard
        return key
    }

    function isEmpty(task: var): bool {
        return !task || (task.text ?? "").trim() === ""
    }

    function update(key: string, changes: var): void {
        const nextTasks = root.tasks.map(task =>
            task.key === key ? Object.assign({}, task, changes) : task)
        root.write(nextTasks)
        if (root.taskmasterConfigured) {
            const updated = nextTasks.find(task => task.key === key)
            if (updated && (updated.text ?? "").trim() !== "")
                root.scheduleTaskMasterEdit(updated)
        }
    }

    // To the bottom of the column; `finished` is set only for done.
    function setState(key: string, state: string): void {
        const task = root.entry(key)
        if (!task || !root.states.some(item => item.id === state) || task.state === state)
            return
        root.update(key, {
            state: state,
            rank: root.lastRank(state),
            finished: state === "done" ? Date.now() : 0
        })
    }

    // Re-ranks the whole column around the dropped task.
    function place(key: string, state: string, index: int): void {
        const task = root.entry(key)
        if (!task || !root.states.some(item => item.id === state))
            return
        const stateChanged = task.state !== state
        const column = root.inState(state).filter(other => other.key !== key)
        const at = Math.max(0, Math.min(column.length, index))
        column.splice(at, 0, task)
        const ranks = {}
        column.forEach((other, position) => { ranks[other.key] = position })
        const nextTasks = root.tasks.map(other => {
            if (ranks[other.key] === undefined)
                return other
            const next = Object.assign({}, other, { rank: ranks[other.key] })
            if (other.key === key && stateChanged) {
                next.state = state
                next.finished = state === "done" ? Date.now() : 0
            }
            return next
        })
        root.write(nextTasks)
        if (root.taskmasterConfigured && stateChanged && key.startsWith("taskmaster-")) {
            const updated = nextTasks.find(other => other.key === key)
            if (updated)
                root.enqueueTaskMaster("update", key, { state: updated.state })
        }
    }

    function setDue(key: string, due: string): void {
        root.update(key, { due: due ?? "" })
    }

    // Done, or back to the first column.
    function toggle(key: string): void {
        const task = root.entry(key)
        if (!task)
            return
        root.setState(key, task.state === "done" ? "todo" : "done")
    }

    function remove(key: string): void {
        const existing = root.entry(key)
        if (!existing)
            return
        delete root.pendingEdits[key]
        root.write(root.tasks.filter(task => task.key !== key))
        if (root.opened === key)
            root.opened = ""
        if (root.taskmasterConfigured && key.startsWith("taskmaster-"))
            root.enqueueTaskMaster("delete", key, {})
    }

    // ── PANEL ───────────────────────────────────────────────────────────────
    //
    // Declared so the lanes lay out at the island's final size.
    readonly property int panelWidth: 760
    readonly property int panelHeight: 520

    property string opened: ""

    // Opened from outside the board (the calendar): Escape then closes the
    // island instead of showing the board.
    property bool direct: false

    function open(key: string, fromBoard = false): void {
        root.opened = root.entry(key) ? key : ""
        root.direct = !fromBoard
    }

    // Back to the board, discarding a task that never got a line.
    function leave(): void {
        const task = root.entry(root.opened)
        root.opened = ""
        root.direct = false
        if (task && root.isEmpty(task))
            root.remove(task.key)
    }

    // ── STORAGE ─────────────────────────────────────────────────────────────

    readonly property Timer saver: Timer {
        interval: 120
        onTriggered: {
            state.tasks = root.tasks
            root.file.writeAdapter()
        }
    }

    readonly property FileView file: FileView {
        path: `${SettingsService.stateDirectory}/tasks.json`

        onLoaded: root.tasks = root.normalise(state.tasks)
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter()
        }

        JsonAdapter {
            id: state

            property var tasks: []
        }
    }

    // ── TASKMASTER SYNC ─────────────────────────────────────────────────────────

    function applyTaskMasterStatus(status: var): void {
        if (!status)
            return
        root.taskmasterAvailable = status.available === true
        root.taskmasterConfigured = status.configured === true
        root.taskmasterUrl = status.url ?? ""
        if (typeof status.error === "string" && status.error !== "")
            root.taskmasterError = status.error
    }

    function mergeTaskMasterTasks(remoteTasks: var): void {
        if (!Array.isArray(remoteTasks))
            return
        const existingByKey = {}
        const localOnly = []
        for (const task of root.tasks) {
            if (task.key && task.key.startsWith("taskmaster-"))
                existingByKey[task.key] = task
            else
                localOnly.push(task)
        }
        const mergedRemote = remoteTasks.map(remote => {
            const prev = existingByKey[remote.key]
            if (prev && prev.state === remote.state)
                return Object.assign({}, remote, { rank: prev.rank })
            return remote
        })
        root.write(localOnly.concat(mergedRemote))
    }

    function refreshTaskMaster(): void {
        if (!root.taskmasterStatusProcess.running)
            root.taskmasterStatusProcess.running = true
    }

    function configureTaskMaster(url: string): void {
        if (root.taskmasterBusy)
            return
        root.taskmasterBusy = true
        root.taskmasterError = ""
        root.taskmasterActionProcess.action = "configure"
        root.taskmasterActionProcess.environment = ({})
        root.taskmasterActionProcess.command = [root.taskmasterScript, "configure", url]
        root.taskmasterActionProcess.running = true
    }

    function syncTaskMaster(): void {
        if (root.taskmasterBusy || !root.taskmasterConfigured)
            return
        root.taskmasterBusy = true
        root.taskmasterError = ""
        root.taskmasterActionProcess.action = "fetch"
        root.taskmasterActionProcess.environment = ({})
        root.taskmasterActionProcess.command = [root.taskmasterScript, "fetch"]
        root.taskmasterActionProcess.running = true
    }

    function removeTaskMaster(): void {
        if (root.taskmasterBusy)
            return
        root.taskmasterBusy = true
        root.taskmasterError = ""
        root.taskmasterActionProcess.action = "remove"
        root.taskmasterActionProcess.environment = ({})
        root.taskmasterActionProcess.command = [root.taskmasterScript, "remove"]
        root.taskmasterActionProcess.running = true
    }

    property var pendingEdits: ({})
    property var pushQueue: []
    property var activePush: null

    function scheduleTaskMasterEdit(task: var): void {
        const key = task.key
        root.pendingEdits[key] = {
            op: key.startsWith("taskmaster-") ? "update" : "create",
            key: key,
            payload: {
                text: task.text ?? "",
                body: task.body ?? "",
                state: task.state ?? "todo",
                due: task.due ?? ""
            }
        }
        root.editDebounce.restart()
    }

    readonly property Timer editDebounce: Timer {
        interval: 600
        onTriggered: {
            const keys = Object.keys(root.pendingEdits)
            for (const key of keys) {
                const item = root.pendingEdits[key]
                delete root.pendingEdits[key]
                root.enqueueTaskMaster(item.op, item.key, item.payload)
            }
        }
    }

    function enqueueTaskMaster(op: string, key: string, payload: var): void {
        root.pushQueue = root.pushQueue.concat([{ op: op, key: key, payload: payload }])
        root.pumpTaskMasterQueue()
    }

    function pumpTaskMasterQueue(): void {
        if (root.taskmasterPushProcess.running || root.pushQueue.length === 0)
            return
        const next = root.pushQueue[0]
        root.pushQueue = root.pushQueue.slice(1)
        root.activePush = next
        if (next.op === "create") {
            root.taskmasterPushProcess.environment = ({ TASKMASTER_PAYLOAD: JSON.stringify(next.payload) })
            root.taskmasterPushProcess.command = [root.taskmasterScript, "create"]
        } else if (next.op === "update") {
            const uid = next.key.replace(/^taskmaster-/, "")
            root.taskmasterPushProcess.environment = ({ TASKMASTER_PAYLOAD: JSON.stringify(next.payload) })
            root.taskmasterPushProcess.command = [root.taskmasterScript, "update", uid]
        } else if (next.op === "delete") {
            const uid = next.key.replace(/^taskmaster-/, "")
            root.taskmasterPushProcess.environment = ({})
            root.taskmasterPushProcess.command = [root.taskmasterScript, "delete", uid]
        } else {
            root.activePush = null
            root.pumpTaskMasterQueue()
            return
        }
        root.taskmasterPushProcess.running = true
    }

    readonly property Process taskmasterStatusProcess: Process {
        command: [root.taskmasterScript, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                let status = null
                try {
                    status = JSON.parse(text)
                } catch (error) {
                    return
                }
                root.applyTaskMasterStatus(status)
                if (root.taskmasterConfigured)
                    root.syncTaskMaster()
            }
        }
    }

    readonly property Process taskmasterActionProcess: Process {
        property string action: ""
        onExited: {
            root.taskmasterBusy = false
            root.taskmasterActionProcess.environment = ({})
        }
        stdout: StdioCollector {
            onStreamFinished: {
                let answer = null
                try {
                    answer = JSON.parse(text)
                } catch (error) {
                    root.taskmasterError = Tr.t("Invalid response from TaskMaster helper")
                    return
                }
                root.taskmasterError = answer.ok ? "" : (answer.error ?? Tr.t("TaskMaster action failed"))
                if (answer.status)
                    root.applyTaskMasterStatus(answer.status)
                if (answer.ok && Array.isArray(answer.tasks))
                    root.mergeTaskMasterTasks(answer.tasks)
            }
        }
    }

    readonly property Process taskmasterPushProcess: Process {
        onExited: {
            root.taskmasterPushProcess.environment = ({})
            root.activePush = null
            root.pumpTaskMasterQueue()
        }
        stdout: StdioCollector {
            onStreamFinished: {
                let answer = null
                try {
                    answer = JSON.parse(text)
                } catch (error) {
                    return
                }
                if (!answer.ok) {
                    root.taskmasterError = answer.error ?? Tr.t("Failed to sync task to TaskMaster")
                    return
                }
                root.taskmasterError = ""
                const push = root.activePush
                if (push && push.op === "create" && answer.task && answer.task.key) {
                    const remote = answer.task
                    root.write(root.tasks.map(task =>
                        task.key === push.key
                            ? Object.assign({}, remote, { rank: task.rank })
                            : task
                    ))
                    if (root.opened === push.key)
                        root.opened = remote.key
                }
            }
        }
    }

    readonly property Timer taskmasterPoll: Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: root.taskmasterConfigured
        onTriggered: root.syncTaskMaster()
    }
}
