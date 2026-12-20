import AppKit

let iconset = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
  for factor in 1...2 {
    let n = size * factor
    let bmp = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bmp)
    let t = AffineTransform(scale: CGFloat(n) / 1024)
    (t as NSAffineTransform).concat()
    let bg = NSBezierPath(
      roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832), xRadius: 195, yRadius: 195)
    let gradient = NSGradient(
      starting: NSColor(srgbRed: 0.08, green: 0.1, blue: 0.17, alpha: 1),
      ending: NSColor(srgbRed: 0.21, green: 0.26, blue: 0.4, alpha: 1))!
    gradient.draw(in: bg, angle: 75)
    NSColor.white.withAlphaComponent(0.2).setStroke()
    bg.lineWidth = 6
    bg.stroke()
    let ramp = NSGradient(
      starting: NSColor(srgbRed: 0.48, green: 0.54, blue: 1, alpha: 1),
      ending: NSColor(srgbRed: 0.32, green: 1, blue: 0.8, alpha: 1))!
    for i in 0...6 {
      let height = CGFloat([1, 2, 4, 6, 4, 2, 1][i])
      for j in 0..<Int(height) {
        let y = 512 + (CGFloat(j) - height / 2) * 93 + 8
        let tile = NSBezierPath(
          roundedRect: NSRect(x: CGFloat(197 + i * 92), y: y, width: 78, height: 77), xRadius: 19,
          yRadius: 19)
        ramp.interpolatedColor(atLocation: (y - 195) / 560).setFill()
        tile.fill()
      }
    }
    NSGraphicsContext.restoreGraphicsState()
    let suffix = factor == 1 ? "" : "@2x"
    try bmp.representation(using: .png, properties: [:])!.write(
      to: iconset.appendingPathComponent("icon_\(size)x\(size)\(suffix).png"))
  }
}
