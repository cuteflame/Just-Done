import SwiftUI

/// The "要做的事" box: compact and collapsed by default; expands when clicked.
/// Pressing Return (in 要做的事 / 备注 / 标签) directly creates the todo.
struct QuickAddTodoView: View {
    @EnvironmentObject private var store: Store
    @FocusState private var titleFocused: Bool
    @FocusState private var tagsFocused: Bool

    @State private var expanded = false
    @State private var title = ""
    @State private var memo = ""
    @State private var tagsText = ""
    @State private var dueChip: DueChip = .today
    @State private var mitOn = false

    var body: some View {
        if expanded {
            expandedForm.transition(.opacity.combined(with: .move(edge: .bottom)))
        } else {
            collapsedLine.transition(.opacity)
        }
    }

    // Compact single-line box.
    private var collapsedLine: some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) { expanded = true }
            titleFocused = true
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(style: StrokeStyle(lineWidth: 1.4, dash: [3, 3]))
                        .foregroundColor(Palette.muted2)
                }.frame(width: 18, height: 18)
                Text("要做的事…")
                    .font(Type.sub(.medium)).foregroundColor(Palette.muted2)
                Spacer()
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .medium)).foregroundColor(Palette.muted2)
            }
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var expandedForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            // title + add
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .foregroundColor(Palette.muted2)
                }.frame(width: 19, height: 19)

                TextField("要做的事…", text: $title)
                    .focused($titleFocused)
                    .textFieldStyle(.plain)
                    .font(Type.card(.medium))
                    .foregroundColor(Palette.ink)
                    .onSubmit { commit() }

                Spacer(minLength: 8)

                Button { commit() } label: {
                    Text("添加")
                        .font(Type.sub(.semibold))
                        .foregroundColor(title.isEmpty ? Palette.muted2 : .white)
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .background(title.isEmpty ? Palette.track : Palette.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(title.isEmpty)
            }

            // 备注 line
            HStack(spacing: 8) {
                Image(systemName: "doc.text")
                    .font(.system(size: 12)).foregroundColor(Palette.muted2).frame(width: 18)
                TextField("备注（可选）", text: $memo)
                    .textFieldStyle(.plain)
                    .font(Type.sub())
                    .foregroundColor(Palette.ink2)
                    .onSubmit { commit() }
            }
            .padding(.horizontal, 4).padding(.vertical, 2)

            // pills: date / project / tags / MIT
            HStack(spacing: 10) {
                datePill
                mitPill
                HStack(spacing: 5) {
                    Image(systemName: "number").font(.system(size: 10)).foregroundColor(Palette.muted2)
                    TextField("标签", text: $tagsText)
                        .focused($tagsFocused)
                        .textFieldStyle(.plain)
                        .font(Type.sub())
                        .foregroundColor(Palette.ink2)
                        .frame(width: 88)
                        .onSubmit { commit() }
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Palette.track.opacity(0.6))
                .clipShape(Capsule())

                Spacer()
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 13))
        .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 1)
        .onChange(of: expanded) { _, e in if e { titleFocused = true } }
        .onChange(of: store.composerFocusToken) { _, _ in
            withAnimation(.easeOut(duration: 0.18)) { expanded = true }
            titleFocused = true
        }
    }

    private var datePill: some View {
        Button {
            dueChip = DueChip.allCases[(DueChip.allCases.firstIndex(of: dueChip)! + 1) % DueChip.allCases.count]
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "calendar").font(.system(size: 10))
                Text(dueChip.rawValue).font(Type.sub(.medium))
            }
            .foregroundColor(Palette.ink2).padding(.horizontal, 10).padding(.vertical, 5)
            .background(Palette.track.opacity(0.6)).clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .help("截止日期")
    }

    private var mitPill: some View {
        Button { mitOn.toggle() } label: {
            HStack(spacing: 4) {
                Image(systemName: "star.fill").font(.system(size: 9))
                Text("MIT").font(Type.sub(mitOn ? .semibold : .medium))
            }
            .foregroundColor(mitOn ? .white : Palette.ink2)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(mitOn ? Palette.accent : Palette.track.opacity(0.6))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(mitOn ? Palette.accent : .clear))
        }
        .buttonStyle(.plain)
        .help("置顶为 MIT")
    }

    private func commit() {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { titleFocused = true; return }
        var tags = tagsText.split(separator: " ").map(String.init)
        if mitOn, !tags.contains("MIT") { tags.append("MIT") }
        store.addTodo(title: t, project: "", memo: memo.trimmingCharacters(in: .whitespaces),
                      isMIT: mitOn, dueDate: dueChip.date, tags: tags)
        store.showToast(mitOn ? "已置顶为 MIT" : "已添加")
        title = ""; memo = ""; tagsText = ""; mitOn = false; dueChip = .today
        titleFocused = false
        withAnimation(.easeOut(duration: 0.18)) { expanded = false }
    }
}

// Need a codable/equatable DueChip with cycling support.
enum DueChip: String, CaseIterable, Identifiable {
    case today = "今天"
    case tomorrow = "明天"
    case dayAfter = "后天"
    var id: String { rawValue }
    var date: Date { Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date() }
    private var offset: Int { switch self { case .today: return 0; case .tomorrow: return 1; case .dayAfter: return 2 } }
}
