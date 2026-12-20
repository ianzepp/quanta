import Foundation

struct BenchmarkModel: Identifiable {
  let model: Model
  let dtype: String
  var id: URL { model.url }
  var title: String {
    if folder.deletingLastPathComponent().lastPathComponent == "mlx"
      && ["f16", "bf16", "f32"].contains(model.title.lowercased())
    {
      return folder.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
    }
    return model.title
  }
  var name: String { title + " · " + dtype }
  var folder: URL { id.deletingLastPathComponent() }

  init(_ model: Model) throws {
    self.model = model
    let folder = model.url.deletingLastPathComponent()
    let fm = FileManager.default
    guard fm.isReadableFile(atPath: folder.appendingPathComponent("config.json").path),
      ["tokenizer.json", "tokenizer.model"].contains(where: {
        fm.isReadableFile(atPath: folder.appendingPathComponent($0).path)
      })
    else {
      throw Problem("Choose a complete model with config.json and a tokenizer beside its weights.")
    }
    let json = try Data(contentsOf: folder.appendingPathComponent("config.json"))
    guard let config = try JSONSerialization.jsonObject(with: json) as? [String: Any],
      config["model_type"] is String, config["model_file"] == nil,
      config["quantization"] is NSNull || config["quantization"] == nil,
      config["quantization_config"] is NSNull || config["quantization_config"] == nil
    else { throw Problem("Choose an unquantized model with a built-in MLX-LM architecture.") }
    if let arch = (config["architectures"] as? [String])?.first,
      !arch.contains("CausalLM") && !arch.contains("LMHeadModel")
    {
      throw Problem("\(arch) is not a causal language model.")
    }
    guard
      let first = model.tensors.filter({ $0.name.hasSuffix(".weight") && $0.shape.count == 2 }).max(
        by: { $0.length < $1.length }),
      ["F32", "F16", "BF16"].contains(first.dtype)
    else { throw Problem("Expected floating-point language model weights.") }
    self.dtype = first.dtype
  }
}

struct Measurement: Codable {
  let promptTokens: Int
  let decodeTokens: Int
  let prefillSeconds: Double
  let decodeSeconds: Double
  let text: String
  var prefill: Double { Double(promptTokens) / prefillSeconds }
  var decode: Double { Double(decodeTokens) / decodeSeconds }
}

struct BenchRow: Identifiable, Encodable {
  let id: Int
  let model: String
  let target: String
  let recipe: String
  let inputBytes: Int
  var status = "Queued"
  var bytes: Int?
  var conversionSeconds: Double?
  var trials: [Measurement] = []
  var failure: String?
  var progress: Double = 0
  var prefill: Double? { median(trials.map(\.prefill)) }
  var decode: Double? { median(trials.map(\.decode)) }
  private func median(_ rates: [Double]) -> Double? {
    guard !rates.isEmpty else { return nil }
    let sorted = rates.sorted()
    return (sorted[(rates.count - 1) / 2] + sorted[rates.count / 2]) / 2
  }
}

struct BenchmarkRequest {
  let models: [BenchmarkModel]
  let recipes: [Recipe]
  let prompt: String
  let chat: Bool
  let steps: Int
  let repeats: Int
  let python: URL
  let script: URL
  var pairs: [(BenchmarkModel, Recipe)] { models.flatMap { m in recipes.map { (m, $0) } } }
  var rows: [BenchRow] {
    pairs.enumerated().map { i, pair in
      BenchRow(
        id: i, model: pair.0.name, target: pair.1.title, recipe: pair.1.key,
        inputBytes: pair.0.model.size)
    }
  }
}

enum BenchEvent {
  case stage(String)
  case row(BenchRow)
}

private struct JobSpec: Encodable {
  let folder: String
  let dtype: String
  let key: String
  let mode: String
  let groupSize: Int
  let bits: Int
}

// This process exclusively serves the current run. No global server or shared model cache.
private final class InferenceService {
  private struct Ready: Decodable {
    let port: Int
    let auth: String
  }
  private struct Load: Encodable {
    let id: Int
    let prompt: String
    let chat: Bool
    let steps: Int
  }
  private struct Loaded: Decodable { let loaded: Int }
  private struct Failure: Decodable { let error: String }
  private let process = Process()
  private let lifetime = Pipe()
  private var ready: Ready?
  private let session: URLSession
  private let folder: URL

