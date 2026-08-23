import SwiftUI
import AppKit

/// Native macOS palette with adaptive surfaces, high-contrast text
/// (Tailwind grays) and a single modern Indigo brand accent.
enum Palette {
    // Adaptive surfaces
    static let background = Color(nsColor: .windowBackgroundColor)
    static let surface    = Color(nsColor: .controlBackgroundColor)
    static let surfaceHi  = Color(nsColor: .windowBackgroundColor)
    static let tint       = adaptive(light: NSColor(srgbRed: 0.94, green: 0.95, blue: 0.97, alpha: 1),
                                     dark: NSColor(srgbRed: 0.16, green: 0.17, blue: 0.20, alpha: 1))
    static let track      = adaptive(light: NSColor(srgbRed: 0.92, green: 0.93, blue: 0.95, alpha: 1),
                                     dark: NSColor(srgbRed: 0.18, green: 0.19, blue: 0.22, alpha: 1))

    // Adaptive text — high contrast (not too light)
    static let ink     = adaptive(light: NSColor(srgbRed: 0.07, green: 0.09, blue: 0.12, alpha: 1),
                                  dark: NSColor(srgbRed: 0.95, green: 0.96, blue: 0.97, alpha: 1))   // gray-900
    static let ink2    = adaptive(light: NSColor(srgbRed: 0.22, green: 0.27, blue: 0.32, alpha: 1),
                                  dark: NSColor(srgbRed: 0.85, green: 0.87, blue: 0.90, alpha: 1))   // slate-700
    static let muted   = adaptive(light: NSColor(srgbRed: 0.28, green: 0.33, blue: 0.42, alpha: 1),
                                  dark: NSColor(srgbRed: 0.79, green: 0.83, blue: 0.90, alpha: 1))   // slate-600
    static let muted2  = adaptive(light: NSColor(srgbRed: 0.44, green: 0.49, blue: 0.56, alpha: 1),
                                  dark: NSColor(srgbRed: 0.63, green: 0.69, blue: 0.76, alpha: 1))   // slate-500
    static let hairline = adaptive(light: NSColor(srgbRed: 0.90, green: 0.91, blue: 0.93, alpha: 1),
                                   dark: NSColor(srgbRed: 0.22, green: 0.24, blue: 0.28, alpha: 1))  // gray-200/700

    // Energetic, positive green accent (replaces the old indigo/gold)
    static let accent     = Color(red: 0.06, green: 0.73, blue: 0.51)      // emerald-500 #10b981
    static let accentSoft = adaptive(light: NSColor(srgbRed: 0.43, green: 0.91, blue: 0.72, alpha: 1),
                                     dark: NSColor(srgbRed: 0.20, green: 0.64, blue: 0.47, alpha: 1))  // emerald-300/600

    // Status colors (kept soft & cohesive)
    static let green  = adaptive(light: NSColor(srgbRed: 0.02, green: 0.59, blue: 0.41, alpha: 1),
                                 dark: NSColor(srgbRed: 0.20, green: 0.78, blue: 0.52, alpha: 1))     // emerald-600/500
    static let red    = adaptive(light: NSColor(srgbRed: 0.85, green: 0.33, blue: 0.28, alpha: 1),
                                 dark: NSColor(srgbRed: 0.92, green: 0.46, blue: 0.42, alpha: 1))
    static let blue   = adaptive(light: NSColor(srgbRed: 0.22, green: 0.48, blue: 0.85, alpha: 1),
                                 dark: NSColor(srgbRed: 0.38, green: 0.62, blue: 0.92, alpha: 1))
    static let orange = adaptive(light: NSColor(srgbRed: 0.86, green: 0.55, blue: 0.12, alpha: 1),
                                 dark: NSColor(srgbRed: 0.93, green: 0.66, blue: 0.23, alpha: 1))
    static let purple = adaptive(light: NSColor(srgbRed: 0.56, green: 0.40, blue: 0.72, alpha: 1),
                                 dark: NSColor(srgbRed: 0.66, green: 0.52, blue: 0.82, alpha: 1))
    static let pink   = adaptive(light: NSColor(srgbRed: 0.84, green: 0.36, blue: 0.50, alpha: 1),
                                 dark: NSColor(srgbRed: 0.90, green: 0.46, blue: 0.58, alpha: 1))

    static func color(for project: String) -> Color { accent }

    /// Build a color that adapts to light/dark appearance.
    private static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }
}

/// Global font choice (persisted; used by `.app()` everywhere).
enum FontChoice: String, CaseIterable, Identifiable {
    case system = "system"   // 系统字体
    case mono   = "mono"     // 等宽 (Notion 风格)
    var id: String { rawValue }
    var label: String { self == .system ? "系统字体" : "等宽 (Notion)" }
}

enum FontDirector {
    static let key = "fontChoice"
    static var current: FontChoice {
        get { FontChoice(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .system }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}

extension Font {
    static func app(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch FontDirector.current {
        case .system: return .system(size: size, weight: weight, design: .default)
        case .mono:   return .system(size: size, weight: weight, design: .monospaced)
        }
    }
}

/// Typographic scale — clear hierarchy via weight + size (industry best practice).
enum Type {
    static func screen(_ w: Font.Weight = .bold) -> Font { .app(22, w) }         // page header
    static func card(_ w: Font.Weight = .semibold) -> Font { .app(15, w) }       // card / row title
    static func body(_ w: Font.Weight = .regular) -> Font { .app(13.5, w) }      // body text
    static func sub(_ w: Font.Weight = .regular) -> Font { .app(12.5, w) }       // secondary text
    static func caption(_ w: Font.Weight = .regular) -> Font { .app(11.5, w) }   // metadata / time / tags
    static func section(_ w: Font.Weight = .medium) -> Font { .app(12, w) }      // section label
    static func stat(_ w: Font.Weight = .bold) -> Font { .app(26, w) }           // big stat numbers
}
