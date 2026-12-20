import Foundation
import Metal
import simd

struct Sample {
  let original: [Float]
  let decoded: [Float]
  let histogram: ([Float], [Float], Float)
  let rmse: Double
  init(original x: [Float], decoded y: [Float]) {
    original = x
    decoded = y
    rmse = sqrt(
      zip(original, decoded).reduce(0.0) { total, pair in
        let d = Double(pair.0) - Double(pair.1)
        return total + d * d
      } / Double(original.count))
    // Symmetric bins, same range and vertical scale for both traces.
    let magnitudes = (x + y).map(abs).sorted()
    let quantile = magnitudes[magnitudes.count * 999 / 1000]
    let peak = max(quantile > 0 ? quantile : magnitudes.last!, 1e-12)
    func bins(_ a: [Float]) -> [Float] {
      var result = [Float](repeating: 0, count: 96)
      for v in a { result[max(0, min(95, Int((min(1, max(-1, v / peak)) + 1) * 48)))] += 1 }
      return result
    }
    histogram = (bins(x), bins(y), peak)
  }
}

final class Engine {
  static let capacity = 4096 * 256
  // The generated Metal kernels each address at most 4,096 x 256 elements.
  // Rebind aligned windows to issue several kernel pairs in one command.
  private let batchCapacity: Int
  let recipe: Recipe
  private let queue: MTLCommandQueue
  private let parameters, pack: MTLComputePipelineState
  private let input, scales, biases, packed, fault: MTLBuffer
  private var values: UnsafeMutablePointer<Float> {
    input.contents().assumingMemoryBound(to: Float.self)
  }

  init(_ r: Recipe, batchSize: Int = 8) throws {
    precondition((1...16).contains(batchSize))
    batchCapacity = batchSize * Self.capacity
    recipe = r
    guard let gpu = MTLCreateSystemDefaultDevice(), let q = gpu.makeCommandQueue() else {
      throw Problem("A Metal GPU is required.")
    }
    queue = q
    guard let url = Bundle.main.url(forResource: r.key, withExtension: "metal") else {
      throw Problem("Missing Gradus kernels for \(r.key).")
    }
    let options = MTLCompileOptions()
    options.mathMode = .safe
    let lib = try gpu.makeLibrary(
      source: String(contentsOf: url, encoding: .utf8), options: options)
    func pipeline(_ name: String) throws -> MTLComputePipelineState {
      guard let f = lib.makeFunction(name: name) else { throw Problem("Missing kernel \(name).") }
      return try gpu.makeComputePipelineState(function: f)
    }
    parameters = try pipeline("parameters")
    pack = try pipeline("packWeights")
    func buffer(_ n: Int) throws -> MTLBuffer {
      guard let b = gpu.makeBuffer(length: n, options: .storageModeShared) else {
        throw Problem("Unable to allocate \(n) GPU bytes.")
      }
      return b
    }
    input = try buffer(batchCapacity * 4)
    scales = try buffer(batchCapacity / r.group * 4)
    biases = try buffer(scales.length)
    packed = try buffer(batchCapacity / 8 * r.bits)
    fault = try buffer(32)
  }

