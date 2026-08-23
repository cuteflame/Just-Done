import SwiftUI
import AppKit

enum Tab: String, CaseIterable, Identifiable {
    case today = "Today"
    case idea = "Ideas"
    case week = "回顾"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .today: return "checkmark.circle"
        case .idea: return "lightbulb"
        case .week: return "clock.arrow.circlepath"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @State private var tab: Tab = .today
    @State private var showSettings = false
    @State private var sidebarCollapsed = false

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(selection: $tab, collapsed: $sidebarCollapsed, onSettings: { showSettings = true })
                .frame(width: sidebarCollapsed ? 56 : 232)
                .frame(maxHeight: .infinity)
                .animation(.easeOut(duration: 0.2), value: sidebarCollapsed)

            Divider()

            content
                .frame(maxWidth: 720, alignment: .top)
                .frame(maxWidth: .infinity, alignment: .top)
                .background(Palette.background)
        }
        .background(Palette.background)
        .overlay(alignment: .bottom) {
            if let msg = store.toastMessage {
                Text(msg)
                    .font(Type.sub())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 9)
                    .background(Color.black.opacity(0.9))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.bottom, 26)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showSettings) { FontSettings() }
        .onReceive(NotificationCenter.default.publisher(for: .addTask)) { _ in
            withAnimation(.easeOut(duration: 0.2)) { tab = .today }
            store.composerFocusToken += 1
        }
        .onReceive(NotificationCenter.default.publisher(for: .showSettings)) { _ in
            showSettings = true
        }
        .onAppear { store.autoArchiveCheck() }
        // Auto-archive at/after 2:00 AM so the morning Today is clean.
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
            store.autoArchiveCheck()
        }
        .onKeyPress(keys: [.space]) { _ in
            if NSApp.keyWindow?.firstResponder is NSTextView { return .ignored }
            store.composerFocusToken += 1
            return .handled
        }
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .today:    TodayView()
        case .idea:     IdeaView()
        case .week:     ReviewView()
        }
    }
}

// MARK: - Sidebar (macOS material + nav with badge, selection, hover)

struct SidebarView: View {
    @Binding var selection: Tab
    @Binding var collapsed: Bool
    let onSettings: () -> Void
    @EnvironmentObject private var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                // Fixed-size mascot at a consistent leading position (no shift on collapse).
                MascotView(size: 22).frame(width: 26, alignment: .center)
                if !collapsed {
                    Text("Just Done")
                        .font(.app(13, .bold))
                        .foregroundColor(Palette.ink2)
                    Spacer()
                }
            }
            .overlay(alignment: .trailing) {
                Button { withAnimation(.easeOut(duration: 0.2)) { collapsed.toggle() } } label: {
                    Image(systemName: collapsed ? "chevron.right" : "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .padding(6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(collapsed ? "展开侧边栏" : "折叠侧边栏")
            }
            .padding(.leading, 10)
            .padding(.trailing, 6)
            .padding(.top, 44)
            .padding(.bottom, 16)

            VStack(spacing: 2) {
                NavRow(tab: .today, icon: "checkmark.circle", name: "Today",
                       badge: store.openTodayCount, compact: collapsed,
                       isActive: selection == .today) { selection = .today }
                NavRow(tab: .idea, icon: "lightbulb", name: "Ideas",
                       badge: store.ideas.count, compact: collapsed,
                       isActive: selection == .idea) { selection = .idea }
                NavRow(tab: .week, icon: "clock.arrow.circlepath", name: "回顾",
                       badge: store.archives.count, compact: collapsed,
                       isActive: selection == .week) { selection = .week }
            }
            .padding(.horizontal, 8)

            Spacer()

            HStack {
                IconButton(system: "gearshape", help: "外观设置") { onSettings() }
                Spacer()
            }
            .padding(collapsed ? 10 : 12)
            .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(VisualEffectView())
    }
}

struct NavRow: View {
    let tab: Tab
    let icon: String
    let name: String
    let badge: Int
    var compact: Bool = false
    let isActive: Bool
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            if compact {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: isActive ? .semibold : .regular))
                    .foregroundColor(isActive ? Palette.accent : Palette.muted)
                    .frame(width: 40, height: 34)
                    .background(isActive ? Palette.surface : (hover ? Color.black.opacity(0.04) : .clear))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            } else {
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                        .foregroundColor(isActive ? Palette.accent : Palette.muted)
                        .frame(width: 20)
                    Text(name)
                        .font(Type.sub(isActive ? .semibold : .medium))
                        .foregroundColor(isActive ? Palette.ink : Palette.ink2)
                    Spacer()
                    if badge > 0 {
                        Text("\(badge)")
                            .font(Type.caption(.semibold))
                            .foregroundColor(isActive ? Palette.accent : Palette.muted2)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Palette.track)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(isActive ? Palette.surface : (hover ? Color.black.opacity(0.04) : .clear))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

// MARK: - Font settings

struct FontSettings: View {
    @AppStorage(FontDirector.key) private var raw = FontChoice.system.rawValue
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("外观")
                .font(Type.screen()).foregroundColor(Palette.ink)

            VStack(alignment: .leading, spacing: 8) {
                Text("字体").font(Type.sub(.medium)).foregroundColor(Palette.muted)
                Picker("字体", selection: $raw) {
                    ForEach(FontChoice.allCases) { c in Text(c.label).tag(c.rawValue) }
                }
                .pickerStyle(.radioGroup).labelsHidden().font(Type.body())
            }

            Text("Aa 等宽体示例 · 0123456789").font(Type.card()).foregroundColor(Palette.ink2)

            HStack {
                Spacer()
                Button("完成") { dismiss() }
                    .buttonStyle(.plain)
                    .font(Type.sub(.semibold)).foregroundColor(.white)
                    .padding(.horizontal, 20).padding(.vertical, 8)
                    .background(Palette.accent).clipShape(RoundedRectangle(cornerRadius: 9))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 340)
        .background(Palette.surface)
    }
}
