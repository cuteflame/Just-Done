import SwiftUI
import AppKit
import Combine
import Foundation

// MARK: - Todo

enum TaskStatus: String, Codable {
    case active, todo, done
}

struct TodoTask: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var project: String
    var memo: String
    var status: TaskStatus
    var createdAt: Date
    var startedAt: Date?
    var completedAt: Date?
    var isMIT: Bool
    var dueDate: Date?
    var duration: TimeInterval?
    var tags: [String]
    var accumulated: TimeInterval   // total time spent across all sessions

    init(id: UUID = UUID(), title: String, project: String, memo: String = "",
         status: TaskStatus = .todo, createdAt: Date = Date(),
         startedAt: Date? = nil, completedAt: Date? = nil,
         isMIT: Bool = false, dueDate: Date? = nil, duration: TimeInterval? = nil,
         tags: [String] = [], accumulated: TimeInterval = 0) {
        self.id = id; self.title = title; self.project = project; self.memo = memo
        self.status = status; self.createdAt = createdAt; self.startedAt = startedAt
        self.completedAt = completedAt; self.isMIT = isMIT; self.dueDate = dueDate
        self.duration = duration; self.tags = tags; self.accumulated = accumulated
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        project = try c.decode(String.self, forKey: .project)
        memo = try c.decodeIfPresent(String.self, forKey: .memo) ?? ""
        status = try c.decodeIfPresent(TaskStatus.self, forKey: .status) ?? .todo
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        startedAt = try c.decodeIfPresent(Date.self, forKey: .startedAt)
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
        isMIT = try c.decodeIfPresent(Bool.self, forKey: .isMIT) ?? false
        dueDate = try c.decodeIfPresent(Date.self, forKey: .dueDate)
        duration = try c.decodeIfPresent(TimeInterval.self, forKey: .duration)
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        accumulated = try c.decodeIfPresent(TimeInterval.self, forKey: .accumulated) ?? 0
    }

    /// Total elapsed at a given moment (accumulated + current open session).
    func elapsed(now: Date) -> TimeInterval {
        var total = accumulated
        if let s = startedAt { total += max(0, now.timeIntervalSince(s)) }
        return total
    }

    var recordKey: String {
        switch status { case .done: return "完成"; case .active: return "进行中"; case .todo: return "创建" }
    }
    var recordTime: String {
        let d = status == .done ? (completedAt ?? createdAt) : (status == .active ? (startedAt ?? createdAt) : createdAt)
        return Fmt.time.string(from: d)
    }
    var recordLine: String { "\(recordKey) · \(recordTime)" }
    /// A todo is pinned when it carries the MIT label (either the flag or the tag).
    var isPinnedMIT: Bool { isMIT || tags.contains("MIT") }
    var durationText: String {
        let s = Int(duration ?? 0)
        if s < 60 { return "不足 1 分钟" }
        let h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? "\(h)小时\(String(format: "%02d", m))分" : "\(m) 分钟"
    }
}

// MARK: - Project (definition; progress computed from its tasks)

struct Project: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var memo: String
    var isArchived: Bool

    init(id: UUID = UUID(), name: String, memo: String = "", isArchived: Bool = false) {
        self.id = id; self.name = name; self.memo = memo; self.isArchived = isArchived
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        memo = try c.decodeIfPresent(String.self, forKey: .memo) ?? ""
        isArchived = try c.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
    }
}

// MARK: - Idea (tags classify, solved state)

struct IdeaEntry: Identifiable, Codable, Hashable {
    var id: UUID
    var date: Date
    var title: String
    var content: String
    var tags: [String]
    var isSolved: Bool
    var editedAt: Date?