  init(_ request: BenchmarkRequest, folder: URL) {
    self.folder = folder
    process.executableURL = request.python
    process.arguments = ["-I", "-B", request.script.path, folder.path]
    process.standardInput = lifetime
    process.standardOutput = FileHandle.nullDevice
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.httpCookieStorage = nil
    config.connectionProxyDictionary = [:]
    config.timeoutIntervalForRequest = 300
    config.timeoutIntervalForResource = 600
    session = URLSession(configuration: config)
  }

  func start() async throws {
    let log = folder.appendingPathComponent("startup.log")
    try Data().write(to: log)
    let handle = try FileHandle(forWritingTo: log)
    defer { try? handle.close() }
    process.standardError = handle
    try process.run()
    let path = folder.appendingPathComponent("ready.json")
    for _ in 0..<600 {
      try Task.checkCancellation()
      if !process.isRunning {
        let detail = (try? String(contentsOf: log, encoding: .utf8))?.split(separator: "\n").last
        throw Problem(
          "MLX server stopped. \(detail.map(String.init) ?? "Check the Python environment.")")
      }
      if FileManager.default.fileExists(atPath: path.path) {
        ready = try JSONDecoder().decode(Ready.self, from: Data(contentsOf: path))
        return
      }
      try await Task.sleep(for: .milliseconds(100))
    }
    throw Problem("MLX server did not start within 60 seconds.")
  }

  func stop() {
    session.invalidateAndCancel()
    try? lifetime.fileHandleForWriting.close()
    if process.isRunning {
      process.terminate()
      process.waitUntilExit()
    }
  }

  private func post<T: Decodable>(_ endpoint: String, _ payload: some Encodable) async throws -> T {
    guard let ready, process.isRunning,
      let url = URL(string: "http://127.0.0.1:\(ready.port)/\(endpoint)")
    else { throw Problem("Inference server stopped.") }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.httpBody = try JSONEncoder().encode(payload)
    request.setValue(ready.auth, forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let (data, response) = try await session.data(for: request)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw Problem(
        (try? JSONDecoder().decode(Failure.self, from: data))?.error
          ?? "Inference server rejected the request.")
    }
    return try JSONDecoder().decode(T.self, from: data)
  }
  func load(_ id: Int, _ req: BenchmarkRequest) async throws {
    let result: Loaded = try await post(
      "load", Load(id: id, prompt: req.prompt, chat: req.chat, steps: req.steps))
    guard result.loaded == id else { throw Problem("Unexpected model loaded.") }
  }
  func trial(_ id: Int) async throws -> Measurement {
    try await post("trial", ["id": id])
  }
}

