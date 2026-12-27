// Draws the app icon from scratch: swift scripts/make-icon.swift <output.iconset>
import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func draw() {
    // Standard macOS icon shape on a 1024-point canvas.
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    NSGradient(starting: color(0x2B2F77), ending: color(0x5B5FEF))!.draw(in: tile, angle: 90)

    // Six boxes in two rows. The last one is the click that finishes the job.
    let side: CGFloat = 188, gap: CGFloat = 40
    let left = 512 - (side * 3 + gap * 2) / 2, bottom = 512 - (side * 2 + gap) / 2
    for index in 0..<6 {
        let x = left + CGFloat(index % 3) * (side + gap)
        let y = bottom + (index < 3 ? side + gap : 0)
        let box = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: side, height: side), xRadius: 44, yRadius: 44)
        if index < 5 {
            NSColor.white.withAlphaComponent(0.95).setFill()
            box.fill()
            color(0x3A3E9C).setFill()
            NSBezierPath(ovalIn: NSRect(x: x + side / 2 - 28, y: y + side / 2 - 28, width: 56, height: 56)).fill()
        } else {
            NSGraphicsContext.saveGraphicsState()
            let glow = NSShadow()
            glow.shadowColor = color(0x3DF5A0).withAlphaComponent(0.8)
            glow.shadowBlurRadius = 60
            glow.set()
            color(0x2EE28F).setFill()
            box.fill()
            NSGraphicsContext.restoreGraphicsState()
            let check = NSBezierPath()
            check.move(to: NSPoint(x: x + 50, y: y + 94))
            check.line(to: NSPoint(x: x + 82, y: y + 60))
            check.line(to: NSPoint(x: x + 140, y: y + 130))
            check.lineWidth = 26
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            color(0x123D2B).setStroke()
            check.stroke()
        }
    }
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                      bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
