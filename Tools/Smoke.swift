import Foundation

@main struct Probe {
  static func main() throws {
    let a = CommandLine.arguments
    guard a.count >= 3 else { throw Problem("Specify the input and output directory.") }
    let m = try Model(URL(fileURLWithPath: a[1]))
    print(m.title, m.tensors.count)
    for mode in Mode.allCases {
      for bits in (mode == .affine ? [4, 6, 8] : [4]) {
        for group in (mode == .affine ? [32, 64, 128] : [64]) {
          for scale in (mode == .affine ? ["BF16", "F16", "F32"] : ["BF16"]) {
            let r = Recipe(mode: mode, precision: bits, groupSize: group, scaleType: scale)
            if a.count > 3 && a[3] != r.key { continue }
            let p = try Plan(m, r)
            let engine = try Engine(r)
            guard let job = p.jobs.first(where: { $0.reason == nil }) else {
              throw Problem("No eligible matrices for " + r.key)
            }
            let s = try engine.preview(m, job.tensor)
            print(r.key, p.converted, p.size, s.rmse, s.original.prefix(3), s.decoded.prefix(3))
            try engine.convert(p, to: URL(fileURLWithPath: a[2] + "/" + r.key + ".safetensors")) {
              _, _ in
            }
          }
        }
      }
    }
  }
}
