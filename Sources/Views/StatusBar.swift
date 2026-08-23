import AppKit
import SwiftUI
import Combine

/// Shows the currently-running task (mascot icon + title + live time) in the
/// macOS menu bar. Hidden when no task is in progress.
@MainActor
final class StatusBarController {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private var menuTaskId: UUID?
    private var cancellables = Set<AnyCancellable>()
    private weak var store: Store?
    private var contextTask: TodoTask?
    private var timer: Timer?

    func start(store: Store) {
        guard statusItem == nil else { return }
        self.store = store
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item

        store.$tasks
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.render() } }
            .store(in: &cancellables)

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.render() }
        }
        render()
    }

    func stop() {
        timer?.invalidate(); timer = nil
        if let item = statusItem { NSStatusBar.system.removeStatusItem(item) }
        statusItem = nil
    }

    private func render() {
        guard let store, let item = statusItem else { return }
        guard let task = store.currentActiveTask else {
            item.isVisible = false
            menuTaskId = nil
            contextTask = nil
            return
        }
        item.isVisible = true
        guard let button = item.button else { return }

        let img = MascotArt.image(size: 36)
        img.size = NSSize(width: 18, height: 18)
        button.image = img
        let time = task.startedAt != nil ? Store.format(task.elapsed(now: Date())) : nil
        button.title = "  \(task.title)" + (time.map { "  \($0)" } ?? "")
        button.toolTip = "小飞侠正在全力完成：\(task.title)"

        if menuTaskId != task.id {
            menuTaskId = task.id
            contextTask = task
            buildMenu(store: store, task: task)
        }
    }

    private func buildMenu(store: Store, task: TodoTask) {
        let menu = NSMenu()
        let header = NSMenuItem(title: "小飞侠正在全力完成：\(task.title)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let open = NSMenuItem(title: "打开 Just Done", action: #selector(openApp), keyEquivalent: "")
        let stop = NSMenuItem(title: "中断计时", action: #selector(stopTimer), keyEquivalent: "")
        for m in [open, stop] { m.target = self }
        menu.addItem(open)
        menu.addItem(.separator())
        menu.addItem(stop)
        statusItem?.menu = menu
    }

    @objc private func openApp() {
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc private func stopTimer() {
        if let store, let task = contextTask { store.toggleStart(task) }
    }
}
