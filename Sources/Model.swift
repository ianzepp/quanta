import Foundation

struct Problem: LocalizedError {
  let errorDescription: String?
  init(_ message: String) { errorDescription = message }
}

enum Mode: String, CaseIterable, Identifiable {
  case affine, mxfp4, nvfp4
  var id: String { rawValue }
  var title: String { self == .affine ? "Affine" : rawValue.uppercased() }
}

struct Recipe: Hashable {
  var mode = Mode.affine
  var precision = 4
  var groupSize = 64
  var scaleType = "BF16"
  var scaleBytes: Int { affine ? (scaleType == "F32" ? 4 : 2) : 1 }
  var scaleMode: Int { scaleType == "F32" ? 0 : (scaleType == "F16" ? 2 : 1) }
  var embeddings = true
  var head = false
  var affine: Bool { mode == .affine }
  var bits: Int { affine ? precision : 4 }
  var group: Int { affine ? groupSize : (mode == .nvfp4 ? 16 : 32) }
  var key: String {
    let suffix = scaleType == "BF16" ? "" : "-" + scaleType.lowercased()
    return affine ? "affine-\(bits)-\(group)" + suffix : mode.rawValue
  }
  var title: String { affine ? "Affine \(bits)-bit" : mode.title }
  var bpw: Double { Double(bits) + Double(affine ? scaleBytes * 16 : 8) / Double(group) }
  var scale: String { affine ? scaleType : (mode == .nvfp4 ? "E4M3 + F32" : "E8M0") }
  func reason(_ t: Tensor) -> String? {
    guard ["F32", "BF16", "F16"].contains(t.dtype) else { return "Other dtype" }
    guard t.shape.count == 2, t.name.hasSuffix(".weight") else {
      return "Non-matrix weight or auxiliary tensor"
    }
    let name = t.name.lowercased()
    if name.contains("norm") { return "Normalization" }
    if !embeddings
      && (["embed_tokens", "tok_embeddings", "embeddings", "wte.", "wpe."].contains(
        where: name.contains) || name == "shared.weight")
    {
      return "Embedding"
    }
    if !head && (name.contains("lm_head") || name == "output.weight") { return "Output head" }
    if t.count < 1024 { return "Under 1,024 weights" }
    if t.shape[1] % group != 0 { return "Width must divide into groups of \(group)" }
    return nil
  }
}

struct Tensor: Identifiable {
  let name: String
  let dtype: String
  let shape: [Int]
  let start: Int
  let length: Int
  var id: String { name }
  var count: Int { length / Self.widths[dtype]! }
  var dimensions: String {
    shape.isEmpty ? "Scalar" : shape.map(String.init).joined(separator: " × ")
  }
  static let widths = [
    "BOOL": 1, "U8": 1, "I8": 1, "F8_E4M3": 1, "F8_E5M2": 1, "F8_E8M0": 1, "F16": 2, "BF16": 2,
    "I16": 2, "U16": 2, "F32": 4, "I32": 4, "U32": 4, "F64": 8, "I64": 8, "U64": 8, "C64": 8,
  ]
}

extension FileHandle {
  func bytes(_ offset: Int, _ size: Int) throws -> Data {
    try seek(toOffset: UInt64(offset))
    guard let data = try read(upToCount: size), data.count == size else {
      throw Problem("Short read. Check that the entire file is available.")
    }
    return data
  }
}

// Read the open descriptor so reopening a replaced file never reuses URL metadata.
struct FileStamp: Equatable {
  let device: dev_t
  let inode: ino_t
  let seconds: Int
  let nanos: Int
  let size: Int64
  init(_ file: FileHandle) throws {
    var info = stat()
    guard fstat(file.fileDescriptor, &info) == 0 else {
      throw Problem("Cannot inspect source file.")
    }
    device = info.st_dev
    inode = info.st_ino
    seconds = info.st_mtimespec.tv_sec
    nanos = info.st_mtimespec.tv_nsec
    size = info.st_size
  }
}
struct Model {
  let url: URL
  let metadata: [String: String]
  let tensors: [Tensor]
  let size: Int
  let base: Int
  let stamp: FileStamp
  var title: String {
    if metadata["source"] == "Synthetic demo weights" { return "Synthetic sample" }
    let stem = url.deletingPathExtension().lastPathComponent
    guard stem == "model" else { return stem }
    let parent = url.deletingLastPathComponent()
    if parent.lastPathComponent == "base-bf16" {
      return parent.deletingLastPathComponent().lastPathComponent
    }
    if parent.deletingLastPathComponent().lastPathComponent == "snapshots" {
      return parent.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
        .components(separatedBy: "--").last ?? stem
    }
    return parent.lastPathComponent
  }