  private func load(_ f: FileHandle, _ base: Int, _ t: Tensor, _ offset: Int, _ n: Int) throws
    -> Float
  {
    let width = t.length / t.count
    let data = try f.bytes(base + t.start + offset * width, n * width)
    let dst = input.contents()
    // Every encoded group is a multiple of eight. Comparing the unsigned
    // magnitudes keeps all NaNs above infinity, including signaling NaNs.
    precondition(n.isMultiple(of: 8))
    let bf16 = t.dtype == "BF16"
    let peak: Float = data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
      var maximum = SIMD8<UInt32>.zero
      for i in stride(from: 0, to: n, by: 8) {
        let bits: SIMD8<UInt32>
        if width == 4 {
          bits = raw.loadUnaligned(fromByteOffset: 4 * i, as: SIMD8<UInt32>.self)
        } else {
          let half = raw.loadUnaligned(fromByteOffset: 2 * i, as: SIMD8<UInt16>.self)
          if bf16 {
            bits = SIMD8<UInt32>(truncatingIfNeeded: half) &<< 16
          } else {
            let wide = SIMD8<Float>(unsafeBitCast(half, to: SIMD8<Float16>.self))
            bits = unsafeBitCast(wide, to: SIMD8<UInt32>.self)
          }
        }
        maximum = simd_max(maximum, bits & 0x7fff_ffff)
        dst.storeBytes(of: bits, toByteOffset: i * 4, as: SIMD8<UInt32>.self)
      }
      return Float(bitPattern: maximum.max())
    }
    if !peak.isFinite {
      for i in 0..<n where !values[i].isFinite {
        throw Problem("Non-finite value in \(t.name) at \(offset+i).")
      }
    }
    return peak
  }

  // The stage record starts with the scalar arguments followed by KIR extents in buffer order.
  private func dispatch(_ n: Int, _ global: Float) throws {
    guard let command = queue.makeCommandBuffer(), let enc = command.makeComputeCommandEncoder()
    else { throw Problem("Cannot start Metal command.") }
    memset(fault.contents(), 0, fault.length)
    let r = recipe
    let bits = r.bits
    let group = r.group
    for start in stride(from: 0, to: n, by: Self.capacity) {
      let end = min(start + Self.capacity, n)
      let rows = (end - start + 255) / 256
      let columns = bits * 8
      let groups = 256 / group
      memset(input.contents() + end * 4, 0, (rows * 256 - (end - start)) * 4)
      func run(
        _ pipeline: MTLComputePipelineState, _ buffers: [MTLBuffer], _ stage: [UInt32], _ width: Int
      ) {
        enc.setComputePipelineState(pipeline)
        for (i, b) in buffers.enumerated() {
          let offset: Int
          if b === input {
            offset = start * 4
          } else if b === packed {
            offset = start / 8 * bits
          } else {
            offset = start / group * (r.affine ? 4 : 1)
          }
          enc.setBuffer(b, offset: offset, index: i)
        }
        stage.withUnsafeBytes {
          enc.setBytes($0.baseAddress!, length: $0.count, index: buffers.count)
        }
        enc.setBuffer(fault, offset: 0, index: buffers.count + 1)
        enc.dispatchThreadgroups(
          MTLSize(width: (rows * width + 127) / 128, height: 1, depth: 1),
          threadsPerThreadgroup: MTLSize(width: 128, height: 1, depth: 1))
      }
      if r.affine {
        run(
          parameters, [input, scales, biases],
          [bits, group, r.scaleMode, rows, 256, rows, groups, groups].map(UInt32.init), groups)
        run(
          pack, [input, scales, biases, packed],
          [bits, group, rows, 256, groups, groups, rows, columns].map(UInt32.init), columns)
      } else {
        let prefix = r.mode == .nvfp4 ? [global.bitPattern, UInt32(group)] : [UInt32(group)]
        run(
          parameters, [input, scales], prefix + [rows, 256, rows, groups / 4].map(UInt32.init),
          groups / 4)
        run(
          pack, [input, scales, packed],
          prefix + [rows, 256, groups / 4, rows, columns].map(UInt32.init), columns)
      }
    }
    enc.endEncoding()
    command.commit()
    command.waitUntilCompleted()
    if let error = command.error { throw error }
    guard fault.contents().load(as: UInt32.self) == 0 else {
      throw Problem("Gradus reported an out-of-bounds GPU access.")
    }
  }

  private func globalScale(_ f: FileHandle, _ base: Int, _ t: Tensor) throws -> Float {
    guard recipe.mode == .nvfp4 else { return 1 }
    var peak: Float = 0
    for offset in stride(from: 0, to: t.count, by: batchCapacity) {
      try Task.checkCancellation()
      peak = max(peak, try load(f, base, t, offset, min(t.count - offset, batchCapacity)))
    }
    // gradus:quant/quantize.nvfp4_global_scale_for_absmax
    return peak == 0 ? 1 : max(1e-30, peak / 1536)
  }

  // Decode the actual packed words independently for the interactive preview.
  func preview(_ model: Model, _ t: Tensor) throws -> Sample {
    let f = try FileHandle(forReadingFrom: model.url)
    defer { try? f.close() }
    guard try FileStamp(f) == model.stamp else {
      throw Problem("The input changed. Please reopen it.")
    }
    let gs = try globalScale(f, model.base, t)
    let n = min(65536, t.count)
    _ = try load(f, model.base, t, 0, n)
    try dispatch(n, gs)
    let words = packed.contents().assumingMemoryBound(to: UInt32.self)
    let codes = scales.contents().assumingMemoryBound(to: UInt8.self)
    let s = scales.contents().assumingMemoryBound(to: Float.self)
    let b = biases.contents().assumingMemoryBound(to: Float.self)
    let r = recipe
    let levels: [Float] = [0, 0.5, 1, 1.5, 2, 3, 4, 6]
    var decoded = [Float]()
    for i in 0..<n {
      let bit = i * r.bits
      let wi = bit / 32
      let shift = bit % 32
      var q = words[wi] >> shift
      if shift + r.bits > 32 { q |= words[wi + 1] << (32 - shift) }
      q &= (1 << r.bits) - 1
      let g = i / r.group
      if r.affine {
        decoded.append(Float(q) * s[g] + b[g])
        continue
      }
      let code = UInt32(codes[g])
      let scale: Float
      if r.mode == .mxfp4 {
        scale = Float(bitPattern: code == 0 ? 4_194_304 : code << 23)
      } else {
        let e = code >> 3
        let m = code & 7
        scale = gs * (e == 0 ? Float(m) / 512 : Float(bitPattern: ((e + 120) << 23) | (m << 20)))
      }
      decoded.append(levels[Int(q & 7)] * (q >= 8 ? -scale : scale))
    }
    guard decoded.allSatisfy(\.isFinite) else {
      throw Problem("Reconstruction overflow in \(t.name).")
    }
    return Sample(original: Array(UnsafeBufferPointer(start: values, count: n)), decoded: decoded)
  }

  func convert(_ plan: Plan, to url: URL, progress: (Double, String) -> Void) throws {
    guard recipe == plan.recipe, plan.converted > 0 else {
      throw Problem("No eligible weights for this recipe.")
    }
    let fm = FileManager.default
    let tmp = url.deletingLastPathComponent().appendingPathComponent(".quanta-\(UUID().uuidString)")
    guard !fm.fileExists(atPath: url.path) else {
      throw Problem("Choose a new filename. Quanta never overwrites an existing file.")
    }
    let f = try FileHandle(forReadingFrom: plan.model.url)
    defer { try? f.close() }
    func unchanged() throws {
      guard try FileStamp(f) == plan.model.stamp else {
        throw Problem("The input changed. Please reopen it.")
      }
    }
    try unchanged()
    try plan.header.write(to: tmp, options: .withoutOverwriting)
    defer { try? fm.removeItem(at: tmp) }
    let dst = try FileHandle(forWritingTo: tmp)
    defer { try? dst.close() }
    let base = plan.model.base
    let total = Double(plan.model.size - base)
    for job in plan.jobs {
      let t = job.tensor
      try Task.checkCancellation()
      progress(Double(t.start) / total, t.name)
      func write(_ index: Int, _ offset: Int, _ data: Data) throws {
        let o = job.output[index]
        guard offset + data.count <= o.length else {
          throw Problem("Output size mismatch in \(o.name).")
        }
        try dst.seek(toOffset: UInt64(plan.header.count + o.start + offset))
        try dst.write(contentsOf: data)
      }
      if job.reason != nil {
        for pos in stride(from: 0, to: t.length, by: 4 << 20) {
          try Task.checkCancellation()
          try write(0, pos, f.bytes(base + t.start + pos, min(t.length - pos, 4 << 20)))
        }
        continue
      }
      var gs = try globalScale(f, base, t)
      if recipe.mode == .nvfp4 { try write(2, 0, withUnsafeBytes(of: &gs) { Data($0) }) }
      for pos in stride(from: 0, to: t.count, by: batchCapacity) {
        try Task.checkCancellation()
        try autoreleasepool {
          let n = min(batchCapacity, t.count - pos)
          _ = try load(f, base, t, pos, n)
          try dispatch(n, gs)
          try write(
            0, pos / 8 * recipe.bits, Data(bytes: packed.contents(), count: n / 8 * recipe.bits))
          let count = n / recipe.group
          let g = pos / recipe.group
          if recipe.affine {
            for (i, buf) in [scales, biases].enumerated() {
              let floats = buf.contents().assumingMemoryBound(to: Float.self)
              if recipe.scaleBytes == 4 {
                guard UnsafeBufferPointer(start: floats, count: count).allSatisfy(\.isFinite) else {
                  throw Problem("F32 overflow in \(t.name).")
                }
                try write(i + 1, g * 4, Data(bytes: floats, count: count * 4))
                continue
              }
              var data = Data(count: count * 2)
              try data.withUnsafeMutableBytes { raw in
                let dst = raw.bindMemory(to: UInt16.self)
                for j in 0..<count {
                  guard floats[j].isFinite else {
                    throw Problem("\(recipe.scaleType) overflow in \(t.name).")
                  }
                  dst[j] =
                    recipe.scaleType == "BF16"
                    ? UInt16(floats[j].bitPattern >> 16) : Float16(floats[j]).bitPattern
                }
              }
              try write(i + 1, g * 2, data)
            }
          } else {
            try write(1, g, Data(bytes: scales.contents(), count: count))
          }
          progress(Double(t.start + (pos + n) * (t.length / t.count)) / total, t.name)
        }
      }
    }
    try unchanged()
    try dst.synchronize()
    try dst.close()
    let result = try Model(tmp)
    guard result.size == plan.size,
      result.tensors.count == plan.jobs.reduce(0, { $0 + $1.output.count })
    else { throw Problem("The exported file failed validation.") }
    try Task.checkCancellation()
    try fm.moveItem(at: tmp, to: url)
  }
}
