import SwiftUI
import UniformTypeIdentifiers

@MainActor final class BenchmarkState: ObservableObject {
  @Published var models: [BenchmarkModel] = []
  @Published var selected: Set<URL> = []
  @Published var targets: Set<String> = ["4-bit", "6-bit", "8-bit"]
  @Published var group = 64
  @Published var scale = "BF16"
  @Published var chat = true
  @Published var prompt =
    "Why does the sky appear blue during the day and red at sunset? Explain it in a few sentences."
  @Published var steps = 64
  @Published var repeats = 3
  @Published var rows: [BenchRow] = []
  @Published var focus: Int?
  @Published var phase = "Ready"
  @Published var running = false
  @Published var reading = false
  @Published var issue: String?
  @Published var python: URL
  private var snapshot: BenchmarkRequest?
  private var worker: Task<Void, Never>?
  private var runID = UUID()
  private var started: Date?
  let formats = ["4-bit", "6-bit", "8-bit", "MXFP4", "NVFP4"]
  var locked: Bool { running || reading }
  var count: Int { selected.count * targets.count }
  var pythonFound: Bool { FileManager.default.isExecutableFile(atPath: python.path) }
  var recipes: [Recipe] {
    formats.filter(targets.contains).map { name in
      switch name {
      case "NVFP4": return Recipe(mode: .nvfp4)
      case "MXFP4": return Recipe(mode: .mxfp4)
      default: return Recipe(precision: Int(name.prefix(1))!, groupSize: group, scaleType: scale)
      }
    }
  }
  var canRun: Bool {
    !locked && count > 0 && pythonFound
      && !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }
  var detail: BenchRow? {
    if let focus, rows.indices.contains(focus) { return rows[focus] }
    return rows.last(where: { !$0.trials.isEmpty || $0.failure != nil }) ?? rows.first
  }
  var completed: Int { rows.filter { $0.status == "Done" }.count }
  var originalPrompt: String? { snapshot?.prompt }
  init() {
    let fm = FileManager.default
    let fallback = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("Quanta/runtime/bin/python")
    python =
      UserDefaults.standard.string(forKey: "benchmarkPython").map { URL(fileURLWithPath: $0) }
      ?? fallback
  }

  func pickPython() {
    let p = NSOpenPanel()
    p.message = "Choose the Python executable in a virtual environment with mlx-lm installed."
    p.resolvesAliases = false
    if p.runModal() == .OK, let url = p.url {
      guard url.lastPathComponent.hasPrefix("python"),
        FileManager.default.isExecutableFile(atPath: url.path)
      else {
        issue = "Select an executable named python or python3."
        return
      }
      python = url
      UserDefaults.standard.set(url.path, forKey: "benchmarkPython")
    }
  }

  func seed(_ current: Model?) {
    guard !locked, models.isEmpty, let current, let source = try? BenchmarkModel(current) else {
      return
    }
    models = [source]
    selected.insert(source.id)
  }

  func choose() {
    guard !locked else { return }
    let p = NSOpenPanel()
    p.allowsMultipleSelection = true
    p.canChooseDirectories = true
    p.allowedContentTypes = [UTType(filenameExtension: "safetensors") ?? .data, .folder]
    p.message = "Choose single-file causal models with local config and tokenizer files."
    if p.runModal() == .OK { add(p.urls) }
  }

  func add(_ urls: [URL]) {
    guard !locked else { return }
    reading = true
    Task {
      defer { reading = false }
      var errors = [String]()
      for url in urls {
        let file = (url.hasDirectoryPath ? url.appendingPathComponent("model.safetensors") : url)
          .standardizedFileURL
        do {
          let source = try await Task.detached { try BenchmarkModel(Model(file)) }.value
          models.removeAll { $0.id == source.id }
          models.append(source)
          selected.insert(source.id)
        } catch { errors.append("\(url.lastPathComponent) — \(error.localizedDescription)") }
      }
      if !errors.isEmpty { issue = errors.joined(separator: "\n") }
    }
  }

  func start() {
    guard canRun else { return }
    guard let script = Bundle.main.url(forResource: "server", withExtension: "py") else {
      issue = "Missing bundled inference server."
      return
    }
    let request = BenchmarkRequest(
      models: models.filter { selected.contains($0.id) }, recipes: recipes, prompt: prompt,
      chat: chat, steps: steps, repeats: repeats, python: python, script: script)
    snapshot = request
    started = Date()
    rows = request.rows
    focus = nil
    phase = "Preparing"
    running = true
    let id = UUID()
    runID = id
    worker = Task.detached(priority: .userInitiated) { [weak self] in
      do {
        try await BenchmarkRunner.run(request) { [weak self] event in
          await self?.receive(event, id: id)
        }
        try Task.checkCancellation()
        await self?.finish(nil, cancelled: false)
      } catch { await self?.finish(error.localizedDescription, cancelled: Task.isCancelled) }
    }
  }
  private func receive(_ event: BenchEvent, id: UUID) {
    guard running, id == runID, phase != "Stopping" else { return }
    switch event {
    case .stage(let label): phase = label
    case .row(let r):
      if r.status == "Quantizing" {
        let old = rows[r.id]
        guard ["Queued", "Quantizing"].contains(old.status), old.progress <= r.progress else {
          return
        }
      }
      rows[r.id] = r
    }
  }
  private func finish(_ error: String?, cancelled: Bool) {
    for index in rows.indices where !["Done", "Failed"].contains(rows[index].status) {
      rows[index].status = cancelled ? "Cancelled" : "Skipped"
    }
    running = false
    worker = nil
    phase =
      cancelled
      ? "Cancelled"
      : (error == nil ? (completed == rows.count ? "Finished" : "Finished with errors") : "Stopped")
    if !cancelled { issue = error }
  }
  func cancel() {
    if running {
      phase = "Stopping"
      worker?.cancel()
    }
  }

  func stopForQuit() async {
    cancel()
    await worker?.value
  }

  func save() {
    guard let snapshot, let started, !running else { return }
    struct Summary: Encodable {
      let row: BenchRow
      let medianPrefillTokensPerSecond: Double?
      let medianDecodeTokensPerSecond: Double?
    }
    struct Report: Encodable {
      let started: Date
      let prompt: String
      let chatTemplate: Bool
      let decodeSteps: Int
      let repetitions: Int
      let results: [Summary]
    }
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "Quanta benchmark.json"
    panel.message = "Includes the prompt, generated answers and raw trial timings."
    if panel.runModal() == .OK, let url = panel.url {
      do {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let report = Report(
          started: started, prompt: snapshot.prompt, chatTemplate: snapshot.chat,
          decodeSteps: snapshot.steps, repetitions: snapshot.repeats,
          results: rows.map {
            Summary(
              row: $0, medianPrefillTokensPerSecond: $0.prefill,
              medianDecodeTokensPerSecond: $0.decode)
          })
        try encoder.encode(report).write(to: url, options: .atomic)
      } catch { issue = error.localizedDescription }
    }
  }
}
