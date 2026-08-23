import SwiftUI

struct IdeaView: View {
    @EnvironmentObject private var store: Store
    @State private var selectedTag: String?
    @State private var expandedDays: Set<String> = [Fmt.day.string(from: Date())]
    @State private var composerExpanded = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Ideas")
                    .font(Type.screen()).foregroundColor(Palette.ink)
                    .padding(.top, 14)

                QuickAddIdeaView(expanded: $composerExpanded)

                if !store.allTags.isEmpty {
                    tagFilter
                }

                let sections = store.ideaSections(filter: selectedTag)
                ForEach(sections, id: \.day) { section in
                    IdeaDaySection(day: section.day, entries: section.entries,
                                   isOpen: expandedDays.contains(section.day),
                                   onToggle: { toggle(section.day) })
                }

                Spacer(minLength: 84)
            }
            .padding(.horizontal, 24)
        }
        .background(Palette.background)
        // Click blank space to collapse the expanded idea composer.
        .contentShape(Rectangle())
        .onTapGesture {
            if composerExpanded { withAnimation(.easeOut(duration: 0.15)) { composerExpanded = false } }
        }
    }

    private func toggle(_ day: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            if expandedDays.contains(day) { expandedDays.remove(day) }
            else { expandedDays.insert(day) }
        }
    }

    private var tagFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterChip(nil, "全部")
                ForEach(store.allTags, id: \.self) { tag in
                    filterChip(tag, "#\(tag)")
                }
            }
        }
        .padding(.top, 4)
    }

    private func filterChip(_ tag: String?, _ label: String) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.15)) { selectedTag = tag }
        } label: {
            Text(label)
                .font(Type.sub(selectedTag == tag ? .semibold : .medium))
                .foregroundColor(selectedTag == tag ? .white : Palette.ink2)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(selectedTag == tag ? Palette.accent : Palette.surface)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Palette.hairline.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Collapsible day section

struct IdeaDaySection: View {
    let day: String
    let entries: [IdeaEntry]
    let isOpen: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: onToggle) {
                HStack {
                    Text(day)
                        .font(Type.sub(.semibold)).tracking(0.3)
                        .foregroundColor(Palette.ink2)
                    Text("\(entries.count)")
                        .font(Type.caption(.medium))
                        .foregroundColor(Palette.muted2)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Palette.track).clipShape(Capsule())
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Palette.muted2)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 8).padding(.bottom, 2)

            if isOpen {
                ForEach(entries) { entry in
                    IdeaSlice(entry: entry)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

// MARK: - Inline idea composer (faint box → expands; save stays an Idea)

struct QuickAddIdeaView: View {
    @EnvironmentObject private var store: Store
    @FocusState private var contentFocused: Bool
    @Binding var expanded: Bool
    @State private var title = ""
    @State private var content = ""
    @State private var tagsText = ""

    var body: some View {
        if expanded {
            expandedForm.transition(.opacity.combined(with: .move(edge: .bottom)))
        } else {
            collapsedLine.transition(.opacity)
        }
    }

    private var collapsedLine: some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { expanded = true }
            contentFocused = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "lightbulb")
                    .font(.system(size: 13)).foregroundColor(Palette.accent)
                Text("写下一条灵感…")
                    .font(Type.sub(.medium)).foregroundColor(Palette.muted2)
                Spacer()
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .medium)).foregroundColor(Palette.muted2)
            }
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(Palette.tint)
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11)
                .stroke(Palette.hairline.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var expandedForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("标题（可选）", text: $title)
                .textFieldStyle(.plain)
                .font(Type.card()).foregroundColor(Palette.ink)
                .padding(.horizontal, 4)
                .onSubmit { commit() }   // Enter in title saves

            TextField("写一条灵感…（Shift+回车换行）", text: $content, axis: .vertical)
                .focused($contentFocused)
                .textFieldStyle(.plain)
                .font(Type.body())
                .foregroundColor(Palette.ink)
                .lineLimit(5)
                .padding(.horizontal, 4)
                .frame(minHeight: 64, alignment: .topLeading)
                .onSubmit { commit() }
                // Enter = save; Shift+Enter = newline
                .onKeyPress(keys: [.return]) { press in
                    if press.modifiers.contains(.shift) { return .ignored }
                    commit()
                    return .handled
                }

            HStack(spacing: 8) {
                Image(systemName: "number").font(.system(size: 12)).foregroundColor(Palette.muted2)
                TextField("添加标签（空格分隔）", text: $tagsText)
                    .textFieldStyle(.plain).font(Type.sub()).foregroundColor(Palette.ink2)
                Spacer()
                Button("保存") { commit() }
                    .buttonStyle(.plain).font(Type.sub(.semibold)).foregroundColor(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Palette.accent).clipShape(Capsule())
            }
            .padding(.top, 2)
        }
        .padding(12)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.06), radius: 2, x: 0, y: 1)
        .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
        .onChange(of: expanded) { _, e in if e { contentFocused = true } }
        .onChange(of: store.composerFocusToken) { _, _ in
            withAnimation(.easeOut(duration: 0.18)) { expanded = true }
            contentFocused = true
        }
    }

    private func commit() {
        let c = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !c.isEmpty || !t.isEmpty else { contentFocused = true; return }
        // Saving an Idea never creates a Todo — only "转 Todo" does.
        store.addIdea(title: t, content: c, tags: tagsText.split(separator: " ").map(String.init))
        store.showToast("已保存为灵感")
        title = ""; content = ""; tagsText = ""
        withAnimation(.easeOut(duration: 0.18)) { expanded = false }
        contentFocused = false
    }
}

