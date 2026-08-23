# TodoList (macOS)

原生 macOS 应用复刻 —— 用 **SwiftUI** 实现，无任何网页/Electron 依赖。整体参考 Things 3 / Bear / Craft 的 macOS 原生规范。

## 架构
- **窗口**：`hiddenTitleBar` 透明标题栏 + 红黄绿交通灯悬浮在内容上。
- **外观**：纯**系统原生背景**（`windowBackgroundColor`），**跟随系统深浅色**自动切换。
- **视觉系统**：单一 **绿色** 强调色（emerald #10b981）；文字采用高对比 Tailwind 灰阶（主文字近黑、次级 slate-600、占位/辅助 slate-500）；卡片用**纯白 + 极细阴影**替代 1px 边框；字体保持系统字体栈。
- **侧边栏**：左侧标准 **Sidebar**（毛玻璃材质 NSVisualEffectView），含 **图标 + 模块名 + 计数徽标**，支持选中高亮与 hover，未激活项用清晰中灰。
- **主内容区**：右侧内容**最大宽度居中**（≤720），随窗口拉伸弹性布局。
- **导航**：⌘N 新建任务（切到 Today 并聚焦输入框）；⌘, 打开外观设置。

## 三个模块
- **Today**：沉浸式顶部 Quick Add（纯白卡片 + 柔和阴影，日期/标签/MIT 小药丸，⌘N 或空格聚焦）；任务列表置顶 MIT、hover 显示 置顶/删除；完成平滑勾选 + 变灰删除线；计时 + 每日归档。

- **Ideas**：弱化输入框点开变大；保存只存为 Idea，显式「转 Todo」才进 Today；按天折叠的时间线，可见全部历史。
- **回顾**：最近 7 天每天完成任务数（等宽圆角柱 + 轨道 + 顶部数值）；每日归档（白底 + 细阴影卡片）；每周进步（完成 X 项 · 灵感 Y 条 + 趋势箭头）。

## 全局
- **字体选项**：`…`/外观，在「系统字体 / 等宽 (Notion)」间切换，全局生效；已建立 `Type` 字体层级（标题/卡片/正文/辅助/说明）。
- 数据持久化到 `~/Library/Application Support/TodoList/state.json`。

## 构建 & 运行
```bash
cd /Users/xuan/Documents/Projects/TodoList
./build.sh              # 编译并打包 build/Just Done.app
open build/Just Done.app # 打开应用
```

## 源码结构
```
Sources/
  TodoListApp.swift   App 入口 + 窗口 + 主菜单
  Theme.swift         调色板（跟随深浅色）/ 字体体系（Type）
  Models.swift        数据模型 + Store + 状态机 + 声音 + 自动归档 + 样例数据
  Views/
    RootView.swift    根视图：Sidebar / 主内容 / 外观设置 / 空格 & 自动归档计时
    TodayView.swift   今日（MIT、计时、hovers、每日归档）
    QuickAddTodoView.swift  沉浸式新建（备注行 + 药丸）
    IdeaView.swift    灵感（可编辑/删除 + 折叠时间线）
    ReviewView.swift  回顾（最近 7 天 + 每日归档 + 每周进步）
    Components.swift  复用组件
Info.plist
build.sh
make-icon.sh
MakeIcon.swift
```

## 自动归档（每天凌晨 2 点）
- App 运行中每 30 秒检查一次：**当天 2 点后**（或你早上打开 App 时），自动把**前一天**的已完成任务与灵感归档到 Week 的「每日归档」，并清空 Today → 早上打开是干净的 Today。
- 也可手动点 Today 右上「归档今天」。

## App 图标 & 使用
- 生成默认图标：`./make-icon.sh`（自动画一个绿色对勾图标并转成 `AppIcon.icns`）。
- 换你自己的图标：把你的 1024×1024 PNG 命名为 `AppIcon.png` 放到项目根目录，再 `./make-icon.sh && ./build.sh`。
- 使用：`./build.sh && open build/Just Done.app`；也可把 `build/Just Done.app` 拖到「应用程序」文件夹，右键打开（首次需在「系统设置 → 隐私与安全性」允许）。

## 计时 & 吉祥物
- **累计计时**：开始→累加；中断/暂停→把这段时长累加入总时长；再次开始从累计时长继续，重新计时是**连接**的。完成记录总耗时，暂停的任务显示「已投入 X」。
- **菜单栏状态**：有任务在计时时，Mac 菜单栏用**小飞侠吉祥物图标 + 任务名 + 实时计时**展示，点击可「打开 Just Done / 中断计时」，无任务时自动隐藏。
- **吉祥物**：手绘卡通风 **Peter Pan**（绿帽子+红羽毛、绿色束腰衣、飞翔姿势），用于菜单栏与应用内「正在计时」横幅。源码 `Sources/Views/Mascot.swift`，改后运行 `./build.sh` 生效。

依赖：Xcode Command Line Tools（内含 Swift 6 + macOS SDK），无需完整 Xcode。
