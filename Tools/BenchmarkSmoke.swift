import Foundation

actor Recorder {
  var rows: [Int: BenchRow] = [:]
  var started = false
  let count: Int
  init(_ count: Int) { self.count = count }
  func receive(_ event: BenchEvent) {
    switch event {
    case .stage(let name):
      print(name)
      if name.contains("Starting") {
        precondition(rows.count == count && rows.values.allSatisfy { $0.status == "Ready" })
        started = true
      }
    case .row(let r):
      if r.status == "Quantizing" && rows[r.id]?.status != "Queued"
        && rows[r.id]?.status != "Quantizing"
      {
        return
      }
      if !r.trials.isEmpty { precondition(started) }
      rows[r.id] = r
      if let failure = r.failure { print("FAILED", r.id, failure) }
      if r.status == "Done" {
        print(
          r.id, r.model, r.recipe, r.trials.count, r.trials[0].promptTokens, r.prefill!, r.decode!,
          r.trials[0].text.prefix(65))
      }
    }
  }
  func check() throws {
    guard started, rows.count == count,
      rows.values.allSatisfy({
        $0.status == "Done" && $0.trials.count == 2
          && $0.trials.allSatisfy { $0.promptTokens > 0 && $0.decodeTokens == 32 }
          && ($0.decode ?? 0) > 0 && ($0.prefill ?? 0) > 0
      })
    else { throw Problem("Incomplete test run") }
  }
}

@main struct BenchmarkSmoke {
  static func main() async {
    do { try await exercise() } catch {
      print(error.localizedDescription)
      exit(1)
    }
  }
  static func exercise() async throws {
    setbuf(stdout, nil)
    let args = CommandLine.arguments
    guard args.count >= 3 else {
      throw Problem("Pass Python executable and at least one local checkpoint.")
    }
    let models = try args.dropFirst(2).map { try BenchmarkModel(Model(URL(fileURLWithPath: $0))) }
    let recipes = [
      Recipe(), Recipe(precision: 6), Recipe(precision: 8), Recipe(mode: .mxfp4),
      Recipe(mode: .nvfp4),
    ]
    let req = BenchmarkRequest(
      models: models, recipes: recipes, prompt: "Explain why the sky looks blue.", chat: true,
      steps: 32, repeats: 2, python: URL(fileURLWithPath: args[1]),
      script: URL(fileURLWithPath: "Runtime/server.py"))
    let log = Recorder(req.rows.count)
    try await BenchmarkRunner.run(req) { await log.receive($0) }
    try await log.check()
  }
}
