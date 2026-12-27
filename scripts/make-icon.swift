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
    NSGradient(starting: color(0x0A5FE0), ending: color(0x3D9BFF))!.draw(in: tile, angle: 90)

    // Three code boxes. The last one is the click that finishes the job.
    let width: CGFloat = 218, height: CGFloat = 312, gap: CGFloat = 28
    let left = 512 - (width * 3 + gap * 2) / 2
    for index in 0..<3 {
        let box = NSRect(x: left + CGFloat(index) * (width + gap), y: 512 - height / 2, width: width, height: height)
        (index < 2 ? NSColor.white : color(0xC4F53A)).setFill()
        NSBezierPath(roundedRect: box, xRadius: 54, yRadius: 54).fill()
        if index < 2 {
            color(0x0A5FE0).setFill()
            NSBezierPath(ovalIn: NSRect(x: box.midX - 44, y: box.midY - 44, width: 88, height: 88)).fill()
        } else {
            let check = NSBezierPath()
            check.move(to: NSPoint(x: box.midX - 61, y: box.midY - 5))
            check.line(to: NSPoint(x: box.midX - 17, y: box.midY - 46))
            check.line(to: NSPoint(x: box.midX + 61, y: box.midY + 46))
            check.lineWidth = 46
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            color(0x0A3A8C).setStroke()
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
