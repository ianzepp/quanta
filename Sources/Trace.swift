import SwiftUI

struct Trace: View {
  let sample: Sample
  let values: Bool
  let anchor: Int
  @State private var cursor: CGFloat?
  private var series: ([Float], [Float], Float) {
    let x = sample.original
    let y = sample.decoded
    if values {
      let start = min(anchor, x.count - 96)
      return (Array(x[start..<start + 96]), Array(y[start..<start + 96]), 0)
    }
    return sample.histogram
  }
  var body: some View {
    let (x, y, peak) = series
    let high = max(x.max()!, y.max()!, 1e-12)
    let low: Float = values ? min(x.min()!, y.min()!, 0) : 0
    return Canvas { ctx, size in
      let w = size.width
      let h = size.height - 22
      let stride = w / 96
      let step = Double(high) - Double(low)
      func point(_ i: Int, _ n: Float) -> CGPoint {
        CGPoint(
          x: (CGFloat(i) + 0.5) * stride, y: h - 3 - (Double(n) - Double(low)) / step * (h - 12))
      }
      var grid = Path()
      for i in 0...4 {
        let yy = (h - 3) * CGFloat(i) / 4
        grid.move(to: CGPoint(x: 0, y: yy))
        grid.addLine(to: CGPoint(x: w, y: yy))
      }
      for i in 0...8 {
        let xx = w * CGFloat(i) / 8
        grid.move(to: CGPoint(x: xx, y: 0))
        grid.addLine(to: CGPoint(x: xx, y: h - 3))
      }
      ctx.stroke(grid, with: .color(.white.opacity(0.085)), lineWidth: 0.8)
      for i in 0...4 {
        let label =
          values ? "\(anchor+min(i*24,95))" : String(format: "%.3g", peak * (Float(i - 2) / 2))
        ctx.draw(
          Text(label).font(.system(size: 10, design: .monospaced)).foregroundColor(dim),
          at: CGPoint(x: w * CGFloat(i) / 4, y: h + 11),
          anchor: i == 0 ? .leading : (i == 4 ? .trailing : .center))
      }
      func trace(_ data: [Float], _ color: Color) {
        var line = Path()
        line.move(to: point(0, data[0]))
        for i in 1..<96 { line.addLine(to: point(i, data[i])) }
        if !values {
          var fill = line
          fill.addLine(to: point(95, 0))
          fill.addLine(to: point(0, 0))
          fill.closeSubpath()
          ctx.fill(
            fill,
            with: .linearGradient(
              Gradient(colors: [color.opacity(0.32), color.opacity(0.02)]), startPoint: .zero,
              endPoint: CGPoint(x: 0, y: h)))
        }
        ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
      }
      trace(x, blue)
      trace(y, mint)
      if let cursor {
        let i = min(95, max(0, Int(cursor / stride)))
        let xx = point(i, 0).x
        ctx.fill(Path(CGRect(x: xx, y: 0, width: 1, height: h)), with: .color(dim))
        let left = min(w - 152, max(0, xx + 12 > w - 152 ? xx - 164 : xx + 12))
        ctx.fill(
          Path(roundedRect: CGRect(x: left, y: 5, width: 152, height: 64), cornerRadius: 7),
          with: .color(panel))
        let heading =
          values
          ? "Weight \(anchor+i)" : String(format: "Bin %.4g", peak * (Float(i) + 0.5 - 48) / 48)
        for (n, pair) in [
          (heading, Color.white), ("Source   " + String(format: "%.6g", x[i]), blue),
          ("Decoded  " + String(format: "%.6g", y[i]), mint),
        ].enumerated() {
          ctx.draw(
            Text(pair.0).font(.system(size: 11, design: .monospaced)).foregroundColor(pair.1),
            at: CGPoint(x: left + 10, y: 20 + CGFloat(n) * 17), anchor: .leading)
        }
      }
    }.onContinuousHover { phase in
      switch phase {
      case .active(let point): cursor = point.x
      case .ended: cursor = nil
      }
    }
  }
}
