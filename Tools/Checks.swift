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
    print(
      "Passed malformed input, collision, non-finite, alignment, overwrite, cancellation, partial strip, copying and packed input checks"
    )
  }
}
