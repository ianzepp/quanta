import Foundation

@main struct Checks {
  static func expectRejection(_ text: String, _ body: () throws -> Void) throws {
    do {
      try body()
    } catch {
      guard error.localizedDescription.contains(text) else { throw error }
      return
    }
    throw Problem("Accepted invalid case \(text)")
  }
  // Exercise the final partial window, the second binding of each Metal buffer,
  // and the NVFP4 maximum in a window after the first one.
  static func checkBatches(in dir: URL) throws {
    let count = Engine.capacity * 2 + 128
    let recipes = [
      Recipe(), Recipe(precision: 6, groupSize: 32, scaleType: "F16"),
      Recipe(precision: 8, groupSize: 128, scaleType: "F32"),
      Recipe(mode: .mxfp4), Recipe(mode: .nvfp4),
    ]
    for dtype in ["BF16", "F16", "F32"] {
      let url = dir.appendingPathComponent("\(dtype).safetensors")
      let bytes = dtype == "F32" ? 4 : 2
      let header = Data(
        """
        {"pad":{"dtype":"U8","shape":[1],"data_offsets":[0,1]},"x.weight":{"dtype":"\(dtype)","shape":[\(count/128),128],"data_offsets":[1,\(1+count*bytes)]}}
        """.utf8)
      var length = UInt64(header.count)
      var data = withUnsafeBytes(of: &length) { Data($0) } + header
      data.append(7)
      var values = (0..<count).map { Float(($0 % 127) - 63) / 128 }
      values[Engine.capacity + 31] = -12
      if bytes == 4 {
        values.withUnsafeBytes { data.append(contentsOf: $0) }
      } else {
        let halves = values.map {
          dtype == "BF16" ? UInt16($0.bitPattern >> 16) : Float16($0).bitPattern
        }
        halves.withUnsafeBytes { data.append(contentsOf: $0) }
      }
      try data.write(to: url)
      let model = try Model(url)
      for recipe in recipes {
        let plan = try Plan(model, recipe)
        var reference: Data?
        for size in [1, 2] {
          let dest = dir.appendingPathComponent("\(dtype)-\(recipe.key)-\(size)")
          try Engine(recipe, batchSize: size).convert(plan, to: dest) { _, _ in }
          let actual = try Data(contentsOf: dest)
          if let reference {
            precondition(actual == reference, "Batch mismatch \(recipe.key) \(dtype)")
          }
          reference = actual
        }
      }
      let last = data.count - bytes
      data[last + bytes - 1] = 0x7f
      data[last + bytes - 2] = 0xff
      try data.write(to: url)
      let bad = try Plan(Model(url), Recipe())
      try expectRejection("at \(count-1)") {
        try Engine(bad.recipe, batchSize: 2).convert(bad, to: dir.appendingPathComponent("invalid"))
        { _, _ in }
      }
    }
  }

  static func main() async throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let fm = FileManager.default
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    let url = dir.appendingPathComponent("test.safetensors")
    let out = dir.appendingPathComponent("out.safetensors")
    func fixture(_ end: Int = 4224, badValue: Bool = false, collision: Bool = false) throws {
      let sibling = collision ? "x.scales" : "x.bias"
      let header = Data(
        """
        {"x.weight":{"dtype":"F32","shape":[11,96],"data_offsets":[0,\(end)]},"\(sibling)":{"dtype":"U8","shape":[3],"data_offsets":[4224,4227]}}
        """.utf8)
      var n = UInt64(header.count)
      var blob = withUnsafeBytes(of: &n) { Data($0) } + header
      var a = [Float](repeating: 1.25, count: 1056)
      if badValue { a[1055] = .nan }
      blob.append(a.withUnsafeBytes { Data($0) })
      blob.append(contentsOf: [1, 2, 3])
      try blob.write(to: url)
    }
    let recipe = Recipe(precision: 6, groupSize: 32)
    let engine = try Engine(recipe)
    try fixture(4223)
    try expectRejection("Invalid data range") { _ = try Model(url) }
    try fixture(collision: true)
    try expectRejection("Conflicting output") { _ = try Plan(Model(url), recipe) }
    try fixture(badValue: true)
    try expectRejection("Non-finite") {
      try engine.convert(Plan(Model(url), recipe), to: out) { _, _ in }
    }
    try fixture()
    let stale = try Plan(Model(url), recipe)
    try fm.setAttributes(
      [.modificationDate: Date(timeIntervalSince1970: 10)], ofItemAtPath: url.path)
    try expectRejection("input changed") { try engine.convert(stale, to: out) { _, _ in } }
    let plan = try Plan(Model(url), recipe)
    let incompatible = try Plan(plan.model, Recipe(groupSize: 64))
    precondition(incompatible.converted == 0)
    try expectRejection("No eligible") {
      try Engine(incompatible.recipe).convert(incompatible, to: out) { _, _ in }
    }
    try expectRejection("new filename") { try engine.convert(plan, to: url) { _, _ in } }
    let task = Task.detached {
      try Engine(recipe).convert(plan, to: out) { _, _ in
        withUnsafeCurrentTask { $0?.cancel() }
      }
    }
    do {
      try await task.value
      throw Problem("Cancelled export completed")
    } catch is CancellationError {}
    let contents = try fm.contentsOfDirectory(atPath: dir.path)
    precondition(contents == [url.lastPathComponent])
    let sample = try engine.preview(plan.model, plan.jobs[0].tensor)
    precondition(sample.rmse == 0)
    try engine.convert(plan, to: out) { _, _ in }
    let result = try Model(out)
    precondition(result.size == plan.size && result.tensors.count == 4)
    let data = try Data(contentsOf: out)
    precondition(data.suffix(3) == Data([1, 2, 3]))
    try expectRejection("already contains packed") { _ = try Plan(result, recipe) }
    try checkBatches(in: dir)
    print("15 multi-window comparisons and all three last-lane non-finite rejections passed")
    print(
      "Passed malformed input, collision, non-finite, alignment, overwrite, cancellation, partial strip, copying and packed input checks"
    )
  }
}
