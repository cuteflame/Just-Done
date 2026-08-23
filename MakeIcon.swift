import AppKit
import Foundation

@main
struct MakeIcon {
    static func main() {
        let S: CGFloat = 1024
        let img = NSImage(size: NSSize(width: S, height: S))
        img.lockFocus()
        let ctx = NSGraphicsContext.current!
        ctx.shouldAntialias = true

        // Rounded tile with a soft green gradient background.
        let inset: CGFloat = 96
        let w = S - inset * 2
        let tile = NSRect(x: inset, y: inset, width: w, height: w)
        let radius: CGFloat = 205
        let tilePath = NSBezierPath(roundedRect: tile, xRadius: radius, yRadius: radius)
        if let gradient = NSGradient(colors: [
            NSColor(calibratedRed: 0.72, green: 0.93, blue: 0.82, alpha: 1),
            NSColor(calibratedRed: 0.16, green: 0.68, blue: 0.47, alpha: 1)
        ]) {
            gradient.draw(in: tilePath, angle: -90)
        } else {
            NSColor(calibratedRed: 0.20, green: 0.72, blue: 0.50, alpha: 1).setFill()
            tilePath.fill()
        }

        // Centered Peter Pan mascot.
        let mascotSide: CGFloat = 620
        let mascot = MascotArt.image(size: mascotSide)
        mascot.draw(in: NSRect(x: (S - mascotSide) / 2, y: (S - mascotSide) / 2,
                               width: mascotSide, height: mascotSide))

        img.unlockFocus()

        guard let tiff = img.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            FileHandle.standardError.write("png failed\n".data(using: .utf8)!)
            exit(1)
        }
        try? png.write(to: URL(fileURLWithPath: "AppIcon.png"))
        print("wrote AppIcon.png")
    }
}
