import SwiftUI
import UniformTypeIdentifiers

@MainActor final class Workspace: ObservableObject {
  @Published var benchmark = false
  @Published var recipe = Recipe() {
    didSet { if oldValue != recipe, let model = plan?.model { prepare(model) } }
  }
  @Published var plan: Plan?
  @Published var selected: String? { didSet { inspect() } }
  @Published var sample: Sample?
  @Published var search = ""
  @Published var busy = false
  @Published var loading = false
  @Published var progress: Double = 0
  @Published var status = ""
  @Published var message: String?
  @Published var result: URL?
  @Published var previewIssue: String?
  private var previewTask: Task<Void, Never>?
  private var worker: Task<Void, Error>?
  private var revision = UUID()
  var current: Job? { plan?.jobs.first { $0.id == selected } }

  func start() {
    guard plan == nil, !loading else { return }
    if let path = CommandLine.arguments.dropFirst().first(where: { $0.hasSuffix(".safetensors") }) {
      open(URL(fileURLWithPath: path))
    } else if let path = UserDefaults.standard.string(forKey: "recent"),
      FileManager.default.isReadableFile(atPath: path)
    {
      open(URL(fileURLWithPath: path))
    } else {
      demo()
    }
  }
  func demo() {
    if let url = Bundle.main.url(forResource: "Sample", withExtension: "safetensors") { open(url) }
  }
  func choose() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [UTType(filenameExtension: "safetensors") ?? .data]
    panel.message = "Choose a floating-point SafeTensors checkpoint"
    if panel.runModal() == .OK, let url = panel.url { open(url) }
  }
  func open(_ url: URL) {
    guard !busy else { return }
    let ticket = UUID()
    revision = ticket
    loading = true
    Task {
      do {
        let model = try await Task.detached(priority: .userInitiated) { try Model(url) }.value
        guard ticket == revision else { return }
        let newPlan = try Plan(model, recipe)
        search = ""
        apply(newPlan, keepSelection: false)
        UserDefaults.standard.set(url.path, forKey: "recent")
      } catch {
        guard ticket == revision else { return }
        message = error.localizedDescription
      }
      loading = false
    }
  }
  func prepare(_ model: Model) {
    do { apply(try Plan(model, recipe), keepSelection: true) } catch {
      message = error.localizedDescription
      plan = nil
      selected = nil
    }
  }
  func apply(_ p: Plan, keepSelection: Bool) {
    result = nil
    status = ""
    plan = p
    let first = p.jobs.first { $0.reason == nil } ?? p.jobs.first
    if keepSelection, current?.reason == nil, current != nil {
      inspect()
    } else {
      selected = first?.id
    }
  }
  func inspect() {
    previewTask?.cancel()
    sample = nil
    previewIssue = nil
    guard let plan, let job = current, job.reason == nil else { return }
    previewTask = Task {
      do {
        try await Task.sleep(for: .milliseconds(70))
        let task = Task.detached(priority: .userInitiated) {
          try Engine(plan.recipe, batchSize: 1).preview(plan.model, job.tensor)
        }
        let data = try await withTaskCancellationHandler {
          try await task.value
        } onCancel: {
          task.cancel()
        }
        if !Task.isCancelled { sample = data }
      } catch { if !Task.isCancelled { previewIssue = error.localizedDescription } }
    }
  }
  func export() {
    guard let plan, !busy, plan.converted > 0 else { return }
    let panel = NSSavePanel()
    panel.title = "Export quantized weights"
    panel.allowedContentTypes = [UTType(filenameExtension: "safetensors") ?? .data]
    panel.nameFieldStringValue = "\(plan.model.title)-\(plan.recipe.key).safetensors"
    panel.message = "Save to a new file. Existing weights will be preserved."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    result = nil
    busy = true
    progress = 0
    status = "Preparing Metal"
    let start = Date()
    let work = Task.detached(priority: .userInitiated) { [weak self] in
      var last = Date.distantPast
      try Engine(plan.recipe).convert(plan, to: url) { fraction, name in
        if Date().timeIntervalSince(last) < 0.06 { return }
        last = Date()
        Task { @MainActor [weak self] in
          if self?.busy == true {
            self?.progress = fraction
            self?.status = name
          }
        }
      }
    }
    worker = work
    Task {
      defer {
        busy = false
        worker = nil
      }
      do {
        try await work.value
        result = url
        status = String(
          format: "Saved %@ in %.2f s", plan.size.bytesText, Date().timeIntervalSince(start))
      } catch is CancellationError { status = "Export cancelled" } catch {
        status = ""
        message = error.localizedDescription
      }
    }
  }
  func cancel() { worker?.cancel() }
}

@MainActor final class QuantaDelegate: NSObject, NSApplicationDelegate {
  weak var benchmark: BenchmarkState?
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    guard let benchmark, benchmark.running else { return .terminateNow }
    Task {
      await benchmark.stopForQuit()
      sender.reply(toApplicationShouldTerminate: true)
    }
    return .terminateLater
  }
}

@main struct Quanta: App {
  @NSApplicationDelegateAdaptor(QuantaDelegate.self) var delegate
  @StateObject var state = Workspace()
  @StateObject var lab = BenchmarkState()
  var body: some Scene {
    Window("Quanta", id: "quanta") {
      Dashboard().environmentObject(state).environmentObject(lab)
        .frame(minWidth: 1040, minHeight: 712)
        .preferredColorScheme(.dark)
        .onAppear {
          delegate.benchmark = lab
          state.start()
          NSApp.activate(ignoringOtherApps: true)
        }
        .onOpenURL { if state.benchmark { lab.add([$0]) } else { state.open($0) } }
        .onChange(of: state.benchmark) { if state.benchmark { lab.seed(state.plan?.model) } }
        .onDisappear { lab.cancel() }
        .alert(
          "Quanta",
          isPresented: Binding(
            get: { state.message != nil }, set: { if !$0 { state.message = nil } })
        ) {
          Button("OK") { state.message = nil }
        } message: {
          Text(state.message ?? "")
        }
    }.defaultSize(width: 1170, height: 790)
      .windowStyle(.hiddenTitleBar)
      .commands {
        CommandGroup(replacing: .newItem) {
          Button(state.benchmark ? "Add Models…" : "Open SafeTensors…") {
            if state.benchmark { lab.choose() } else { state.choose() }
          }.keyboardShortcut("o").disabled(state.busy || lab.locked)
          Button("Open Sample") { state.demo() }.disabled(state.busy || state.benchmark)
          Button("Run Benchmark") { lab.start() }.keyboardShortcut("r").disabled(
            !state.benchmark || !lab.canRun)
          Button("Export Quantized Weights…") { state.export() }.keyboardShortcut("e").disabled(
            state.benchmark || state.busy || state.loading || state.plan?.converted ?? 0 == 0)
        }
      }
  }
}
