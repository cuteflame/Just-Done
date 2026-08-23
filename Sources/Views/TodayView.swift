import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 2) {
                header

                if let active = store.currentActiveTask {
                    ActiveTaskBanner(task: active)
                        .padding(.bottom, 8)
                }

                QuickAddTodoView()
                    .padding(.vertical, 10)

                SectionLabel(text: "进行中")
                rows(for: .active, empty: "进行中的任务会显示在这里")
                SectionLabel(text: "未开始")
                rows(for: .todo, empty: "暂无待办")
                SectionLabel(text: "已完成")
                rows(for: .done, empty: "完成的任务会移动到这里")
            }
            .padding(.horizontal, 24)
            .padding(.top, 2)
            .padding(.bottom, 84)
        }
        .background(Palette.background)
    }

    // Minimal header — no slogan; only the archive action (right-aligned).
    private var header: some View {
        HStack {
            Spacer()
            Button { store.archiveToday() } label: {
                HStack(spacing: 5) {
                    Image(systemName: "archivebox").font(.system(size: 11))
                    Text("归档今天").font(Type.sub(.medium))
                }
                .foregroundColor(Palette.ink2)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(Palette.surface)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Palette.hairline.opacity(0.5)))
            }
            .buttonStyle(.plain)
            .help("结束今天：归档已完成内容，可在 Week 查看")
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.top, 12)
        .padding(.bottom, 2)
    }

    @ViewBuilder
    private func rows(for status: TaskStatus, empty: String) -> some View {
        // MIT-tagged todos pin to the top of their section.
        let items = store.tasksForToday.filter { $0.status == status }
        let ordered = items.sorted { ($0.isPinnedMIT ? 0 : 1) < ($1.isPinnedMIT ? 0 : 1) }
        if ordered.isEmpty {
            Text(empty)
                .font(Type.sub())
                .foregroundColor(Palette.muted2)
                .padding(.horizontal, 4).padding(.vertical, 6)
        } else {
            ForEach(ordered) { task in
                TaskRow(task: task)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)),
                                            removal: .opacity.combined(with: .move(edge: .top))))
            }
        }
    }
}

// MARK: - Active task banner (mascot + live time)

struct ActiveTaskBanner: View {
    let task: TodoTask
    @EnvironmentObject private var store: Store