    init(id: UUID = UUID(), date: Date, title: String, content: String,
         tags: [String] = [], isSolved: Bool = false, editedAt: Date? = nil) {
        self.id = id; self.date = date; self.title = title
        self.content = content; self.tags = tags; self.isSolved = isSolved
        self.editedAt = editedAt
    }
    /// The time to display (edit time takes precedence over creation time).
    var displayTime: Date { editedAt ?? date }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        date = try c.decode(Date.self, forKey: .date)
        title = try c.decode(String.self, forKey: .title)
        content = try c.decode(String.self, forKey: .content)
        let tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        let extras = try decoder.container(keyedBy: ExtraKeys.self)
        let mood = try extras.decodeIfPresent(String.self, forKey: .mood)
        self.tags = tags.isEmpty ? (mood.map { [$0] } ?? []) : tags
        isSolved = try c.decodeIfPresent(Bool.self, forKey: .isSolved) ?? false
        editedAt = try c.decodeIfPresent(Date.self, forKey: .editedAt)
    }
    private enum ExtraKeys: String, CodingKey { case mood }
}

// MARK: - Week / history

struct DayBar: Identifiable, Codable {
    var id: UUID
    var label: String
    var count: Int
    var muted: Bool
    var today: Bool
    init(id: UUID = UUID(), label: String, count: Int, muted: Bool = false, today: Bool = false) {
        self.id = id; self.label = label; self.count = count; self.muted = muted; self.today = today
    }
}

struct WeekData: Codable {
    var doneRate: Int
    var planned: Int
    var days: [DayBar]
    var summary: String
    var history: [WeeklyRecord]

    init(doneRate: Int, planned: Int, days: [DayBar], summary: String, history: [WeeklyRecord]) {
        self.doneRate = doneRate; self.planned = planned; self.days = days
        self.summary = summary; self.history = history
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        doneRate = try c.decode(Int.self, forKey: .doneRate)
        planned = try c.decode(Int.self, forKey: .planned)
        days = try c.decode([DayBar].self, forKey: .days)
        summary = try c.decode(String.self, forKey: .summary)
        history = try c.decodeIfPresent([WeeklyRecord].self, forKey: .history) ?? []
    }
}

struct WeeklyRecord: Identifiable, Codable {
    var id: UUID
    var label: String
    var done: Int
    var planned: Int
    var doneRate: Int
    init(id: UUID = UUID(), label: String, done: Int, planned: Int) {
        self.id = id; self.label = label; self.done = done; self.planned = planned
        self.doneRate = planned > 0 ? Int((Double(done) / Double(planned) * 100).rounded()) : 0
    }
}

// MARK: - Daily archive (end-of-day)

struct DailyArchive: Identifiable, Codable {
    var id: UUID
    var date: Date
    var doneTasks: [TodoTask]
    var ideas: [IdeaEntry]
    var doneCount: Int
    var plannedCount: Int

    init(id: UUID = UUID(), date: Date, doneTasks: [TodoTask], ideas: [IdeaEntry],
         doneCount: Int, plannedCount: Int) {
        self.id = id; self.date = date; self.doneTasks = doneTasks; self.ideas = ideas
        self.doneCount = doneCount; self.plannedCount = plannedCount
    }
    var doneRate: Int { plannedCount > 0 ? Int((Double(doneCount) / Double(plannedCount) * 100).rounded()) : 0 }
    var ideaCount: Int { ideas.count }
    var label: String { Fmt.day.string(from: date) }
}

// MARK: - Formatting

enum Fmt {
    static let zh = Locale(identifier: "zh_CN")
    static let day: DateFormatter = { let f = DateFormatter(); f.locale = zh; f.dateFormat = "M月d日 EEEE"; return f }()
    static let dayShort: DateFormatter = { let f = DateFormatter(); f.locale = zh; f.dateFormat = "M月d日"; return f }()
    static let time: DateFormatter = { let f = DateFormatter(); f.locale = zh; f.dateFormat = "HH:mm"; return f }()
}

enum Sfx {
    static let create = "Pop"; static let complete = "Tink"; static let back = "Pop"
    static func play(_ name: String) { NSSound(named: name)?.play() }
}

// MARK: - Store

