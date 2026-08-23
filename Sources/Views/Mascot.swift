import AppKit
import SwiftUI

/// A hand-drawn cartoon Peter Pan mascot, rendered as an NSImage (usable in
/// the menu bar) and wrapped by a SwiftUI `MascotView`.
enum MascotArt {
    static func image(size: CGFloat = 64) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size))
        img.lockFocus()
        let g = NSGraphicsContext.current!
        g.shouldAntialias = true

        let s = size / 100.0
        func P(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x * s, y: y * s) }
        func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
            NSRect(x: x * s, y: y * s, width: w * s, height: h * s)
        }

        let hat    = NSColor(calibratedRed: 0.18, green: 0.62, blue: 0.37, alpha: 1)  // green
        let outfit = NSColor(calibratedRed: 0.22, green: 0.68, blue: 0.42, alpha: 1)  // green
        let skin   = NSColor(calibratedRed: 0.96, green: 0.79, blue: 0.62, alpha: 1)
        let hair   = NSColor(calibratedRed: 0.40, green: 0.28, blue: 0.18, alpha: 1)
        let red    = NSColor(calibratedRed: 0.90, green: 0.30, blue: 0.26, alpha: 1)
        let shoe   = NSColor(calibratedRed: 0.48, green: 0.30, blue: 0.18, alpha: 1)

        func fill(_ path: NSBezierPath, _ color: NSColor) { color.setFill(); path.fill() }
        func oval(_ rect: NSRect, _ color: NSColor) { fill(NSBezierPath(ovalIn: rect), color) }

        // shadow (flying, subtle)
        let shadow = NSBezierPath(ovalIn: R(18, 2, 64, 10))
        NSColor.black.withAlphaComponent(0.10).setFill(); shadow.fill()

        // back arm (left, behind body)
        let lArm = NSBezierPath()
        lArm.move(to: P(40, 52)); lArm.line(to: P(16, 62)); lArm.lineWidth = 7 * s
        lArm.flatness = 0.1
        fillStroke(lArm, outfit)
        oval(R(12, 58, 9, 9), skin)  // left hand

        // legs (green) + shoes
        fill(NSBezierPath(roundedRect: R(44, 8, 6, 24), xRadius: 3 * s, yRadius: 3 * s), outfit)
        fill(NSBezierPath(roundedRect: R(50, 8, 6, 24), xRadius: 3 * s, yRadius: 3 * s), outfit)
        oval(R(41, 3, 13, 9), shoe)
        oval(R(48, 3, 13, 9), shoe)

        // body / tunic
        fill(NSBezierPath(roundedRect: R(35, 28, 30, 30), xRadius: 8 * s, yRadius: 8 * s), outfit)
        // belt
        let belt = NSBezierPath()
        belt.move(to: P(35, 40)); belt.line(to: P(65, 40)); belt.lineWidth = 3 * s
        fillStroke(belt, hair)

        // front arm (right)
        let rArm = NSBezierPath()
        rArm.move(to: P(60, 52)); rArm.line(to: P(84, 62)); rArm.lineWidth = 7 * s
        fillStroke(rArm, outfit)
        oval(R(79, 58, 9, 9), skin)  // right hand

        // head
        oval(R(36, 56, 28, 28), skin)
        // hair fringe (under hat)
        fill(NSBezierPath(roundedRect: R(35, 72, 30, 9), xRadius: 4 * s, yRadius: 4 * s), hair)

        // hat (pointed) + red feather
        let hatPath = NSBezierPath()
        hatPath.move(to: P(34, 76)); hatPath.line(to: P(50, 100)); hatPath.line(to: P(66, 76))
        hatPath.line(to: P(60, 82)); hatPath.line(to: P(50, 78)); hatPath.line(to: P(40, 82)); hatPath.close()
        fill(hatPath, hat)
        let feather = NSBezierPath()
        feather.move(to: P(64, 84)); feather.line(to: P(78, 92)); feather.lineWidth = 4 * s
        fillStroke(feather, red)

        // face
        oval(R(43, 70, 2.6, 3.5), hair)   // left eye
        oval(R(55, 70, 2.6, 3.5), hair)   // right eye
        oval(R(39, 64, 4, 3), skin.blended(withFraction: 0.35, of: NSColor(calibratedRed: 0.96, green: 0.62, blue: 0.62, alpha: 1))!)  // cheek
        oval(R(58, 64, 4, 3), skin.blended(withFraction: 0.35, of: NSColor(calibratedRed: 0.96, green: 0.62, blue: 0.62, alpha: 1))!)  // cheek
        // smile
        let smile = NSBezierPath()
        smile.move(to: P(46, 62)); smile.curve(to: P(56, 62), controlPoint1: P(49, 59), controlPoint2: P(53, 59))
        smile.lineWidth = 2 * s; smile.lineCapStyle = .round
        fillStroke(smile, hair)

        img.unlockFocus()
        return img
    }

    private static func fillStroke(_ path: NSBezierPath, _ color: NSColor) {
        color.setStroke(); path.stroke()
    }
}

struct MascotView: View {
    var size: CGFloat = 64
    var body: some View {
        Image(nsImage: MascotArt.image(size: size))
            .resizable()
            .frame(width: size, height: size)
    }
}