    var body: some View {
        HStack(spacing: 12) {
            MascotView(size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text("小飞侠正在全力完成")
                    .font(Type.caption()).foregroundColor(Palette.muted)
                Text(task.title)
                    .font(Type.sub(.semibold)).foregroundColor(Palette.ink)
                    .lineLimit(1).truncationMode(.tail)
            }
            Spacer()
            ElapsedText(task: task)
            Button { withAnimation(.easeOut(duration: 0.15)) { store.toggleStart(task) } } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Palette.accent).clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .help("中断计时")
        }
        .padding(10)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Task row (with live timer + duration)

struct TaskRow: View {
    let task: TodoTask
    @EnvironmentObject private var store: Store
    @State private var hovering = false
    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) { store.toggleComplete(task) }
            } label: {
                CheckCircle(status: task.status).padding(3)
            }
            .buttonStyle(.plain).contentShape(Rectangle())

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if task.isPinnedMIT { Image(systemName: "star.fill").font(.system(size: 10)).foregroundColor(Palette.accent) }
                    Text(task.title)
                        .font(Type.card(.medium))
                        .foregroundColor(task.status == .done ? Palette.muted : Palette.ink)
                        .strikethrough(task.status == .done, color: Palette.muted2)
                        .lineLimit(2).truncationMode(.tail)
                        .fixedSize(horizontal: false, vertical: true)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: task.status)
                    if let d = task.dueDate, !Calendar.current.isDateInToday(d) {
                        Text(Fmt.dayShort.string(from: d))
                            .font(Type.caption(.medium)).foregroundColor(Palette.accent)
                    }
                }

                if !task.memo.isEmpty {
                    Text(task.memo)
                        .font(Type.sub())
                        .foregroundColor(Palette.muted)
                        .lineLimit(2).truncationMode(.tail)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !task.tags.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(task.tags, id: \.self) { t in
                            Text("#\(t)")
                                .font(Type.caption())
                                .foregroundColor(Palette.accent)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Palette.accentSoft.opacity(0.4)).clipShape(Capsule())
                        }
                    }
                }

                HStack(spacing: 8) {
                    recordLine
                    if task.status == .active { ElapsedText(task: task) }
                }
            }

            Spacer(minLength: 8)

            HStack(alignment: .top, spacing: 6) {
                if task.status != .done {
                    StartControl(task: task).padding(.top, 2)
                }
                if hovering {
                    RowAction(icon: "pencil", color: Palette.accent, help: "编辑标题/备注") {
                        showEdit = true
                    }
                    RowAction(icon: task.isPinnedMIT ? "star.fill" : "star",
                              color: task.isPinnedMIT ? Palette.accent : Palette.muted2,
                              help: task.isPinnedMIT ? "取消置顶" : "置顶 MIT") {
                        withAnimation(.easeOut(duration: 0.15)) { store.togglePin(task) }
                    }
                    RowAction(icon: "trash", color: Palette.red, help: "删除") {
                        if task.status == .done { showDeleteConfirm = true }
                        else { store.deleteTask(task) }
                    }
                }
            }
            .transition(.opacity)
        }
        .padding(.horizontal, 6).padding(.vertical, 9)
        .background(Palette.background)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .popover(isPresented: $showEdit, arrowEdge: .bottom) {
            TaskEditEditor(task: task)
        }
        .alert("删除已完成的任务？", isPresented: $showDeleteConfirm) {
            Button("删除", role: .destructive) { store.deleteTask(task) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("“\(task.title)”已是完成状态，删除后将无法恢复。")
        }
    }

    private var recordLine: some View {
        HStack(spacing: 4) {
            Text(task.recordKey)
                .font(Type.caption(.medium)).foregroundColor(recordColor)
            Text(task.recordTime)
                .font(Type.caption()).foregroundColor(Palette.muted)
            if task.status == .done, task.duration != nil {
                Text("耗时 \(task.durationText)")
                    .font(Type.caption()).foregroundColor(Palette.green)
            } else if task.status == .todo, task.accumulated > 0 {
                Text("已投入 \(Store.format(task.accumulated))")
                    .font(Type.caption()).foregroundColor(Palette.muted2)
            }
        }
    }

    private var recordColor: Color {
        switch task.status {
        case .done: return Palette.green
        case .active: return Palette.accent
        case .todo: return Palette.muted2
        }
    }
}

// MARK: - Task edit editor (title + 备注)

struct TaskEditEditor: View {
    let task: TodoTask
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var memo: String

    init(task: TodoTask) {
        self.task = task
        _title = State(initialValue: task.title)
        _memo = State(initialValue: task.memo)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("标题", text: $title)
                .textFieldStyle(.plain)
                .font(Type.card(.medium)).foregroundColor(Palette.ink)
            TextField("备注", text: $memo, axis: .vertical)
                .textFieldStyle(.plain)
                .font(Type.body()).foregroundColor(Palette.ink2)
                .lineLimit(3)
                .frame(minHeight: 40, alignment: .topLeading)
            HStack {
                Spacer()
                Button("取消") {} .buttonStyle(.plain).font(Type.sub()).foregroundColor(Palette.muted)
                Button("保存") {
                    store.updateTask(task, title: title, memo: memo)
                    store.showToast("已更新")
                    dismiss()
                }
                .buttonStyle(.plain).font(Type.sub(.semibold)).foregroundColor(.white)
                .padding(.horizontal, 16).padding(.vertical, 7)
                .background(Palette.accent).clipShape(Capsule())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(width: 300)
        .background(Palette.surface)
    }
}

// MARK: - Live elapsed timer (accumulated + current session)

struct ElapsedText: View {
    let task: TodoTask
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(Store.format(task.elapsed(now: context.date)))
                .font(Type.caption(.medium)).monospacedDigit().foregroundColor(Palette.accent)
        }
    }
}