@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var userName: String
    @Published var tasks: [TodoTask]
    @Published var projects: [Project]
    @Published var ideas: [IdeaEntry]
    @Published var week: WeekData
    @Published var archives: [DailyArchive]
    @Published var lastArchiveDate: Date?

    @Published var showAddSheet = false
    @Published var toastMessage: String?
    @Published var composerFocusToken = 0

    let fileURL: URL
    private var toastTask: Task<Void, Never>?

    init() {
        let fm = FileManager.default
        let dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TodoList", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("state.json")

        if let data = try? Data(contentsOf: fileURL),
           let dec = try? JSONDecoder().decode(Snapshot.self, from: data) {
            userName = dec.userName; tasks = dec.tasks
            projects = Self.dedupe(dec.projects)
            ideas = dec.ideas; week = dec.week; archives = dec.archives
            lastArchiveDate = dec.lastArchiveDate
        } else {
            let s = Snapshot.sample
            userName = s.userName; tasks = s.tasks; projects = s.projects
            ideas = s.ideas; week = s.week; archives = s.archives
            lastArchiveDate = s.lastArchiveDate
        }
    }

    func persist() {
        let snap = Snapshot(userName: userName, tasks: tasks, projects: projects,
                            ideas: ideas, week: week, archives: archives,
                            lastArchiveDate: lastArchiveDate)
        if let data = try? JSONEncoder().encode(snap) { try? data.write(to: fileURL, options: .atomic) }
    }

    // ---- derived ----
    var doneCount: Int { tasks.filter { $0.status == .done }.count }
    var openTodayCount: Int { tasksForToday.filter { $0.status != .done }.count }
    var checkInDays: Int { archives.count + (doneCount > 0 ? 1 : 0) }

    /// The task currently in progress (for the menu-bar status item).
    var currentActiveTask: TodoTask? {
        tasks.filter { $0.status == .active }
             .sorted { ($0.startedAt ?? .distantPast) > ($1.startedAt ?? .distantPast) }
             .first
    }

    /// Last 7 days (oldest → newest), each with the number of completed tasks.
    var last7Days: [(label: String, count: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            let count = tasks.filter { t in
                guard let c = t.completedAt else { return false }
                return cal.isDate(c, inSameDayAs: day)
            }.count
            return (Fmt.dayShort.string(from: day), count)
        }
    }

    /// Weekly review: group archives by ISO week, with a summary + trend.
    struct WeekReview: Identifiable {
        var id: String
        var label: String
        var done: Int
        var ideas: Int
        var trend: Int   // +1 up vs previous week, -1 down, 0 same/n/a
    }
    var weeklyReviews: [WeekReview] {
        let cal = Calendar.current
        var groups: [String: (start: Date, done: Int, ideas: Int)] = [:]
        var order: [String] = []
        for a in archives {
            let c = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: a.date)
            let key = "\(c.yearForWeekOfYear ?? 0)-\(c.weekOfYear ?? 0)"
            if groups[key] == nil { order.append(key); groups[key] = (a.date, 0, 0) }
            groups[key]?.done += a.doneCount
            groups[key]?.ideas += a.ideaCount
        }
        let keys = order.reversed()
        var result: [WeekReview] = []
        var prevDone: Int?
        for key in keys {
            guard let g = groups[key] else { continue }
            let trend: Int
            if let p = prevDone { trend = g.done == p ? 0 : (g.done > p ? 1 : -1) }
            else { trend = 0 }
            let monday = cal.date(byAdding: .day, value: -((cal.component(.weekday, from: g.start) + 5) % 7), to: cal.startOfDay(for: g.start)) ?? g.start
            result.append(WeekReview(id: key, label: Fmt.dayShort.string(from: monday),
                                     done: g.done, ideas: g.ideas, trend: trend))
            prevDone = g.done
        }
        return result
    }
    static func format(_ t: TimeInterval) -> String {
        let s = Int(t); let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%02d:%02d", m, sec)
    }

    /// The current week as 7 days (周一…周日) with per-day completion counts.
    var weekDays: [DayBar] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekday = cal.component(.weekday, from: today)      // 1=Sun … 7=Sat
        let sinceMonday = (weekday + 5) % 7                     // 0=Mon
        let monday = cal.date(byAdding: .day, value: -sinceMonday, to: today) ?? today
        let labels = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
        return (0..<7).map { i in
            let day = cal.date(byAdding: .day, value: i, to: monday) ?? today
            let count = tasks.filter { t in
                guard let c = t.completedAt else { return false }
                return cal.isDate(c, inSameDayAs: day)
            }.count
            return DayBar(label: labels[i], count: count,
                          muted: day > today, today: cal.isDateInToday(day))
        }
    }
    var mitTasks: [TodoTask] {
        tasks.filter { $0.isMIT }.sorted { ($0.status == .done ? 1 : 0) < ($1.status == .done ? 1 : 0) }
    }
    /// Tasks that belong on *Today*: those without a due date or due today.
    var tasksForToday: [TodoTask] {
        tasks.filter { t in
            guard let d = t.dueDate else { return true }
            return Calendar.current.isDateInToday(d)
        }
    }
    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h { case 5..<12: return "早上好"; case 12..<18: return "下午好"; default: return "晚上好" }
    }
    var greetingDetail: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h { case 5..<12: return "新的一天，从记录一件重要的事开始 ☀️"; case 12..<18: return "下午正是推进的好时候，挑一件推进它 🌤"; default: return "晚上好，回顾一下今天的进度 ✨" }
    }
    var uniqueProjects: [String] {
        var seen = Set<String>(); return projects.map { $0.name }.filter { seen.insert($0).inserted }
    }
    func tasks(forProject name: String) -> [TodoTask] { tasks.filter { $0.project == name } }
    func projectMemo(_ name: String) -> String { projects.first(where: { $0.name == name })?.memo ?? "" }

    var allTags: [String] {
        var s = Set<String>(); for i in ideas { for t in i.tags { s.insert(t) } }; return Array(s)
    }

    // ---- todo ops ----
    func addTodo(title: String, project: String, memo: String = "", isMIT: Bool = false,
                 dueDate: Date? = nil, tags: [String] = []) {
        // New tasks go to the top of the list.
        tasks.insert(TodoTask(title: title, project: project, memo: memo, status: .todo,
                              createdAt: Date(), isMIT: isMIT, dueDate: dueDate, tags: tags), at: 0)
        persist(); Sfx.play(Sfx.create)
    }
    func updateTask(_ task: TodoTask, title: String, memo: String) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let t = title.trimmingCharacters(in: .whitespaces)
        if !t.isEmpty { tasks[i].title = t }
        tasks[i].memo = memo
        persist()
    }
    func toggleComplete(_ task: TodoTask) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        if tasks[i].status == .done {
            // uncomplete → resume (keep accumulated), start a fresh session
            tasks[i].status = .active; tasks[i].completedAt = nil; tasks[i].duration = nil; tasks[i].startedAt = Date()
            Sfx.play(Sfx.back)
        } else {
            let now = Date(); tasks[i].status = .done; tasks[i].completedAt = now
            if let s = tasks[i].startedAt { tasks[i].accumulated += now.timeIntervalSince(s); tasks[i].startedAt = nil }
            tasks[i].duration = tasks[i].accumulated
            Sfx.play(Sfx.complete)
        }
        persist()
    }

    /// Start → begin/continue a session; Interrupt (pause) → accumulate & stop.
    func toggleStart(_ task: TodoTask) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let now = Date()
        if tasks[i].status == .todo {
            tasks[i].status = .active
            if tasks[i].startedAt == nil { tasks[i].startedAt = now }
        } else if tasks[i].status == .active {
            // interrupt / end session → accumulate the elapsed segment, keep total
            if let s = tasks[i].startedAt { tasks[i].accumulated += now.timeIntervalSince(s) }
            tasks[i].startedAt = nil
            tasks[i].status = .todo
        }
        persist()
    }
    func setTaskDate(_ task: TodoTask, _ date: Date?) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[i].dueDate = date; persist()
    }
    func deleteTask(_ task: TodoTask) {
        tasks.removeAll { $0.id == task.id }; persist()
    }
    func togglePin(_ task: TodoTask) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let pin = !tasks[i].isPinnedMIT
        tasks[i].isMIT = pin
        if pin {
            if !tasks[i].tags.contains("MIT") { tasks[i].tags.append("MIT") }
        } else {
            tasks[i].tags.removeAll { $0 == "MIT" }
        }
        persist()
    }

    // ---- project ops ----
    func addProject(name: String, memo: String = "") {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, !uniqueProjects.contains(n) else { return }
        projects.append(Project(name: n, memo: memo)); persist()
    }

    var activeProjects: [Project] { projects.filter { !$0.isArchived } }
    var archivedProjects: [Project] { projects.filter { $0.isArchived } }

    func archiveProject(_ p: Project) {
        guard let i = projects.firstIndex(where: { $0.id == p.id }) else { return }
        projects[i].isArchived = true; persist(); showToast("项目已归档")
    }
    func unarchiveProject(_ p: Project) {
        guard let i = projects.firstIndex(where: { $0.id == p.id }) else { return }
        projects[i].isArchived = false; persist(); showToast("已恢复")
    }
    func deleteProject(_ p: Project) {
        projects.removeAll { $0.id == p.id }
        tasks.removeAll { $0.project == p.name }
        persist(); showToast("项目已删除")
    }

    static func dedupe(_ list: [Project]) -> [Project] {
        var seen = Set<String>()
        return list.filter { seen.insert($0.name).inserted }
    }

    // ---- idea ops ----
    func addIdea(title: String, content: String, tags: [String]) {
        let e = IdeaEntry(date: Date(), title: title, content: content, tags: tags)
        ideas.insert(e, at: 0); persist(); Sfx.play(Sfx.create)
    }
    func toggleIdeaSolved(_ idea: IdeaEntry) {
        guard let i = ideas.firstIndex(where: { $0.id == idea.id }) else { return }
        ideas[i].isSolved.toggle(); persist()
    }
    func deleteIdea(_ idea: IdeaEntry) {
        ideas.removeAll { $0.id == idea.id }; persist()
    }
    func editIdea(_ idea: IdeaEntry, title: String, content: String, tags: [String]) {
        guard let i = ideas.firstIndex(where: { $0.id == idea.id }) else { return }
        ideas[i].title = title
        ideas[i].content = content
        ideas[i].tags = tags
        ideas[i].editedAt = Date()   // record the new edit time
        persist(); Sfx.play(Sfx.create)
    }
    func convertIdeaToTodo(_ idea: IdeaEntry) {
        let title = idea.title.isEmpty ? idea.content : idea.title
        addTodo(title: title, project: uniqueProjects.first ?? "其他",
                memo: idea.title.isEmpty ? "" : idea.content, tags: idea.tags)
        guard let i = ideas.firstIndex(where: { $0.id == idea.id }) else { return }
        ideas.remove(at: i); persist(); Sfx.play(Sfx.create)
    }
    func ideaSections(filter tag: String?) -> [(day: String, entries: [IdeaEntry])] {
        var order: [String] = []; var groups: [String: [IdeaEntry]] = [:]
        for e in ideas {
            if let tag, !e.tags.contains(tag) { continue }
            let key = Fmt.day.string(from: e.date)
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(e)
        }
        var r: [(String, [IdeaEntry])] = []
        for k in order { r.append((k, (groups[k] ?? []).sorted { $0.date > $1.date })) }
        return r
    }

    // ---- archive ----
    /// Archive a specific day's completed tasks + that day's ideas, into Week.
    @discardableResult
    func archive(day: Date) -> Bool {
        let done = tasks.filter { $0.status == .done }
        let dayIdeas = ideas.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
        guard !done.isEmpty || !dayIdeas.isEmpty else { return false }

        if let idx = archives.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: day) }) {
            var existing = archives[idx]
            existing.doneTasks.append(contentsOf: done)
            existing.ideas.append(contentsOf: dayIdeas)
            existing.doneCount = existing.doneTasks.count
            existing.plannedCount = max(existing.plannedCount, tasks.count)
            archives[idx] = existing
        } else {
            archives.insert(DailyArchive(date: day, doneTasks: done, ideas: dayIdeas,
                                         doneCount: done.count, plannedCount: tasks.count), at: 0)
        }
        tasks.removeAll { $0.status == .done }
        return true
    }

    /// Manual "归档今天" — archives today's finished work.
    func archiveToday() {
        let ok = archive(day: Date())
        lastArchiveDate = Date()
        persist()
        showToast(ok ? "已归档今天 · 可在 Week 查看" : "今天还没有可归档的内容")
        // Ideas stay on the Ideas timeline; they are only *summarized* into Week.
    }

    /// Auto-archive at/after 2:00 AM: when the app is opened in the morning
    /// (or the scheduled timer fires), the previous day is archived so Today
    /// starts clean.
    func autoArchiveCheck() {
        guard Calendar.current.component(.hour, from: Date()) >= 2 else {
            if lastArchiveDate == nil { lastArchiveDate = Date(); persist() }
            return
        }
        if let last = lastArchiveDate {
            guard !Calendar.current.isDateInToday(last) else { return }   // already archived today
        } else {
            lastArchiveDate = Date(); persist(); return                   // first launch: no auto archive
        }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let ok = archive(day: yesterday)
        lastArchiveDate = Date()
        persist()
        if ok { showToast("已自动归档前一天 · Today 已清空") }
    }

    func showToast(_ message: String) {
        toastTask?.cancel(); toastMessage = message
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000); toastMessage = nil
        }
    }
}