// MARK: - Idea card

struct IdeaSlice: View {
    let entry: IdeaEntry
    @EnvironmentObject private var store: Store
    @State private var hovering = false
    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                if !entry.title.isEmpty {
                    Text(entry.title)
                        .font(Type.card(.medium))
                        .foregroundColor(entry.isSolved ? Palette.muted : Palette.ink)
                        .strikethrough(entry.isSolved, color: Palette.muted2)
                        .lineLimit(2).truncationMode(.tail)
                }
                Text(entry.content)
                    .font(Type.body())
                    .foregroundColor(entry.isSolved ? Palette.muted2 : Palette.ink2)
                    .lineSpacing(2)
                    .lineLimit(3).truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    if !entry.tags.isEmpty {
                        ForEach(entry.tags, id: \.self) { t in
                            Text("#\(t)")
                                .font(Type.caption()).foregroundColor(Palette.accent)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Palette.accentSoft.opacity(0.4)).clipShape(Capsule())
                        }
                    }
                    Spacer()
                    Text(Fmt.time.string(from: entry.displayTime))
                        .font(Type.caption()).foregroundColor(Palette.muted)
                    if entry.editedAt != nil {
                        Text("已编辑")
                            .font(Type.caption()).foregroundColor(Palette.accent)
                    }
                    // solved toggle
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { store.toggleIdeaSolved(entry) }
                    } label: {
                        Image(systemName: entry.isSolved ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 13))
                            .foregroundColor(entry.isSolved ? Palette.accent : Palette.muted2)
                    }
                    .buttonStyle(.plain)
                    .help(entry.isSolved ? "标记未解决" : "标记已解决")

                    if hovering {
                        RowAction(icon: "pencil", color: Palette.accent, help: "编辑") { showEdit = true }
                        RowAction(icon: "trash", color: Palette.red, help: "删除") { showDeleteConfirm = true }
                    }

                    Button {
                        store.convertIdeaToTodo(entry)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.right.circle").font(.system(size: 10))
                            Text("转 Todo").font(Type.caption(.medium))
                        }
                        .foregroundColor(Palette.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: Color.black.opacity(0.06), radius: 2, x: 0, y: 1)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .popover(isPresented: $showEdit, arrowEdge: .bottom) {
            IdeaEditEditor(idea: entry)
        }
        .alert("删除这条灵感？", isPresented: $showDeleteConfirm) {
            Button("删除", role: .destructive) { store.deleteIdea(entry) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后将无法恢复。")
        }
    }
}

// MARK: - Idea edit editor (title + content + tags)

struct IdeaEditEditor: View {
    let idea: IdeaEntry
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var content: String
    @State private var tagsText: String

    init(idea: IdeaEntry) {
        self.idea = idea
        _title = State(initialValue: idea.title)
        _content = State(initialValue: idea.content)
        _tagsText = State(initialValue: idea.tags.joined(separator: " "))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("标题", text: $title)
                .textFieldStyle(.plain)
                .font(Type.card(.medium)).foregroundColor(Palette.ink)
                .onSubmit { save() }
            TextField("内容（Shift+回车换行）", text: $content, axis: .vertical)
                .textFieldStyle(.plain)
                .font(Type.body()).foregroundColor(Palette.ink)
                .lineLimit(5)
                .frame(minHeight: 80, alignment: .topLeading)
                .onKeyPress(keys: [.return]) { press in
                    if press.modifiers.contains(.shift) { return .ignored }
                    save(); return .handled
                }
            TextField("标签（空格分隔）", text: $tagsText)
                .textFieldStyle(.plain)
                .font(Type.sub()).foregroundColor(Palette.ink2)
                .onSubmit { save() }
            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .buttonStyle(.plain).font(Type.sub()).foregroundColor(Palette.muted)
                Button("保存") { save() }
                    .buttonStyle(.plain).font(Type.sub(.semibold)).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .background(Palette.accent).clipShape(Capsule())
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .frame(width: 360)
        .background(Palette.surface)
    }

    private func save() {
        let t = title.trimmingCharacters(in: .whitespaces)
        let c = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty || !c.isEmpty else { return }
        store.editIdea(idea, title: t, content: c, tags: tagsText.split(separator: " ").map(String.init))
        store.showToast("已编辑 · 更新时间已记录")
        dismiss()
    }
}