enum BenchmarkRunner {
  static func run(_ req: BenchmarkRequest, event: @escaping @Sendable (BenchEvent) async -> Void)
    async throws
  {
    guard !req.models.isEmpty, !req.recipes.isEmpty,
      !req.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      req.steps > 0, req.repeats > 0
    else { throw Problem("Select models, quantizations and a prompt.") }
    let fm = FileManager.default
    guard fm.isExecutableFile(atPath: req.python.path), fm.isReadableFile(atPath: req.script.path)
    else { throw Problem("Choose a Python interpreter with mlx-lm installed.") }
    // Discover dependencies before doing expensive work. Only the server imports MLX.
    let check = Process()
    check.executableURL = req.python
    check.arguments = [
      "-I", "-B", "-c",
      "import importlib.util as u,sys; sys.exit(not all(u.find_spec(m) for m in ('mlx','mlx_lm','transformers')))",
    ]
    check.standardOutput = FileHandle.nullDevice
    check.standardError = FileHandle.nullDevice
    try check.run()
    defer { if check.isRunning { check.terminate() } }
    for _ in 0..<100 {
      if !check.isRunning { break }
      try await Task.sleep(for: .milliseconds(100))
    }
    guard !check.isRunning, check.terminationStatus == 0 else {
      throw Problem(
        "The selected Python needs mlx, mlx-lm and transformers. Choose an MLX environment before starting."
      )
    }
    let root = fm.temporaryDirectory.appendingPathComponent(
      "Quanta-\(UUID().uuidString)", isDirectory: true)
    try fm.createDirectory(
      at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    defer { try? fm.removeItem(at: root) }
    let pairs = req.pairs
    var rows = req.rows
    let specs = pairs.map { model, r in
      JobSpec(
        folder: model.folder.path, dtype: model.dtype, key: r.key, mode: r.mode.rawValue,
        groupSize: r.group, bits: r.bits)
    }
    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    try encoder.encode(specs).write(to: root.appendingPathComponent("jobs.json"))
    await event(.stage("Planning"))
    var required: Int64 = 0
    for (i, (source, recipe)) in pairs.enumerated() {
      try Task.checkCancellation()
      do {
        let plan = try Plan(source.model, recipe)
        guard plan.converted > 0 else { throw Problem("No eligible matrices for \(recipe.key).") }
        guard required <= Int64.max - Int64(plan.size) else {
          throw Problem("Batch exceeds capacity.")
        }
        required += Int64(plan.size)
        rows[i].bytes = plan.size
      } catch {
        rows[i].status = "Failed"
        rows[i].failure = error.localizedDescription
      }
      await event(.row(rows[i]))
    }
    if let free = try root.resourceValues(forKeys: [.volumeAvailableCapacityKey])
      .volumeAvailableCapacity,
      required > free
    {
      throw Problem(
        "Conversion needs \(Int(required).bytesText) of temporary space. Select fewer targets.")
    }
    // Phase one must finish for every pair before MLX starts or loads a model.
    for (i, (source, recipe)) in pairs.enumerated() where rows[i].failure == nil {
      try Task.checkCancellation()
      await event(.stage("Quantizing \(i+1) of \(rows.count)"))
      rows[i].status = "Quantizing"
      await event(.row(rows[i]))
      do {
        let plan = try Plan(source.model, recipe)
        let start = ContinuousClock.now
        let row = rows[i]
        let file = root.appendingPathComponent("\(i).safetensors")
        let engine = try Engine(recipe)
        var last = Date.distantPast
        try engine.convert(plan, to: file) { fraction, _ in
          guard Date().timeIntervalSince(last) >= 0.12 else { return }
          last = Date()
          var current = row
          current.progress = fraction
          Task { [current] in await event(.row(current)) }
        }
        let elapsed = start.duration(to: .now).components
        rows[i].conversionSeconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) * 1e-18
        rows[i].progress = 1
        rows[i].status = "Ready"
      } catch {
        try Task.checkCancellation()
        rows[i].failure = error.localizedDescription
        rows[i].status = "Failed"
      }
      await event(.row(rows[i]))
    }
    try Task.checkCancellation()
    guard rows.contains(where: { $0.status == "Ready" }) else {
      throw Problem("No quantizations succeeded. Select a row for details.")
    }
    await event(.stage("Starting local MLX server"))
    let service = InferenceService(req, folder: root)
    defer { service.stop() }
    try await service.start()
    for i in rows.indices where rows[i].failure == nil {
      try Task.checkCancellation()
      await event(.stage("Benchmarking \(i+1) of \(rows.count)"))
      do {
        rows[i].status = "Warming up"
        await event(.row(rows[i]))
        try await service.load(i, req)
        for j in 1...req.repeats {
          try Task.checkCancellation()
          rows[i].status = "Trial \(j)/\(req.repeats)"
          await event(.row(rows[i]))
          let result = try await service.trial(i)
          guard result.promptTokens > 0, result.decodeTokens == req.steps,
            result.prefillSeconds > 0, result.decodeSeconds > 0
          else { throw Problem("Invalid timing receipt.") }
          rows[i].trials.append(result)
        }
        rows[i].status = "Done"
      } catch {
        try Task.checkCancellation()
        rows[i].failure = error.localizedDescription
        rows[i].status = "Failed"
      }
      await event(.row(rows[i]))
    }
  }
}