// MARK: - Snapshot

struct Snapshot: Codable {
    var userName: String
    var tasks: [TodoTask]
    var projects: [Project]
    var ideas: [IdeaEntry]
    var week: WeekData
    var archives: [DailyArchive]
    var lastArchiveDate: Date?

    init(userName: String, tasks: [TodoTask], projects: [Project], ideas: [IdeaEntry],
         week: WeekData, archives: [DailyArchive], lastArchiveDate: Date? = nil) {
        self.userName = userName; self.tasks = tasks; self.projects = projects
        self.ideas = ideas; self.week = week; self.archives = archives
        self.lastArchiveDate = lastArchiveDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        userName = try c.decode(String.self, forKey: .userName)
        tasks = try c.decode([TodoTask].self, forKey: .tasks)
        projects = try c.decode([Project].self, forKey: .projects)
        ideas = try c.decode([IdeaEntry].self, forKey: .ideas)
        week = try c.decode(WeekData.self, forKey: .week)
        archives = try c.decodeIfPresent([DailyArchive].self, forKey: .archives) ?? []
        lastArchiveDate = try c.decodeIfPresent(Date.self, forKey: .lastArchiveDate)
    }

    static func _d(_ daysAgo: Int, _ h: Int, _ m: Int) -> Date {
        let cal = Calendar.current
        let day = cal.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
        return cal.date(bySettingHour: h, minute: m, second: 0, of: day) ?? day
    }

    // Fresh/blank starting state — no seeded tasks, projects, ideas or archives.
    static let sample = Snapshot(
        userName: "Zeeko",
        tasks: [],
        projects: [],
        ideas: [],
        week: WeekData(doneRate: 0, planned: 0,
                       days: [DayBar(label: "周六", count: 0, muted: true), DayBar(label: "周一", count: 0),
                              DayBar(label: "周二", count: 0), DayBar(label: "周三", count: 0),
                              DayBar(label: "周四", count: 0), DayBar(label: "周五", count: 0, today: true)],
                       summary: "本周还没有记录",
                       history: []),
        archives: []
    )
}

// NOTE: Snapshot uses synthesized Codable; `archives` is new but the old saved
// state is decoded via tolerant `TodoTask`/`IdeaEntry`/`WeekData` init(from:),
// and `archives` defaults below when the key is absent.
