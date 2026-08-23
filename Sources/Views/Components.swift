import SwiftUI
import AppKit

/// macOS translucent material (used for the sidebar).
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .sidebar
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blending
        v.state = .active
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {
        v.material = material
        v.blendingMode = blending
    }
}

// MARK: - Section label (进行中 / 未开始 / 已完成)

struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(Type.section())
            .tracking(0.6)
            .foregroundColor(Palette.muted2)
            .padding(.horizontal, 4)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Circular progress ring

struct RingView: View {
    let percent: Int
    var color: Color = Palette.accent
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            Circle().stroke(Palette.track, lineWidth: 3)
            Circle()
                .trim(from: 0, to: CGFloat(percent) / 100)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: percent)
            Text("\(percent)")
                .font(.app(9, .bold))
                .foregroundColor(Palette.ink2)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Round check (toggle)

struct CheckCircle: View {
    let status: TaskStatus

    var body: some View {
        ZStack {
            if status == .done {
                Circle().fill(Palette.accent)
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.white)
                    .scaleEffect(1)
            } else if status == .active {
                Circle().stroke(Palette.accent, lineWidth: 1.5)
                    .background(Circle().fill(Palette.surfaceHi))
            } else {
                Circle().stroke(Palette.muted2, lineWidth: 1.5)
                    .background(Circle().fill(Palette.surfaceHi))
            }
        }
        .frame(width: 18, height: 18)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: status)
        .contentShape(Circle())
    }
}

// MARK: - Small icon button

struct IconButton: View {
    let system: String
    let help: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(hovering ? Palette.ink2 : Palette.muted)
                .frame(width: 26, height: 26)
                .background(hovering ? Palette.tint : .clear)
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(help)
    }
}

// MARK: - Hover row action button

struct RowAction: View {
    let icon: String
    let color: Color
    let help: String
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(color)
                .frame(width: 24, height: 24)
                .background(hover ? Palette.tint : .clear)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(help)
    }
}

// MARK: - Start / pause control (toggle 未开始 ↔ 进行中)

struct StartControl: View {
    let task: TodoTask
    @EnvironmentObject private var store: Store

    private var isActive: Bool { task.status == .active }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { store.toggleStart(task) }
        } label: {
            Image(systemName: isActive ? "pause.fill" : "play.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(isActive ? Palette.ink : Palette.muted)
                .frame(width: 24, height: 24)
                .background(isActive ? Palette.accentSoft : Palette.track)
                .clipShape(Circle())
                .overlay(Circle().stroke(Palette.hairline.opacity(0.4)))
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .help(isActive ? "暂停，回到未开始" : "开始，进入进行中")
    }
}

// MARK: - Floating add button

struct FabButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 50, height: 50)
                .background(Palette.ink)
                .clipShape(Circle())
                .shadow(color: Color.black.opacity(0.30), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .help("添加 (⌘N)")
    }
}