  init(_ url: URL) throws {
    self.url = url
    let f = try FileHandle(forReadingFrom: url)
    defer { try? f.close() }
    stamp = try FileStamp(f)
    size = Int(try f.seekToEnd())
    let len = try f.bytes(0, 8).withUnsafeBytes { $0.loadUnaligned(as: UInt64.self) }
    guard len > 1, len <= 100_000_000, len <= size - 8 else {
      throw Problem("Invalid SafeTensors header length.")
    }
    base = Int(len) + 8
    let raw = try f.bytes(8, Int(len))
    guard raw.first == 123, var dict = try JSONSerialization.jsonObject(with: raw) as? [String: Any]
    else { throw Problem("Expected a SafeTensors JSON header.") }
    if let meta = dict.removeValue(forKey: "__metadata__") {
      guard let strings = meta as? [String: String] else { throw Problem("Invalid metadata.") }
      metadata = strings
    } else {
      metadata = [:]
    }
    func numbers(_ v: Any?) -> [Int]? {
      guard let a = v as? [NSNumber],
        a.allSatisfy({
          CFGetTypeID($0) != CFBooleanGetTypeID()
            && ["i", "q", "s"].contains(String(cString: $0.objCType)) && $0.int64Value >= 0
        })
      else { return nil }
      return a.map(\.intValue)
    }
    var entries = [Tensor]()
    for (name, item) in dict {
      guard let row = item as? [String: Any], let dtype = row["dtype"] as? String,
        var n = Tensor.widths[dtype], let dims = numbers(row["shape"]),
        let offsets = numbers(row["data_offsets"]), offsets.count == 2
      else { throw Problem("Invalid tensor or unsupported data type in \(name).") }
      for dim in dims {
        let (next, overflow) = n.multipliedReportingOverflow(by: dim)
        guard !overflow else { throw Problem("Shape overflow in \(name).") }
        n = next
      }
      guard offsets[1] <= size - base, offsets[1] - offsets[0] == n else {
        throw Problem("Invalid data range in \(name).")
      }
      entries.append(Tensor(name: name, dtype: dtype, shape: dims, start: offsets[0], length: n))
    }
    entries.sort { ($0.start, $0.length, $0.name) < ($1.start, $1.length, $1.name) }
    var pos = 0
    for t in entries {
      guard t.start == pos else { throw Problem("Overlapping or missing data near \(t.name).") }
      pos += t.length
    }
    guard pos == size - base, !entries.isEmpty else {
      throw Problem("Empty or incomplete checkpoint.")
    }
    tensors = entries
  }
}

struct Job: Identifiable {
  let tensor: Tensor
  let reason: String?
  let output: [Tensor]
  var id: String { tensor.id }
  var bytes: Int { output.reduce(0) { $0 + $1.length } }
}

struct Plan {
  let model: Model
  let recipe: Recipe
  let jobs: [Job]
  let header: Data
  let size: Int
  let converted: Int
  init(_ model: Model, _ recipe: Recipe) throws {
    self.model = model
    self.recipe = recipe
    var rows = [String: Any]()
    var list = [Job]()
    var pos = 0
    var meta = model.metadata
    guard meta["quanta.recipe"] == nil,
      !model.tensors.contains(where: { $0.dtype == "U32" && $0.name.hasSuffix(".weight") })
    else {
      throw Problem(
        "This checkpoint already contains packed weights. Open the original floating-point model.")
    }
    meta["quanta.recipe"] = recipe.key
    meta["quanta.scale"] = recipe.scale
    rows["__metadata__"] = meta
    for t in model.tensors {
      let reason = recipe.reason(t)
      var out = [Tensor]()
      func add(_ name: String, _ type: String, _ shape: [Int], _ length: Int) throws {
        guard rows[name] == nil, length <= Int.max - pos else {
          throw Problem("Conflicting output tensor or size overflow at \(name).")
        }
        out.append(Tensor(name: name, dtype: type, shape: shape, start: pos, length: length))
        rows[name] =
          ["dtype": type, "shape": shape, "data_offsets": [pos, pos + length]] as [String: Any]
        pos += length
      }
      if reason != nil {
        try add(t.name, t.dtype, t.shape, t.length)
      } else {
        let prefix = t.name.dropLast(6)
        let r = t.shape[0]
        let c = t.shape[1]
        let g = recipe.group
        try add(t.name, "U32", [r, c / 8 * recipe.bits / 4], t.count / 8 * recipe.bits)
        try add(
          prefix + "scales", recipe.affine ? recipe.scaleType : "U8", [r, c / g],
          t.count / g * recipe.scaleBytes)
        if recipe.affine {
          try add(prefix + "biases", recipe.scaleType, [r, c / g], t.count / g * recipe.scaleBytes)
        }
        if recipe.mode == .nvfp4 { try add(prefix + "global_scale", "F32", [1], 4) }
      }
      list.append(Job(tensor: t, reason: reason, output: out))
    }
    jobs = list
    converted = list.filter { $0.reason == nil }.count
    var json = try JSONSerialization.data(
      withJSONObject: rows, options: [.sortedKeys, .withoutEscapingSlashes])
    while json.count % 8 != 0 { json.append(32) }
    var n = UInt64(json.count)
    header = withUnsafeBytes(of: &n) { Data($0) } + json
    size = header.count + pos
  }
}

extension Int {
  var bytesText: String {
    if self < 1000 { return "\(self) B" }
    let i = self >= 1_000_000_000 ? 3 : (self >= 1_000_000 ? 2 : 1)
    let n = Double(self) / pow(1000, Double(i))
    return String(
      format: n >= 100 ? "%.0f %@" : (n >= 10 ? "%.1f %@" : "%.2f %@"), n,
      ["B", "KB", "MB", "GB"][i])
  }
}
