import SwiftUI

extension Notification.Name {
    static let addTask = Notification.Name("TodoList.addTask")
    static let showSettings = Notification.Name("TodoList.showSettings")
}

@main
struct TodoListApp: App {
    @StateObject private var store = Store.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 700, minHeight: 480)
                .onAppear { StatusBarController.shared.start(store: store) }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 960, height: 720)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新建任务") {
                    NotificationCenter.default.post(name: .addTask, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .toolbar) {
                Divider()
                Button("外观设置") {
                    NotificationCenter.default.post(name: .showSettings, object: nil)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}
